# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

class_name VehicleController3D
extends RigidBody3D

## Emitted when the car is put back on its wheels (manually or by auto reset).
signal vehicle_reset

@export var wheels : Array[RayCastWheel]

@export_group("Engine")
## Drive force per motor wheel (N) at the peak of acceleration_curve.
@export var acceleration := 600.0
@export var max_speed := 20.0
@export var max_reverse_speed := 6.0
## Sampled with |speed| / top speed (0..1). It should fall to 0 at x = 1.
@export var acceleration_curve : Curve

@export_group("Brakes & Resistance")
## Braking deceleration (m/s^2) at full pedal, before the tire grip limit.
@export var brake_deceleration := 9.0
## Below this speed (m/s), pressing deceleration reverses instead of braking.
@export var reverse_threshold := 0.5
## Rolling resistance as a fraction of wheel load. ~0.015 for road tires.
@export var rolling_resistance := 0.015
## Deceleration (m/s^2) from engine braking when off the throttle.
@export var engine_braking_deceleration := 1.0
## Air drag constant (N per (m/s)^2): 0.5 x air density x drag coefficient x frontal area.
## ~0.4 for a real 1,500 kg car; scale with your mass.
@export var air_drag := 0.4
## Hold the car still when stopped with no input, like a parking brake.
@export var hold_when_stopped := true

@export_group("Steering")
@export var tire_turn_speed := 2.0
@export var tire_max_turn_degrees := 25.0
## Steering lock at max_speed. Real cars need far less angle at speed.
@export var tire_max_turn_degrees_at_speed := 8.0

@export_group("Stability")
## Center of mass, local to the body origin. Keep it low: around axle height or a bit above.
## The car slides instead of rolling when tire_grip < (track_width / 2) / CoM height above ground.
@export var center_of_mass_offset := Vector3(0.0, -0.4, 0.0)
## Tire friction coefficient (mu). Each tire's total force is capped at mu x its load.
## ~1.0 is a road tire, ~0.7 a wet road, ~0.3 snow.
@export var tire_grip := 1.0
## Multiplies tire_grip for sideways (cornering) force only. > 1 = grippier, more arcade turning.
@export var side_grip_multiplier := 1.2
## When on, cornering grip is reserved first and drive/brake force only gets the leftover budget
## (like traction control + ABS). Stops throttle or brakes from breaking the rear end loose.
## When off, all forces are scaled down together, so wheelspin kills cornering grip (drifty).
@export var prioritize_cornering_grip := true
## How much of the sideslip to cancel each physics step (1.0 = all of it, instantly).
@export_range(0.0, 1.0) var x_traction := 0.6
## 0 = tire forces act at the wheel (realistic body roll and pitch).
## 1 = tire forces act at CoM height (no roll or pitch from cornering or throttle).
@export_range(0.0, 1.0) var roll_torque_reduction := 0.0

@export_group("Reset")
## Seconds the car must sit flipped (on its side or roof, nearly stopped) before it
## rights itself. 0 disables auto reset; the reset_vehicle action always works.
@export var auto_reset_delay := 2.5
## Counts as flipped when the body's up vector Y drops below this (0.3 = tilted ~72 degrees).
@export_range(0.0, 1.0) var flipped_threshold := 0.3
## Height above the current position to drop the car from when resetting.
@export var reset_lift := 1.0

@export_group("Debug")
## Optional arrow drawer for visualizing forces. Toggle in game with the toggle_debug_arrows action (F3).
@export var debug_arrows : DebugArrows3D
const DEBUG_SUSPENSION_COLOR := Color(0.2, 1.0, 0.3)   # green: spring/damper push from the ground
const DEBUG_LONG_COLOR := Color(0.2, 0.55, 1.0)        # blue: drive / brake / rolling resistance
const DEBUG_SIDE_COLOR := Color(1.0, 0.25, 0.25)       # red: cornering grip
const DEBUG_SLIDING_COLOR := Color(1.0, 0.85, 0.1)     # yellow: tire force at the grip limit (sliding)
const DEBUG_DRAG_COLOR := Color(0.75, 0.35, 1.0)       # purple: air drag
const DEBUG_GRAVITY_COLOR := Color(0.1, 0.1, 0.1)      # black: weight, drawn from the center of mass
const DEBUG_VELOCITY_COLOR := Color(1.0, 1.0, 1.0)     # white: velocity (m/s, not a force)

var motor_input := 0.0
## Signed speed along the car's forward axis (m/s). Read by the HUD.
var forward_speed := 0.0
## Wheels touching the ground this physics step.
var grounded_wheel_count := 0
## Seconds left until auto reset while flipped, or -1.0 when the car isn't flipped.
var auto_reset_time_left := -1.0

var _motor_wheel_count := 1
var _flipped_time := 0.0
var _reset_requested := false


func _ready() -> void:
	# Auto mode puts the CoM at the middle of the collision shape, which is usually far too high.
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = center_of_mass_offset
	_motor_wheel_count = maxi(1, wheels.filter(func(w : RayCastWheel): return w.is_motor).size())


