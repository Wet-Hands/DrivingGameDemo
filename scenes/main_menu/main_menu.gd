# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

class_name MainMenu
extends Control

@onready var _main_panel : PanelContainer = %MainPanel
@onready var _settings_panel : SettingsPanel = %SettingsPanel
@onready var _race_button : Button = %RaceButton
@onready var _free_roam_button : Button = %FreeRoamButton
@onready var _settings_button : Button = %SettingsButton
@onready var _quit_button : Button = %QuitButton


func _ready() -> void:
	_race_button.pressed.connect(Bus.on_play_button_pressed.emit.bind(&"race"))
	_free_roam_button.pressed.connect(Bus.on_play_button_pressed.emit.bind(&"free_roam"))
	_settings_button.pressed.connect(_show_settings)
	_quit_button.pressed.connect(get_tree().quit)
	_settings_panel.back_pressed.connect(_show_main)

	# No quitting from a browser tab; iOS apps must not quit themselves.
	_quit_button.visible = OS.get_name() not in ["Web", "iOS"]

	visibility_changed.connect(_on_visibility_changed)
	_show_main()


func _notification(what : int) -> void:
	# Android back button: leave settings, or quit from the top-level menu as Android apps do.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_visible_in_tree():
		if _settings_panel.visible:
			_show_main()
		else:
			get_tree().quit()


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
	_race_button.grab_focus.call_deferred()


func _show_settings() -> void:
	_main_panel.hide()
	_settings_panel.show()
	_settings_panel.focus_default()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_show_main()
