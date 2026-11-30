# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## A gate the player drives through. Builds its own trigger and gate visuals, so in a
## scene it only needs a transform: local X spans the track, -Z points along it.
class_name Checkpoint
extends Area3D

signal body_crossed(checkpoint : Checkpoint, body : Node3D)

enum Highlight { INACTIVE, NEXT, FINISH }

const COLOR_INACTIVE := Color(0.7, 0.7, 0.7, 0.35)
const COLOR_NEXT := Color(0.2, 1.0, 0.35, 1.0)
const COLOR_FINISH := Color(1.0, 1.0, 1.0, 1.0)

## Gate opening width (m).
@export var width := 14.0
## Gate height (m).
@export var height := 4.0

var _material := StandardMaterial3D.new()


func _ready() -> void:
	monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 2.0)
	shape.shape = box
	shape.position.y = height * 0.5
	add_child(shape)

	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part in [
			[Vector3(0.4, height, 0.4), Vector3(-width * 0.5, height * 0.5, 0.0)],
			[Vector3(0.4, height, 0.4), Vector3(width * 0.5, height * 0.5, 0.0)],
			[Vector3(width + 0.4, 0.4, 0.4), Vector3(0.0, height, 0.0)]]:
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		mesh.material = _material
		mesh_instance.mesh = mesh
		mesh_instance.position = part[1]
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh_instance)

	set_highlight(Highlight.INACTIVE)
	body_entered.connect(func(body : Node3D) -> void: body_crossed.emit(self, body))


func set_highlight(highlight : Highlight) -> void:
	match highlight:
		Highlight.NEXT: _material.albedo_color = COLOR_NEXT
		Highlight.FINISH: _material.albedo_color = COLOR_FINISH
		_: _material.albedo_color = COLOR_INACTIVE
