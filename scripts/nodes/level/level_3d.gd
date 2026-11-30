# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Root of a playable level. Instanced into Ref.level_root by Main.
class_name Level3D
extends Component3D

## Where the player's vehicle starts. Defaults to the level origin.
@export var spawn_point : Marker3D


func get_spawn_transform() -> Transform3D:
	return spawn_point.global_transform if spawn_point else global_transform
