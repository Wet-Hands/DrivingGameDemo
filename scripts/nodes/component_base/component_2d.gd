# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

class_name Component3D
extends Node3D

@export var target : Node
@export var debug : bool = false

var initial_position : Vector3
