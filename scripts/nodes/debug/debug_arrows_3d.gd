# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Draws world-space debug arrows, rebuilt every time flush() is called.
## Queue arrows with add_force() / add_vector(), then call flush() once per physics step.
class_name DebugArrows3D
extends MeshInstance3D

const TOGGLE_ACTION := &"toggle_debug_arrows"

@export var enabled := true:
	set(value):
		enabled = value
		visible = value
		if !value and _mesh:
			_arrows.clear()
			_mesh.clear_surfaces()
## Arrow length in meters per newton of force.
@export var force_scale := 0.01
## Arrow length in meters per m/s of velocity.
@export var velocity_scale := 0.1
## Arrows shorter than this aren't drawn (avoids flicker from tiny forces).
@export var min_length := 0.03
## Long arrows are capped to this length so huge spikes don't fill the screen.
@export var max_length := 3.0
@export var shaft_width := 0.04
## Draw through other geometry so arrows hidden by the body or ground stay visible.
@export var draw_on_top := true

var _mesh := ImmediateMesh.new()
var _arrows : Array[Dictionary] = []


func _ready() -> void:
	# Start hidden on phones: the on-screen Forces button turns them on.
	if OS.has_feature("mobile"):
		enabled = false
	# Vertices are in world space, so detach from the parent's transform.
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = draw_on_top
	material_override = material
	visible = enabled


func _unhandled_input(event : InputEvent) -> void:
	if InputMap.has_action(TOGGLE_ACTION) and event.is_action_pressed(TOGGLE_ACTION):
		enabled = !enabled

#----------------#
# Public Methods #
#----------------#

## Queues an arrow for a force in newtons, applied at a world-space point.
func add_force(origin : Vector3, force : Vector3, color : Color) -> void:
	add_vector(origin, force * force_scale, color)


## Queues an arrow for a velocity in m/s, starting at a world-space point.
func add_velocity(origin : Vector3, velocity : Vector3, color : Color) -> void:
	add_vector(origin, velocity * velocity_scale, color)


## Queues an arrow whose length is already in meters.
func add_vector(origin : Vector3, vector : Vector3, color : Color) -> void:
	if !enabled or vector.length() < min_length: return
	_arrows.append({ "origin": origin, "vector": vector.limit_length(max_length), "color": color })


## Rebuilds the mesh from the queued arrows and clears the queue.
func flush() -> void:
	_mesh.clear_surfaces()
	if !enabled or _arrows.is_empty():
		_arrows.clear()
		return

	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for arrow in _arrows:
		_draw_arrow(arrow.origin, arrow.vector, arrow.color)
	_mesh.surface_end()
	_arrows.clear()

#-----------------#
# Private Methods #
#-----------------#

func _draw_arrow(origin : Vector3, vector : Vector3, color : Color) -> void:
	var length := vector.length()
	var direction := vector / length
	var tip := origin + vector
	var head_length := minf(length * 0.4, 0.2)
	var head_base := tip - direction * head_length
	var shaft_half := shaft_width * 0.5
	var head_half := shaft_width * 1.75

	# Two crossed planes so the arrow reads from any angle except straight down its axis.
	var helper := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var side_a := direction.cross(helper).normalized()
	var side_b := direction.cross(side_a)

	_mesh.surface_set_color(color)
	for side : Vector3 in [side_a, side_b]:
		# Shaft quad
		_add_triangle(origin - side * shaft_half, origin + side * shaft_half, head_base + side * shaft_half)
		_add_triangle(origin - side * shaft_half, head_base + side * shaft_half, head_base - side * shaft_half)
		# Head
		_add_triangle(head_base - side * head_half, head_base + side * head_half, tip)


func _add_triangle(a : Vector3, b : Vector3, c : Vector3) -> void:
	_mesh.surface_add_vertex(a)
	_mesh.surface_add_vertex(b)
	_mesh.surface_add_vertex(c)
