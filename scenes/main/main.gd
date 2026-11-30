# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Game entry point: registers root nodes with Ref and spawns the level and player on Play.
extends Node

@export var player_scene : PackedScene
@export var level_scene : PackedScene


func _ready() -> void:
	_init_references()
	Bus.on_play_button_pressed.connect(_on_play_button_pressed)

#----------------#
# Public Methods #
#----------------#

func init_player() -> void:
	var player_node : VehicleController3D = player_scene.instantiate()
	Ref.entity_root.add_child(player_node)


func init_level() -> void:
	var level_node : Level3D = level_scene.instantiate()
	Ref.level_root.add_child(level_node)

#-----------------#
# Private Methods #
#-----------------#

func _init_references() -> void:
	Ref.level_root = $LevelRoot
	Ref.entity_root = $EntityRoot
	Ref.main_menu_root = $MainMenuRoot
	Ref.pause_root = $PauseRoot
	Ref.debug_root = $DebugRoot


func _on_play_button_pressed() -> void:
	init_level()
	init_player()
	$MainMenuRoot.hide()
