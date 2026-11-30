extends Node3D

var car : VehicleController3D
var arm : SpringArm3D
var cam : Camera3D
var t := 0.0
var next_log := 0.0
var max_cam_roll := 0.0

func _ready() -> void:
	add_child(load("res://scenes/proving_grounds/proving_grounds.tscn").instantiate())
	car = load("uid://bcgwrrwrk08cb").instantiate()
	# Dropped from 3 m with a tumble so it lands on its roof.
	car.transform = Transform3D(Basis.from_euler(Vector3(0.3, 0.6, 2.6)), Vector3(0, 2.0, 0))
	add_child(car)
	car.angular_velocity = Vector3(1.5, 0.0, 4.0)
	arm = car.get_node("SpringArm3D")
	cam = arm.get_node("Camera3D")

func _physics_process(delta: float) -> void:
	t += delta
	var cam_roll := rad_to_deg(asin(clampf(cam.global_basis.x.y, -1, 1)))
	max_cam_roll = maxf(max_cam_roll, absf(cam_roll))
	if t >= next_log:
		next_log += 0.25
		print("t=%.2f car_up.y=%.2f | cam_roll=%.2f max_cam_roll=%.2f arm_len=%.2f cam_dist=%.2f yaw=%.1f" % [
			t, car.global_basis.y.y, cam_roll, max_cam_roll, arm.spring_length,
			cam.global_position.distance_to(arm.global_position), rad_to_deg(arm.global_rotation.y)])
