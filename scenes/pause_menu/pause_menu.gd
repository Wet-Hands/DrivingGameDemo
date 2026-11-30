# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## In-game pause menu. Opened with the pause action (Esc / Start) while driving.
## Runs with PROCESS_MODE_ALWAYS so it keeps working while the tree is paused.
class_name PauseMenu
extends Control

@onready var _pause_panel : PanelContainer = %PausePanel
@onready var _settings_panel : SettingsPanel = %SettingsPanel
@onready var _resume_button : Button = %ResumeButton
@onready var _restart_button : Button = %RestartButton
@onready var _reset_button : Button = %ResetButton
@onready var _settings_button : Button = %SettingsButton
@onready var _main_menu_button : Button = %MainMenuButton
@onready var _quit_button : Button = %QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

	_resume_button.pressed.connect(close)
	_restart_button.pressed.connect(_on_restart_pressed)
	_reset_button.pressed.connect(_on_reset_pressed)
	_settings_button.pressed.connect(_show_settings)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	_quit_button.pressed.connect(get_tree().quit)
	_settings_panel.back_pressed.connect(_show_pause)

	_quit_button.visible = OS.get_name() != "Web"


func _unhandled_input(event : InputEvent) -> void:
	if !visible:
		# Only pausable while actually driving, not from the main menu.
		if event.is_action_pressed("pause") and is_instance_valid(Ref.player):
			open()
			get_viewport().set_input_as_handled()
		return

	# Esc / Start / B: back out of settings first, then resume.
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _settings_panel.visible:
			_show_pause()
		else:
			close()
		get_viewport().set_input_as_handled()

#----------------#
# Public Methods #
#----------------#

func open() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_show_pause()


func close() -> void:
	hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

#-----------------#
# Private Methods #
#-----------------#

func _show_pause() -> void:
	_settings_panel.hide()
	_pause_panel.show()
	_resume_button.grab_focus.call_deferred()


func _show_settings() -> void:
	_pause_panel.hide()
	_settings_panel.show()
	_settings_panel.focus_default()


func _on_reset_pressed() -> void:
	if is_instance_valid(Ref.player):
		Ref.player.reset_vehicle()
	close()


func _on_restart_pressed() -> void:
	hide()
	Bus.on_restart_requested.emit()


func _on_main_menu_pressed() -> void:
	hide()
	Bus.on_main_menu_requested.emit()