func _physics_process(delta: float) -> void:
	# Polling instead of press/release events: releasing one pedal no longer zeroes the other.
	# get_axis is analog, so triggers give partial throttle/brake.
	motor_input = Input.get_axis("deceleration", "acceleration")
	forward_speed = -global_basis.z.dot(linear_velocity)

	if Input.is_action_just_pressed("reset_vehicle"):
		reset_vehicle()
	_update_auto_reset(delta)

	_basic_steering_rotation(delta, forward_speed)
	_apply_air_drag()

	grounded_wheel_count = 0
	for wheel in wheels:
		# Set the ray length before casting so this frame's cast uses it.
		wheel.target_position.y = -(wheel.rest_distance + wheel.wheel_radius + wheel.over_extension)
		wheel.force_raycast_update()
		if wheel.is_colliding():
			grounded_wheel_count += 1
		var wheel_load := _handle_wheel_suspension(wheel)
		_handle_tire_forces(wheel, wheel_load, delta)

	if _is_debug_drawing():
		var com := to_global(center_of_mass)
		debug_arrows.add_force(com, get_gravity() * mass, DEBUG_GRAVITY_COLOR)
		debug_arrows.add_velocity(com, linear_velocity, DEBUG_VELOCITY_COLOR)
		debug_arrows.flush()


# Teleporting a rigid body is only reliable from inside its own physics callback.
func _integrate_forces(state : PhysicsDirectBodyState3D) -> void:
	if !_reset_requested: return
	_reset_requested = false

	# Keep the heading (flattened onto the ground), drop everything else: sit upright, a bit higher.
	var back := state.transform.basis.z
	back.y = 0.0
	var yaw := atan2(back.x, back.z) if back.length_squared() > 0.01 else 0.0
	state.transform = Transform3D(Basis(Vector3.UP, yaw), state.transform.origin + Vector3.UP * reset_lift)
	state.linear_velocity = Vector3.ZERO
	state.angular_velocity = Vector3.ZERO

#----------------#
# Public Methods #
#----------------#

## Puts the car back on its wheels where it is, facing the same way. Applied next physics step.
func reset_vehicle() -> void:
	_reset_requested = true
	_flipped_time = 0.0
	auto_reset_time_left = -1.0
	for wheel in wheels:
		wheel.rotation.y = 0.0
	sleeping = false
	vehicle_reset.emit()

#-----------------#
# Private Methods #
#-----------------#

func _update_auto_reset(delta : float) -> void:
	var is_flipped := global_basis.y.y < flipped_threshold and linear_velocity.length() < 3.0
	if auto_reset_delay <= 0.0 or !is_flipped:
		_flipped_time = 0.0
		auto_reset_time_left = -1.0
		return

	_flipped_time += delta
	auto_reset_time_left = maxf(auto_reset_delay - _flipped_time, 0.0)
	if _flipped_time >= auto_reset_delay:
		reset_vehicle()


func _basic_steering_rotation(delta : float, speed : float) -> void:
	var speed_ratio := clampf(absf(speed) / max_speed, 0.0, 1.0)
	var max_turn := deg_to_rad(lerpf(tire_max_turn_degrees, tire_max_turn_degrees_at_speed, speed_ratio))
	# Steer toward an angle proportional to input: keys give full lock, a stick gives partial.
	var target_angle := Input.get_axis("turn_right", "turn_left") * max_turn

	for wheel in wheels:
		if !wheel.is_steering: continue
		wheel.rotation.y = move_toward(wheel.rotation.y, target_angle, tire_turn_speed * delta)


func _apply_air_drag() -> void:
	# Drag grows with speed squared, which is what keeps cars from coasting forever at high speed.
	var drag_force := -linear_velocity * linear_velocity.length() * air_drag
	apply_central_force(drag_force)
	if _is_debug_drawing():
		debug_arrows.add_force(to_global(center_of_mass), drag_force, DEBUG_DRAG_COLOR)


func _is_debug_drawing() -> bool:
	return debug_arrows != null and debug_arrows.enabled


func _get_point_velocity(point : Vector3) -> Vector3:
	# linear_velocity is the velocity of the center of mass, so measure the lever arm from there.
	return linear_velocity + angular_velocity.cross(point - to_global(center_of_mass))


## Returns an apply_force() offset for a world-space point, raised toward CoM height
## by roll_torque_reduction (0 = unchanged).
func _get_force_position(point : Vector3) -> Vector3:
	var up := global_basis.y
	var height_below_com := up.dot(to_global(center_of_mass) - point)
	return point + up * height_below_com * roll_torque_reduction - global_position


