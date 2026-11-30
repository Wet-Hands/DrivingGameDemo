# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Volume / fullscreen / vsync panel, shared by the main menu and pause menu.
## Changes apply immediately and are saved to SETTINGS_PATH. The controls always show the
## live engine state, so any number of instances stay in sync.
class_name SettingsPanel
extends PanelContainer

signal back_pressed

const SETTINGS_PATH := "user://settings.cfg"

@onready var _volume_slider : HSlider = %VolumeSlider
@onready var _volume_value : Label = %VolumeValue
@onready var _fullscreen_check : CheckButton = %FullscreenCheck
@onready var _vsync_check : CheckButton = %VSyncCheck
@onready var _back_button : Button = %BackButton


func _ready() -> void:
	_volume_slider.value_changed.connect(_on_volume_changed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_vsync_check.toggled.connect(_on_vsync_toggled)
	_back_button.pressed.connect(back_pressed.emit)
	visibility_changed.connect(_on_visibility_changed)

	# Mobile apps are always fullscreen with the OS controlling vsync.
	if OS.has_feature("mobile"):
		for node_name in ["FullscreenLabel", "FullscreenCheck", "VSyncLabel", "VSyncCheck"]:
			get_node("Margin/VBox/Grid/" + node_name).hide()
	_sync_controls()

#----------------#
# Public Methods #
#----------------#

## Applies the saved settings to the engine. Call once at startup.
static func apply_saved() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK: return # No file yet: keep the project defaults.
	_apply_volume(config.get_value("audio", "master_volume", 100.0))
	if OS.has_feature("mobile"): return
	_apply_fullscreen(config.get_value("video", "fullscreen", false))
	_apply_vsync(config.get_value("video", "vsync", true))


func focus_default() -> void:
	_volume_slider.grab_focus.call_deferred()

#-----------------#
# Private Methods #
#-----------------#

static func _apply_volume(percent : float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(percent / 100.0))


static func _apply_fullscreen(enabled : bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)


static func _apply_vsync(enabled : bool) -> void:
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED)


## Reads the live engine state into the controls without firing their signals.
func _sync_controls() -> void:
	var volume := roundf(db_to_linear(AudioServer.get_bus_volume_db(0)) * 100.0)
	_volume_slider.set_value_no_signal(volume)
	_volume_value.text = "%d%%" % volume
	_fullscreen_check.set_pressed_no_signal(
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	_vsync_check.set_pressed_no_signal(
		DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_sync_controls()


func _on_volume_changed(value : float) -> void:
	_volume_value.text = "%d%%" % roundi(value)
	_apply_volume(value)
	_save()


func _on_fullscreen_toggled(enabled : bool) -> void:
	_apply_fullscreen(enabled)
	_save()


func _on_vsync_toggled(enabled : bool) -> void:
	_apply_vsync(enabled)
	_save()


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", _volume_slider.value)
	config.set_value("video", "fullscreen", _fullscreen_check.button_pressed)
	config.set_value("video", "vsync", _vsync_check.button_pressed)
	config.save(SETTINGS_PATH)
