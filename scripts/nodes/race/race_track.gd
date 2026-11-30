# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Ian Day
#
# This file is part of DrivingGameDemo, released under the MIT License.
# See the LICENSE file in the project root for full license text.

## Lap race over an ordered list of checkpoints. checkpoints[0] is the start/finish line.
## The timer starts when the player first crosses it; each checkpoint must be taken in
## order for a lap to count. Best lap, best race and the best lap's ghost are saved to disk.
class_name RaceTrack
extends Node3D

signal race_started
signal lap_completed(lap : int, lap_time : float, is_best : bool)
signal race_finished(total_time : float, is_best : bool)

enum State { WAITING, RACING, FINISHED }

const SAVE_PATH := "user://race_records.cfg"
## Seconds between ghost samples.
const GHOST_INTERVAL := 0.05

@export var laps := 3
## In driving order. The first one is the start/finish line.
@export var checkpoints : Array[Checkpoint]
## Key for saved records, so each track keeps its own.
@export var track_id := "track"

var state := State.WAITING
## 1-based lap being driven (0 before the start).
var current_lap := 0
## Index into checkpoints of the gate to drive through next.
var next_checkpoint := 0
var race_time := 0.0
var lap_time := 0.0
var last_lap_time := -1.0
var best_lap_time := INF
var best_race_time := INF
## Set when the last lap or race beat the saved record. Read by the HUD.
var new_best_lap := false
var new_best_race := false

var _recording_positions := PackedVector3Array()
var _recording_rotations : Array[Quaternion] = []
var _ghost_positions := PackedVector3Array()
var _ghost_rotations : Array[Quaternion] = []
var _record_timer := 0.0
var _ghost : MeshInstance3D


func _ready() -> void:
	Ref.race = self
	for checkpoint in checkpoints:
		checkpoint.body_crossed.connect(_on_checkpoint_crossed)
	_load_records()
	_build_ghost()
	_update_highlights()


func _exit_tree() -> void:
	# A restart adds the new track before this one is freed, so only clear our own reference.
	if Ref.race == self:
		Ref.race = null


func _physics_process(delta : float) -> void:
	if state != State.RACING: return
	race_time += delta
	lap_time += delta

	_record_timer += delta
	if _record_timer >= GHOST_INTERVAL and is_instance_valid(Ref.player):
		_record_timer -= GHOST_INTERVAL
		_recording_positions.append(Ref.player.global_position)
		_recording_rotations.append(Ref.player.global_basis.get_rotation_quaternion())

	_update_ghost()

#----------------#
# Public Methods #
#----------------#

static func format_time(seconds : float) -> String:
	if seconds < 0.0 or is_inf(seconds): return "--:--.--"
	var minutes := int(seconds / 60.0)
	return "%d:%05.2f" % [minutes, seconds - minutes * 60.0]

#-----------------#
# Private Methods #
#-----------------#

func _on_checkpoint_crossed(checkpoint : Checkpoint, body : Node3D) -> void:
	if body != Ref.player or state == State.FINISHED: return
	if checkpoints.find(checkpoint) != next_checkpoint: return # Wrong gate or out of order.

	if state == State.WAITING:
		_start_race()
	elif next_checkpoint == 0:
		_complete_lap()
		if state == State.FINISHED:
			_update_highlights()
			return

	next_checkpoint = (next_checkpoint + 1) % checkpoints.size()
	_update_highlights()


func _start_race() -> void:
	state = State.RACING
	current_lap = 1
	race_time = 0.0
	_start_lap_recording()
	race_started.emit()


func _complete_lap() -> void:
	last_lap_time = lap_time
	new_best_lap = lap_time < best_lap_time
	if new_best_lap:
		best_lap_time = lap_time
		_ghost_positions = _recording_positions
		_ghost_rotations = _recording_rotations
		_save_records()
	lap_completed.emit(current_lap, lap_time, new_best_lap)

	if current_lap >= laps:
		state = State.FINISHED
		new_best_race = race_time < best_race_time
		if new_best_race:
			best_race_time = race_time
			_save_records()
		_ghost.visible = false
		race_finished.emit(race_time, new_best_race)
		return

	current_lap += 1
	_start_lap_recording()


func _start_lap_recording() -> void:
	lap_time = 0.0
	_record_timer = 0.0
	_recording_positions = PackedVector3Array()
	_recording_rotations = []


func _update_highlights() -> void:
	for i in checkpoints.size():
		var highlight := Checkpoint.Highlight.INACTIVE
		if state != State.FINISHED and i == next_checkpoint:
			highlight = Checkpoint.Highlight.NEXT
		elif i == 0:
			highlight = Checkpoint.Highlight.FINISH
		checkpoints[i].set_highlight(highlight)


func _build_ghost() -> void:
	_ghost = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 0.5, 2.0) # Same footprint as the ATV body.
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.4, 0.8, 1.0, 0.35)
	mesh.material = material
	_ghost.mesh = mesh
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.top_level = true
	_ghost.visible = false
	add_child(_ghost)


## Replays the best lap in sync with the current lap's timer.
func _update_ghost() -> void:
	var count := _ghost_positions.size()
	if count < 2:
		_ghost.visible = false
		return
	var sample := lap_time / GHOST_INTERVAL
	var index := int(sample)
	if index >= count - 1:
		_ghost.visible = false # The ghost has finished its lap.
		return
	var weight := sample - index
	_ghost.visible = true
	_ghost.global_transform = Transform3D(
		Basis(_ghost_rotations[index].slerp(_ghost_rotations[index + 1], weight)),
		_ghost_positions[index].lerp(_ghost_positions[index + 1], weight))


func _load_records() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK: return
	best_lap_time = config.get_value(track_id, "best_lap", INF)
	best_race_time = config.get_value(track_id, "best_race", INF)
	_ghost_positions = config.get_value(track_id, "ghost_positions", PackedVector3Array())
	_ghost_rotations.assign(config.get_value(track_id, "ghost_rotations", []))
	if _ghost_rotations.size() != _ghost_positions.size():
		_ghost_positions.clear()
		_ghost_rotations.clear()


func _save_records() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH) # Keep other tracks' records.
	config.set_value(track_id, "best_lap", best_lap_time)
	config.set_value(track_id, "best_race", best_race_time)
	config.set_value(track_id, "ghost_positions", _ghost_positions)
	config.set_value(track_id, "ghost_rotations", _ghost_rotations)
	config.save(SAVE_PATH)
