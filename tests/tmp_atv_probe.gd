extends Node3D

var car : VehicleController3D
var t := 0.0
var max_roll := 0.0
var next_log := 0.0

func _ready() -> void:
	add_child(load("res://scenes/proving_grounds/proving_grounds.tscn").instantiate())
	car = load("uid://bcgwrrwrk08cb").instantiate()
	car.position = Vector3(45, 0, -60)
	add_child(car)

func _physics_process(delta: float) -> void:
	t += delta
	var roll := rad_to_deg(asin(clampf(car.global_basis.x.y, -1, 1)))
	max_roll = maxf(max_roll, absf(roll))
	if t >= next_log:
		next_log += 0.25
		var fwd := -car.global_basis.z.dot(car.linear_velocity)
		var side := car.global_basis.x.dot(car.linear_velocity)
		print("z=%.1f" % car.global_position.z)
		print("t=%.1f fwd=%.1f m/s side=%.2f roll=%.1f max_roll=%.1f up=%.2f y=%.2f" % [t, fwd, side, roll, max_roll, car.global_basis.y.y, car.global_position.y])
