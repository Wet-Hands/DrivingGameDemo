# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

class_name RayCastWheel
extends RayCast3D

@export var spring_strength := 100.0
@export var spring_damping := 2.0
@export var rest_distance := 0.5
@export var over_extension := 0.0
@export var wheel_radius := 0.25

@export var is_motor : bool = false

@onready var wheel_mesh : Node3D = get_child(0)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
