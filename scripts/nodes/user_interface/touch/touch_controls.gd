# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Container for the on-screen driving controls. Only shown on touchscreen devices
## (or when forced for testing), and kept inside the display's safe area (notches).
class_name TouchControls
extends Control

## Show the controls even without a touchscreen. For testing on desktop together with
## Project Settings > Input Devices > Pointing > Emulate Touch From Mouse.
@export var force_visible := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = is_enabled()
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func is_enabled() -> bool:
	return force_visible or DisplayServer.is_touchscreen_available()


## Insets the controls so they stay clear of notches and rounded corners.
func _apply_safe_area() -> void:
	if !OS.has_feature("mobile"): return # Desktop "safe area" is the whole screen, not the window.
	var window_size := Vector2(DisplayServer.window_get_size())
	if window_size.x <= 0.0 or window_size.y <= 0.0: return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	# Window pixels -> canvas units (the canvas_items stretch mode scales the UI).
	var to_canvas := get_viewport_rect().size / window_size
	offset_left = safe.position.x * to_canvas.x
	offset_top = safe.position.y * to_canvas.y
	offset_right = -(window_size.x - safe.end.x) * to_canvas.x
	offset_bottom = -(window_size.y - safe.end.y) * to_canvas.y
