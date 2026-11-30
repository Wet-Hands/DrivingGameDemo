extends Node3D

## Temporary: autopilot drives one lap of the dirt track and logs race events.
var car : VehicleController3D
var race : RaceTrack
var curve : Curve3D
var path : Path3D
var t := 0.0
var next_log := 0.0
var surfaces := {}
var air_time := 0.0

func _ready() -> void:
	var level : Level3D = load("res://scenes/dirt_track/dirt_track.tscn").instantiate()
	add_child(level)
	race = level.get_node("RaceTrack")
	race.laps = 1
	path = level.get_node("Geometry/TrackPath")
	curve = path.curve
	car = load("uid://bcgwrrwrk08cb").instantiate()
	car.transform = level.get_spawn_transform()
	add_child(car)
	Ref.player = car
	race.race_started.connect(func(): print(">>> race_started t=%.2f" % t))
	race.lap_completed.connect(func(lap, time, best): print(">>> lap %d done: %s best=%s" % [lap, RaceTrack.format_time(time), best]))
	race.race_finished.connect(func(total, best): print(">>> FINISHED %s record=%s ghost_samples=%d" % [RaceTrack.format_time(total), best, race._ghost_positions.size()]))
	print("loaded best lap: ", RaceTrack.format_time(race.best_lap_time), " ghost samples: ", race._ghost_positions.size())

func _physics_process(delta : float) -> void:
	t += delta
	var local := path.to_local(car.global_position)
	var offset := curve.get_closest_offset(local)
	var target := path.to_global(curve.sample_baked(fposmod(offset + 7.0, curve.get_baked_length())))
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	var to_target := target - car.global_position
	to_target.y = 0.0
	var angle := fwd.signed_angle_to(to_target, Vector3.UP)
	var steer := clampf(angle / 0.35, -1.0, 1.0)
	_set_axis("turn_left", "turn_right", steer)
	var throttle := 1.0 if absf(angle) < 0.5 or car.forward_speed < 9.0 else 0.0
	_set_axis("acceleration", "deceleration", throttle)

	if car.grounded_wheel_count == 0: air_time += delta
	if car.current_surface:
		var surface_name := car.current_surface.display_name
		surfaces[surface_name] = maxf(surfaces.get(surface_name, 0.0), car.forward_speed)
	var near_jump := offset > 100.0 and offset < 140.0
	if t >= next_log or (near_jump and fmod(t, 0.25) < delta):
		if t >= next_log: next_log += 2.0
		print("t=%.2f off=%.0f v=%.1f next_cp=%d lap=%d time=%s surf=%s up=%.2f air=%.1fs ghost_visible=%s" % [
			t, offset, car.forward_speed, race.next_checkpoint, race.current_lap, RaceTrack.format_time(race.race_time),
			car.current_surface.display_name if car.current_surface else "-", car.global_basis.y.y, air_time, race._ghost.visible])
	if race.state == RaceTrack.State.FINISHED and t > 0:
		print("max speed by surface: ", surfaces)
		set_physics_process(false)
		get_tree().quit()

func _set_axis(positive : StringName, negative : StringName, value : float) -> void:
	if value > 0.0:
		Input.action_press(positive, value)
		Input.action_release(negative)
	elif value < 0.0:
		Input.action_press(negative, -value)
		Input.action_release(positive)
	else:
		Input.action_release(positive)
		Input.action_release(negative)
