# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Base for on-screen touch controls. Tracks one finger per control by its touch index,
## so several controls work at once (steer while holding the throttle), which regular
## Buttons can't do. Feeds input actions, so the game code doesn't know touch exists.
class_name TouchInput
extends Control

## Touch index currently held on this control, or -1.
var _touch_index := -1


func _ready() -> void:
	# Touches are read in _input; mouse_filter ignore keeps emulated mouse clicks passing through.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what : int) -> void:
	# Pausing or hiding mid-press would leave an action stuck down.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_VISIBILITY_CHANGED:
		if _touch_index != -1:
			_touch_index = -1
			_on_touch_released()


func _input(event : InputEvent) -> void:
	if !is_visible_in_tree(): return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1 and _is_inside(touch):
			_touch_index = touch.index
			_on_touch_pressed(_to_local(touch))
			get_viewport().set_input_as_handled()
		elif !touch.pressed and touch.index == _touch_index:
			_touch_index = -1
			_on_touch_released()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_on_touch_dragged(_to_local(drag))
			# Keeps the drag from also orbiting the camera.
			get_viewport().set_input_as_handled()

#----------------------#
# Overridable Methods  #
#----------------------#

func _on_touch_pressed(_local_position : Vector2) -> void:
	pass


func _on_touch_dragged(_local_position : Vector2) -> void:
	pass


func _on_touch_released() -> void:
	pass

#-----------------#
# Helper Methods  #
#-----------------#

## Presses or releases an action through the input system, so both polling
## (Input.is_action_pressed) and event handlers (is_action_pressed in _input) see it.
static func send_action(action : StringName, pressed : bool, strength := 1.0) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = strength if pressed else 0.0
	Input.parse_input_event(event)


func _to_local(event : InputEvent) -> Vector2:
	return (make_input_local(event) as InputEventFromWindow).get("position")


func _is_inside(event : InputEvent) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(_to_local(event))
