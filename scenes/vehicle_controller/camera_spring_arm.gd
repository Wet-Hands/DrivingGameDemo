# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Chase camera for a vehicle. Follows the target's position and flattened heading only,
## so the view never rolls or pitches with the body: flips, jumps and tumbles stay readable.
class_name CameraSpringArm
extends SpringArm3D

@export_group("Target")
## Node to follow. Defaults to the parent.
@export var target : Node3D
## Height of the orbit pivot above the target's origin, in world space.
@export var pivot_height := 0.8

@export_group("Mouse Look")
@export var mouse_sensitivity : float = 0.005
@export_range(-90.0, 0.0, 0.1, "radians_as_degrees") var min_vertical_angle : float = -PI / 2
@export_range(0.0, 90.0, 0.1, "radians_as_degrees") var max_vertical_angle : float = PI / 4
## Orbit speed when dragging a finger on empty screen (radians per canvas pixel).
@export var touch_sensitivity : float = 0.006
## Right-stick look speed (radians per second at full deflection).
@export var gamepad_look_speed := 2.5
## Starting pitch: slightly looking down at the car.
@export_range(-90.0, 90.0, 0.1, "radians_as_degrees") var default_pitch : float = deg_to_rad(-15.0)

@export_group("Zoom")
@export var min_distance := 2.5
@export var max_distance := 14.0
## Distance change per mouse wheel notch.
@export var zoom_step := 1.0
## How quickly the distance eases to the zoom target (higher = snappier).
@export var zoom_smoothing := 10.0

@export_group("Follow")
## How quickly the camera swings around to stay behind the car (higher = tighter).
@export var heading_follow_speed := 4.0
## How quickly the pivot catches up to the car. Softens landing jolts; 0 = no smoothing.
@export var position_smoothing := 20.0
## The car only steers the camera heading while its up vector's Y is above this.
## Below it (on its side, upside down, mid-tumble), the heading freezes.
@export_range(0.0, 1.0) var upright_threshold := 0.5

var _heading := 0.0          # Smoothed world yaw of the car.
var _yaw_offset := 0.0       # Mouse look around the car, relative to its heading.
var _pitch := 0.0
var _target_distance := 0.0


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if target == null:
		target = get_parent() as Node3D

	# Detach from the target's transform: we place ourselves every frame instead.
	top_level = true
	_pitch = clampf(default_pitch, min_vertical_angle, max_vertical_angle)
	_target_distance = clampf(spring_length, min_distance, max_distance)
	spring_length = _target_distance

	if target is CollisionObject3D:
		# Don't let the arm collide with the car it's following.
		add_excluded_object((target as CollisionObject3D).get_rid())
	if target and target.has_signal("vehicle_reset"):
		target.connect("vehicle_reset", _on_target_reset)

	if target:
		var flat := _get_flat_heading()
		_heading = flat if !is_nan(flat) else 0.0
		global_position = _get_pivot_position()
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	# Touchscreens also send fake (emulated) mouse events for every finger; ignore those,
	# or steering with the on-screen stick would spin the camera too.
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		var motion := event as InputEventMouseMotion
		_orbit(motion.relative * mouse_sensitivity)
	elif event is InputEventScreenDrag:
		# Drags that start on an on-screen control are consumed there; the rest orbit.
		_orbit((event as InputEventScreenDrag).relative * touch_sensitivity)
	elif event.is_action_pressed("camera_zoom_in"):
		_target_distance = clampf(_target_distance - zoom_step, min_distance, max_distance)
	elif event.is_action_pressed("camera_zoom_out"):
		_target_distance = clampf(_target_distance + zoom_step, min_distance, max_distance)


# Physics step to stay in lockstep with the rigid body; otherwise the car jitters on screen.
func _physics_process(delta: float) -> void:
	if target == null: return

	# Right stick look. Mouse look is event-based in _unhandled_input.
	var look := Input.get_vector("camera_look_left", "camera_look_right", "camera_look_up", "camera_look_down")
	if look != Vector2.ZERO:
		_yaw_offset = wrapf(_yaw_offset - look.x * gamepad_look_speed * delta, -PI, PI)
		_pitch = clampf(_pitch - look.y * gamepad_look_speed * delta, min_vertical_angle, max_vertical_angle)

	# Heading: follow the car only while it's reasonably upright.
	if target.global_basis.y.y > upright_threshold:
		var flat := _get_flat_heading()
		if !is_nan(flat):
			_heading = lerp_angle(_heading, flat, 1.0 - exp(-heading_follow_speed * delta))

	# Position: world-up pivot above the car, never the car's local up (which flips with it).
	var pivot := _get_pivot_position()
	if position_smoothing > 0.0:
		global_position = global_position.lerp(pivot, 1.0 - exp(-position_smoothing * delta))
	else:
		global_position = pivot

	spring_length = lerpf(spring_length, _target_distance, 1.0 - exp(-zoom_smoothing * delta))
	_apply_rotation()

#-----------------#
# Private Methods #
#-----------------#

func _orbit(amount : Vector2) -> void:
	_yaw_offset = wrapf(_yaw_offset - amount.x, -PI, PI)
	_pitch = clampf(_pitch - amount.y, min_vertical_angle, max_vertical_angle)


func _on_target_reset() -> void:
	# The car is about to be set upright facing its flattened heading: swing straight behind it.
	_yaw_offset = 0.0
	var flat := _get_flat_heading()
	if !is_nan(flat):
		_heading = flat


func _apply_rotation() -> void:
	# Built from yaw + pitch only: no roll can ever reach the camera.
	global_basis = Basis.from_euler(Vector3(_pitch, _heading + _yaw_offset, 0.0))


func _get_pivot_position() -> Vector3:
	return target.global_position + Vector3.UP * pivot_height


## Yaw of the target's forward direction flattened onto the ground, or NAN when it points straight up/down.
func _get_flat_heading() -> float:
	# The car faces -Z, and so does a camera with yaw 0, so this lines the camera up behind it.
	var back := target.global_basis.z
	back.y = 0.0
	if back.length_squared() < 0.01:
		return NAN
	return atan2(back.x, back.z)
