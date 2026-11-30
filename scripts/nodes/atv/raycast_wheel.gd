# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## One wheel of a raycast vehicle: suspension settings plus drive/steer flags.
## The first child must be the wheel's visual mesh.
class_name RayCastWheel
extends RayCast3D

@export var spring_strength := 100.0
@export var spring_damping := 2.0
@export var rest_distance := 0.5
@export var over_extension := 0.0
@export var wheel_radius := 0.25

## Receives engine drive force.
@export var is_motor : bool = false
## Turned by steering input.
@export var is_steering : bool = false

@onready var wheel_mesh : Node3D = get_child(0)