## Applies the spring force and returns this wheel's load (N), used for the grip limit.
func _handle_wheel_suspension(raycast : RayCastWheel) -> float:
	if !raycast.is_colliding():
		# In the air: let the wheel hang at full extension instead of freezing where it was.
		raycast.get_child(0).position.y = -(raycast.rest_distance + raycast.over_extension)
		return 0.0

	var contact := raycast.get_collision_point()
	var spring_up_direction := raycast.global_transform.basis.y
	var spring_length := raycast.global_position.distance_to(contact) - raycast.wheel_radius
	var offset := raycast.rest_distance - spring_length

	raycast.get_child(0).position.y = -spring_length

	var spring_force : float = raycast.spring_strength * offset

	# Damping Force = damping * relative velocity
	var relative_velocity := spring_up_direction.dot(_get_point_velocity(contact))
	var spring_damping_force : float = raycast.spring_damping * relative_velocity

	# A tire can push on the road but can't pull on it.
	var suspension_force := maxf(spring_force - spring_damping_force, 0.0)
	var force_vector : Vector3 = suspension_force * raycast.get_collision_normal()

	# Improves Stability
	apply_force(force_vector, raycast.wheel_mesh.global_position - global_position)
	if _is_debug_drawing():
		debug_arrows.add_force(contact, force_vector, DEBUG_SUSPENSION_COLOR)
	return suspension_force


## Drive, braking, rolling resistance and cornering, combined and capped by tire grip.
func _handle_tire_forces(raycast : RayCastWheel, wheel_load : float, delta : float) -> void:
	if !raycast.is_colliding() or wheel_load <= 0.0: return

	var wheel_position := raycast.wheel_mesh.global_position
	var forward_direction := -raycast.global_basis.z
	var side_direction := raycast.global_basis.x
	var tire_velocity := _get_point_velocity(wheel_position)
	var long_velocity := forward_direction.dot(tire_velocity)
	var side_velocity := side_direction.dot(tire_velocity)
	var wheel_mass := mass / wheels.size()

	raycast.wheel_mesh.rotate_x((-long_velocity * delta) / raycast.wheel_radius)

	# --- Longitudinal (forward/back) ---
	# Pedal pointing against the direction of travel = brake. Near a stop it reverses instead.
	var is_braking := motor_input != 0.0 \
		and absf(forward_speed) > reverse_threshold \
		and signf(motor_input) != signf(forward_speed)

	# Resistive forces always oppose the wheel's motion.
	var resistance := rolling_resistance * wheel_load
	if is_braking:
		resistance += brake_deceleration * wheel_mass * absf(motor_input)
	elif motor_input == 0.0:
		if raycast.is_motor:
			resistance += engine_braking_deceleration * mass / _motor_wheel_count
		if hold_when_stopped and absf(forward_speed) < reverse_threshold:
			resistance += brake_deceleration * wheel_mass

	# Cap resistance at the force that would stop this wheel within one step,
	# so braking brings the car to rest instead of pushing it backwards.
	var stop_force := -long_velocity * wheel_mass / delta
	var long_force := clampf(stop_force, -resistance, resistance)

	if raycast.is_motor and motor_input != 0.0 and !is_braking:
		var top_speed := max_speed if motor_input > 0.0 else max_reverse_speed
		var speed_ratio := clampf(absf(forward_speed) / top_speed, 0.0, 1.0)
		long_force += acceleration * motor_input * acceleration_curve.sample_baked(speed_ratio)

	# --- Lateral (cornering) ---
	# Force to cancel this wheel's share of the sideslip: F = m * dV / dt
	var side_force := -side_velocity * x_traction * wheel_mass / delta

	# --- Friction ellipse ---
	# A tire has one grip budget shared between braking/driving and cornering.
	# Past it the tire slides, which is what keeps real cars from flipping.
	var max_long := tire_grip * wheel_load
	var max_side := max_long * side_grip_multiplier
	var requested_force := Vector2(long_force, side_force)

	if prioritize_cornering_grip:
		# Cornering takes what it needs first; drive/brake get whatever grip is left.
		side_force = clampf(side_force, -max_side, max_side)
		var side_usage := side_force / max_side if max_side > 0.0 else 1.0
		var long_budget := max_long * sqrt(maxf(1.0 - side_usage * side_usage, 0.0))
		long_force = clampf(long_force, -long_budget, long_budget)
	else:
		# Scale both together so the combined force stays on the ellipse.
		var usage := Vector2(long_force / max_long, side_force / max_side).length()
		if usage > 1.0:
			long_force /= usage
			side_force /= usage

	var force := forward_direction * long_force + side_direction * side_force
	apply_force(force, _get_force_position(wheel_position))

	if _is_debug_drawing():
		# The grip limit cut the force down: this tire is sliding.
		var is_sliding := requested_force.length() > Vector2(long_force, side_force).length() + 0.01
		debug_arrows.add_force(wheel_position, forward_direction * long_force,
			DEBUG_SLIDING_COLOR if is_sliding else DEBUG_LONG_COLOR)
		debug_arrows.add_force(wheel_position, side_direction * side_force,
			DEBUG_SLIDING_COLOR if is_sliding else DEBUG_SIDE_COLOR)
