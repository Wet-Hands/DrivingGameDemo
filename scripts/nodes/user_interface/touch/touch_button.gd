# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## On-screen button that holds an input action down while touched.
## Drawn with the default theme's Button styles so it matches the menus.
class_name TouchButton
extends TouchInput

@export var action : StringName
@export var label := ""
@export var font_size := 28

var _held := false


func _ready() -> void:
	super()
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(160, 120)


func _draw() -> void:
	var style := get_theme_stylebox(&"pressed" if _held else &"normal", &"Button")
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	var font := get_theme_font(&"font", &"Button")
	var color := get_theme_color(&"font_pressed_color" if _held else &"font_color", &"Button")
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := Vector2(0.0, (size.y - text_size.y) * 0.5 + font.get_ascent(font_size))
	draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)


func _on_touch_pressed(_local_position : Vector2) -> void:
	_held = true
	send_action(action, true)
	queue_redraw()


func _on_touch_released() -> void:
	_held = false
	send_action(action, false)
	queue_redraw()
