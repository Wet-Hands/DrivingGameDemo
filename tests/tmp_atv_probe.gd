extends Node3D

## Temporary drive probe: set SPAWN and watch the log.
const SPAWN := Transform3D(Basis.IDENTITY, Vector3(45, 0, -60))

var car : VehicleController3D
var t := 0.0
var next_log := 0.0
var max_air_pitch := 0.0
var min_air_pitch := 0.0

func _ready() -> void:
	add_child(load("res://scenes/proving_grounds/proving_grounds.tscn").instantiate())
	car = load("uid://bcgwrrwrk08cb").instantiate()
	car.transform = SPAWN
	add_child(car)
	Ref.player = car

func _physics_process(delta: float) -> void:
	t += delta
	var pitch := rad_to_deg(asin(clampf(-car.global_basis.z.y, -1, 1)))
	var roll := rad_to_deg(asin(clampf(car.global_basis.x.y, -1, 1)))
	if car.grounded_wheel_count == 0:
		max_air_pitch = maxf(max_air_pitch, pitch)
		min_air_pitch = minf(min_air_pitch, pitch)
	if t >= next_log:
		next_log += 0.25
		var surf := car.current_surface.display_name if car.current_surface else "-"
		print("t=%.2f v=%.1f pos=%s grounded=%d pitch=%.1f roll=%.1f lean=%s surf=%s air_pitch[%.1f..%.1f]" % [
			t, car.forward_speed, car.global_position.snapped(Vector3.ONE * 0.1), car.grounded_wheel_count,
			pitch, roll, car.lean.snapped(Vector2.ONE * 0.01), surf, min_air_pitch, max_air_pitch])
