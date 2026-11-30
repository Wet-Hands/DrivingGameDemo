# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## In-game HUD: speedometer, controls hint and the flipped / auto-reset prompt.
## Reads from Ref.player and hides itself when nothing is being driven.
class_name Hud
extends Control

const MS_TO_KMH := 3.6

@onready var _speed_label : Label = %SpeedLabel
@onready var _gear_label : Label = %GearLabel
@onready var _flip_panel : PanelContainer = %FlipPanel
@onready var _flip_label : Label = %FlipLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta : float) -> void:
	var player := Ref.player
	visible = is_instance_valid(player)
	if !visible: return

	var speed := player.forward_speed
	_speed_label.text = "%d" % roundi(absf(speed) * MS_TO_KMH)
	_gear_label.text = "R" if speed < -0.5 and player.motor_input < 0.0 else "km/h"

	_flip_panel.visible = player.auto_reset_time_left >= 0.0
	if _flip_panel.visible:
		_flip_label.text = "Flipped! Resetting in %.1f s  (R / Y to reset now)" % player.auto_reset_time_left
