# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

class_name MainMenu
extends Control

const SETTINGS_PATH := "user://settings.cfg"

@onready var _main_panel : PanelContainer = %MainPanel
@onready var _settings_panel : PanelContainer = %SettingsPanel
@onready var _play_button : Button = %PlayButton
@onready var _settings_button : Button = %SettingsButton
@onready var _quit_button : Button = %QuitButton
@onready var _volume_slider : HSlider = %VolumeSlider
@onready var _volume_value : Label = %VolumeValue
@onready var _fullscreen_check : CheckButton = %FullscreenCheck
@onready var _vsync_check : CheckButton = %VSyncCheck
@onready var _back_button : Button = %BackButton


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_settings_button.pressed.connect(_show_settings)
	_quit_button.pressed.connect(_on_quit_pressed)
	_back_button.pressed.connect(_show_main)
	_volume_slider.value_changed.connect(_on_volume_changed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_vsync_check.toggled.connect(_on_vsync_toggled)

	# Quitting isn't meaningful in a browser tab.
	_quit_button.visible = OS.get_name() != "Web"

	_load_settings()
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
	_volume_slider.grab_focus.call_deferred()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_show_main()


func _on_play_pressed() -> void:
	Bus.on_play_button_pressed.emit()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_volume_changed(value : float) -> void:
	_volume_value.text = "%d%%" % roundi(value)
	AudioServer.set_bus_volume_db(0, linear_to_db(value / 100.0))
	_save_settings()


func _on_fullscreen_toggled(enabled : bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)
	_save_settings()


func _on_vsync_toggled(enabled : bool) -> void:
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)
	_save_settings()


func _load_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH) # Missing file is fine: defaults below are used.

	var volume : float = config.get_value("audio", "master_volume", 100.0)
	var fullscreen : bool = config.get_value("video", "fullscreen",
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	var vsync : bool = config.get_value("video", "vsync",
		DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)

	# Setting the controls fires their handlers, which apply each setting.
	_volume_slider.value = volume
	_on_volume_changed(volume)
	_fullscreen_check.button_pressed = fullscreen
	_vsync_check.button_pressed = vsync


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", _volume_slider.value)
	config.set_value("video", "fullscreen", _fullscreen_check.button_pressed)
	config.set_value("video", "vsync", _vsync_check.button_pressed)
	config.save(SETTINGS_PATH)
