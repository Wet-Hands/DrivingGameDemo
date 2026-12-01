# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## One wheel of a shape-cast vehicle: suspension settings, drive/steer flags and the
## ground contact found this physics step. The first child must be the wheel's visual mesh.
##
## Instead of a single ray below the hub (RayCastWheel), it sweeps a wheel-sized sphere
## down the suspension travel. The tire has real size, so it climbs onto steps and ramp
## lips from their face, rolls over logs smoothly, and bridges gaps a ray would drop into.
##
## Mount this node at least wheel_radius above the bottom of the chassis collision shape
## (and add that height to rest_distance). Then even when a hard landing bottoms the chassis
## out on the ground, the sweep starts clear of the ground and the spring can lift it back up.
class_name ShapeCastWheel
extends ShapeCast3D

@export var spring_strength := 100.0
@export var spring_damping := 2.0
## Hub distance below this node at rest (m).
@export var rest_distance := 0.5
## Extra droop past rest when the wheel is unloaded (m).
@export var over_extension := 0.0
## Radius of the cast sphere, and the wheel radius used for rolling (m).
## Only applied when no shape is assigned.
@export var wheel_radius := 0.25
## Which way the spring pushes: 0 = straight along the suspension axis, 1 = along the
## contact normal. Higher values let a step or curb push the ATV back, like a real tire;
## lower values are smoother.
@export_range(0.0, 1.0) var contact_normal_influence := 0.5

## Receives engine drive force.
@export var is_motor : bool = false
## Turned by steering input.
@export var is_steering : bool = false

## Contact results, refreshed by update_contact() each physics step.
var has_contact := false
## Hub distance below this node (m). Full travel when in the air.
var spring_length := 0.0
var contact_point := Vector3.ZERO
var contact_normal := Vector3.UP
var contact_collider : Object

@onready var wheel_mesh : Node3D = get_child(0)


func _ready() -> void:
	# The vehicle casts manually, once per physics step, after setting the travel.
	enabled = false
	if shape == null:
		var sphere := SphereShape3D.new()
		sphere.radius = wheel_radius
		shape = sphere
	spring_length = get_travel()


## Total suspension travel the sphere is swept through (m).
func get_travel() -> float:
	return rest_distance + over_extension


## Sweeps the wheel down its suspension and stores the contact. Also places the wheel mesh.
func update_contact() -> void:
	var travel := get_travel()
	target_position = Vector3.DOWN * travel
	force_shapecast_update()

	has_contact = is_colliding()
	if !has_contact:
		# In the air: hang at full extension.
		spring_length = travel
		contact_collider = null
	else:
		# The sphere's center is the hub, so how far it got is the spring length.
		var fraction := get_closest_collision_safe_fraction()
		# A sweep that starts already inside the ground reports contact at full travel.
		# Treat it as fully compressed (bump stop) so the spring pushes out hardest.
		if fraction >= 0.999:
			fraction = 0.0
		spring_length = fraction * travel
		# Several contacts are possible (e.g. ground and a log); use the one most below the hub.
		var down := -global_basis.y
		var best := 0
		var best_depth := -INF
		for i in get_collision_count():
			var depth := down.dot(get_collision_point(i) - global_position)
			if depth > best_depth:
				best_depth = depth
				best = i
		contact_point = get_collision_point(best)
		contact_normal = get_collision_normal(best)
		contact_collider = get_collider(best)

	wheel_mesh.position.y = -spring_length
