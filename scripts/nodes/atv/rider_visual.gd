# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Visual-only rider that mirrors the vehicle's weight shift, so the player can see
## where the center of mass is being moved. Has no collision and no physics of its own.
class_name RiderVisual
extends Node3D

## Vehicle to read `lean` from. Defaults to the parent.
@export var vehicle : VehicleController3D
## Rider offset (m) at full lean: x = sideways, y = forward/back.
@export var lean_offset := Vector2(0.18, 0.22)
## Rider tilt (degrees) at full lean: x = sideways, y = forward/back.
@export var lean_tilt_degrees := Vector2(20.0, 25.0)

var _rest_position := Vector3.ZERO


func _ready() -> void:
	if vehicle == null:
		vehicle = get_parent() as VehicleController3D
	_rest_position = position


func _process(_delta : float) -> void:
	if vehicle == null: return
	var lean := vehicle.lean
	# Body forward is -Z, left is -X. Rolling left is +Z rotation; pitching forward is -X.
	position = _rest_position + Vector3(-lean.x * lean_offset.x, 0.0, -lean.y * lean_offset.y)
	rotation = Vector3(
		-lean.y * deg_to_rad(lean_tilt_degrees.y),
		0.0,
		lean.x * deg_to_rad(lean_tilt_degrees.x))
