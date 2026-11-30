# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Analog on-screen stick. Drives four input actions with partial strength,
## exactly like a gamepad stick (here: steer on X, rider lean on Y).
class_name TouchJoystick
extends TouchInput

@export var action_left : StringName = &"turn_left"
@export var action_right : StringName = &"turn_right"
@export var action_up : StringName = &"lean_forward"
@export var action_down : StringName = &"lean_back"
## Stick travel as a fraction of the control's half-size.
@export_range(0.2, 1.0) var travel := 0.7
## Inner fraction of travel that reads as zero.
@export_range(0.0, 0.5) var deadzone := 0.12

## Current stick value, each axis -1..1 (y is positive downward, like the screen).
var value := Vector2.ZERO


func _ready() -> void:
	super()
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(320, 320)


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5
	var base_style := get_theme_stylebox(&"panel", &"Panel")
	var base_color := Color(0.1, 0.1, 0.12, 0.55)
	if base_style is StyleBoxFlat:
		base_color = (base_style as StyleBoxFlat).bg_color
		base_color.a = 0.55
	draw_circle(center, radius, base_color)
	draw_arc(center, radius, 0.0, TAU, 64, get_theme_color(&"font_color", &"Button") * Color(1, 1, 1, 0.35), 3.0, true)

	var knob_color := get_theme_color(&"font_pressed_color" if _touch_index != -1 else &"font_color", &"Button")
	knob_color.a = 0.85
	draw_circle(center + value * radius * travel, radius * 0.3, knob_color)


func _on_touch_pressed(local_position : Vector2) -> void:
	_on_touch_dragged(local_position)


func _on_touch_dragged(local_position : Vector2) -> void:
	var half := minf(size.x, size.y) * 0.5
	var offset := (local_position - size * 0.5) / (half * travel)
	value = offset.limit_length(1.0)
	_apply()


func _on_touch_released() -> void:
	value = Vector2.ZERO
	_apply()


func _apply() -> void:
	var v := value
	if v.length() < deadzone:
		v = Vector2.ZERO
	_send_axis(action_left, action_right, v.x)
	_send_axis(action_up, action_down, v.y)
	queue_redraw()


func _send_axis(negative : StringName, positive : StringName, amount : float) -> void:
	send_action(negative, amount < 0.0, absf(amount))
	send_action(positive, amount > 0.0, absf(amount))
