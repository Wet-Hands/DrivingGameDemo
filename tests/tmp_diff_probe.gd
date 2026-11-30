extends Node3D

## Temporary: same tight circle with LOCKED and OPEN differential; compare turning radius.
var car : VehicleController3D
var t := 0.0
var phase := 0
var yaw_samples := 0.0
var speed_samples := 0.0
var samples := 0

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
	_start_phase()

func _start_phase() -> void:
	car.differential = VehicleController3D.Differential.LOCKED if phase == 0 else VehicleController3D.Differential.OPEN
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(phase * 40.0, 0.0, 0.0))
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	t = 0.0
	yaw_samples = 0.0
	speed_samples = 0.0
	samples = 0
	Input.action_press("acceleration", 0.6)
	Input.action_press("turn_left", 1.0)

func _physics_process(delta : float) -> void:
	if phase > 1: return
	t += delta
	if t > 2.5:
		yaw_samples += car.angular_velocity.y
		speed_samples += car.linear_velocity.length()
		samples += 1
	if t >= 5.0:
		var yaw_rate := yaw_samples / samples
		var speed := speed_samples / samples
		print("%s diff: speed=%.2f m/s yaw_rate=%.2f rad/s turn_radius=%.2f m" % [
			"LOCKED" if phase == 0 else "OPEN  ", speed, yaw_rate, speed / maxf(absf(yaw_rate), 0.001)])
		phase += 1
		if phase > 1:
			get_tree().quit()
		else:
			_start_phase()
