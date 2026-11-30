extends Node3D

## Temporary: drops the car from height three times and holds a lean input in the air.
var car : VehicleController3D
var t := 0.0
var phase := -1
const PHASES := [["none", ""], ["lean_forward", "lean_forward"], ["lean_back", "lean_back"], ["turn_left", "turn_left"]]
var start_pitch := 0.0
var start_roll := 0.0

func _ready() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(500, 1, 500)
	shape.shape = box
	shape.position.y = -1.5
	floor_body.add_child(shape)
	add_child(floor_body)
	car = load("uid://bcgwrrwrk08cb").instantiate()
	add_child(car)
	_next_phase()

func _next_phase() -> void:
	for p in PHASES:
		if p[1] != "": Input.action_release(p[1])
	phase += 1
	if phase >= PHASES.size():
		get_tree().quit()
		return
	t = 0.0
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(phase * 10.0, 20.0, 0))
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	if PHASES[phase][1] != "":
		Input.action_press(PHASES[phase][1])

func _physics_process(delta: float) -> void:
	if phase >= PHASES.size(): return
	t += delta
	if is_equal_approx(t, delta):
		return
	if t >= 0.8:
		var pitch := rad_to_deg(asin(clampf(-car.global_basis.z.y, -1, 1)))
		var roll := rad_to_deg(asin(clampf(car.global_basis.x.y, -1, 1)))
		var local_spin := car.global_basis.inverse() * car.angular_velocity
		var yaw := rad_to_deg(car.global_rotation.y)
		print("%-12s after 0.8s air: pitch=%.1f yaw=%.1f roll=%.1f spin(local)=%s grounded=%d lean=%s" % [
			PHASES[phase][0], pitch, yaw, roll, local_spin.snapped(Vector3.ONE * 0.01), car.grounded_wheel_count, car.lean])
		_next_phase()
