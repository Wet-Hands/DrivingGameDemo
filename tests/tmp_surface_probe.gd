extends Node3D

## Temporary: same throttle-then-turn run on the asphalt lane and the sand lane.
const LANES := [["Sand", 36.0]]
var car : VehicleController3D
var phase := 0
var t := 0.0
var max_slide := 0.0
var yaw_total := 0.0
var samples := 0

func _ready() -> void:
	add_child(load("res://scenes/proving_grounds/proving_grounds.tscn").instantiate())
	car = load("uid://bcgwrrwrk08cb").instantiate()
	add_child(car)
	Ref.player = car
	_start()

func _start() -> void:
	# Facing east (+X), at the start of the lane.
	car.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-40, 0, LANES[phase][1]))
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	for wheel in car.wheels:
		wheel.rotation.y = 0.0
	t = 0.0
	max_slide = 0.0
	yaw_total = 0.0
	samples = 0
	Input.action_release("turn_left")
	Input.action_press("acceleration")

func _physics_process(delta : float) -> void:
	if phase >= LANES.size(): return
	# Turn once well onto the lane, at whatever speed the run-up gave.
	if t == 0.0 and car.global_position.x < 25.0: return
	if t == 0.0:
		print("%-7s entering the turn at %.1f m/s  surface=%s" % [LANES[phase][0], car.forward_speed,
			car.current_surface.display_name if car.current_surface else "-"])
		Input.action_press("turn_left")
	t += delta
	if true:
		max_slide = maxf(max_slide, absf(car.global_basis.x.dot(car.linear_velocity)))
		yaw_total += car.angular_velocity.y
		samples += 1
	if t >= 1.0:
		print("%-7s 1 s of full left: max sideways slide=%.2f m/s  avg turn rate=%.2f rad/s  speed=%.1f  surface=%s" % [
			LANES[phase][0], max_slide, yaw_total / samples, car.forward_speed,
			car.current_surface.display_name if car.current_surface else "-"])
		phase += 1
		if phase >= LANES.size():
			Input.action_release("turn_left")
			Input.action_release("acceleration")
			get_tree().quit()
		else:
			_start()
