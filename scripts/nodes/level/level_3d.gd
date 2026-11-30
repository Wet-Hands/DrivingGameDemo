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


func _ready() -> void:
	# SSAO only exists in Forward+. On the Mobile / Compatibility renderers (phones, web)
	# turn it off rather than rely on each renderer ignoring it.
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		for node in find_children("*", "WorldEnvironment", true, false):
			var environment := (node as WorldEnvironment).environment
			if environment:
				environment.ssao_enabled = false


func get_spawn_transform() -> Transform3D:
	return spawn_point.global_transform if spawn_point else global_transform
