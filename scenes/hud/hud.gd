# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## In-game HUD: speedometer, surface, race timing and the flipped / auto-reset prompt.
## Reads from Ref.player and Ref.race and hides what isn't relevant.
class_name Hud
extends Control

const MS_TO_KMH := 3.6

@onready var _speed_label : Label = %SpeedLabel
@onready var _gear_label : Label = %GearLabel
@onready var _surface_label : Label = %SurfaceLabel
@onready var _flip_panel : PanelContainer = %FlipPanel
@onready var _flip_label : Label = %FlipLabel
@onready var _race_panel : PanelContainer = %RacePanel
@onready var _lap_label : Label = %LapLabel
@onready var _time_label : Label = %TimeLabel
@onready var _last_label : Label = %LastLabel
@onready var _best_label : Label = %BestLabel
@onready var _message_panel : PanelContainer = %MessagePanel
@onready var _message_label : Label = %MessageLabel


@onready var _touch_controls : TouchControls = %TouchControls

var _reset_hint := "R / Y to reset now"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _touch_controls.is_enabled():
		_layout_for_touch()


func _process(_delta : float) -> void:
	var player := Ref.player
	visible = is_instance_valid(player)
	if !visible: return

	var speed := player.forward_speed
	_speed_label.text = "%d" % roundi(absf(speed) * MS_TO_KMH)
	_gear_label.text = "R" if speed < -0.5 and player.motor_input < 0.0 else "km/h"
	_surface_label.text = player.current_surface.display_name if player.current_surface else "Airborne"

	_flip_panel.visible = player.auto_reset_time_left >= 0.0
	if _flip_panel.visible:
		_flip_label.text = "Flipped! Resetting in %.1f s  (%s)" % [player.auto_reset_time_left, _reset_hint]

	_update_race(Ref.race)


func _update_race(race : RaceTrack) -> void:
	_race_panel.visible = is_instance_valid(race)
	_message_panel.visible = false
	if !_race_panel.visible: return

	_lap_label.text = "Lap %d / %d" % [clampi(race.current_lap, 1, race.laps), race.laps]
	_time_label.text = RaceTrack.format_time(race.race_time)
	_last_label.text = "Last  " + RaceTrack.format_time(race.last_lap_time)
	_best_label.text = "Best  " + RaceTrack.format_time(race.best_lap_time)

	match race.state:
		RaceTrack.State.WAITING:
			_show_message("Drive through the start gate to begin")
		RaceTrack.State.FINISHED:
			var text := "Finished!  %s" % RaceTrack.format_time(race.race_time)
			if race.new_best_race:
				text += "  -  New record!"
			_show_message(text + "\nPause > Restart to race again")
		_:
			# Flash the result for a few seconds after each lap.
			if race.current_lap > 1 and race.lap_time < 3.0:
				_show_message("Lap %s%s" % [RaceTrack.format_time(race.last_lap_time),
					"  -  Best lap!" if race.new_best_lap else ""])


## Keyboard hints don't apply on a phone, and the speedometer would sit under the Gas button.
func _layout_for_touch() -> void:
	_reset_hint = "tap Reset"
	$HintPanel.hide()
	var speed_panel : Control = $SpeedPanel
	speed_panel.offset_top = -520.0
	speed_panel.offset_bottom = -400.0


func _show_message(text : String) -> void:
	_message_panel.visible = true
	_message_label.text = text
