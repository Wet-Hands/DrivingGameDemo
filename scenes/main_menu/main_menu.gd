# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

class_name MainMenu
extends Control

@onready var _main_panel : PanelContainer = %MainPanel
@onready var _settings_panel : SettingsPanel = %SettingsPanel
@onready var _play_button : Button = %PlayButton
@onready var _settings_button : Button = %SettingsButton
@onready var _quit_button : Button = %QuitButton


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_settings_button.pressed.connect(_show_settings)
	_quit_button.pressed.connect(_on_quit_pressed)
	_settings_panel.back_pressed.connect(_show_main)

	# Quitting isn't meaningful in a browser tab.
	_quit_button.visible = OS.get_name() != "Web"

	visibility_changed.connect(_on_visibility_changed)
	_show_main()


func _unhandled_input(event : InputEvent) -> void:
	if is_visible_in_tree() and _settings_panel.visible and event.is_action_pressed("ui_cancel"):
		_show_main()
		get_viewport().set_input_as_handled()

#-----------------#
# Private Methods #
#-----------------#

func _show_main() -> void:
	_settings_panel.hide()
	_main_panel.show()
	_play_button.grab_focus.call_deferred()


func _show_settings() -> void:
	_main_panel.hide()
	_settings_panel.show()
	_settings_panel.focus_default()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_show_main()


func _on_play_pressed() -> void:
	Bus.on_play_button_pressed.emit()


func _on_quit_pressed() -> void:
	get_tree().quit()
