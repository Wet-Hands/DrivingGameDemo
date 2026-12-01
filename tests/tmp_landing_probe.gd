extends Node3D

## Temporary: drops the ATV from a big height at speed onto flat ground and logs the wheels.
const DROP_HEIGHT := 10.0
var car : VehicleController3D
var t := 0.0
var next_log := 0.0
var landed_at := -1.0

func _ready() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1000, 1, 1000)
	shape.shape = box
	shape.position.y = -1.5 # Top surface at y = -1, like the levels.
	floor_body.add_child(shape)
	add_child(floor_body)
	car = load("uid://bcgwrrwrk08cb").instantiate()
	car.position = Vector3(0, DROP_HEIGHT, 0)
	add_child(car)
	car.linear_velocity = Vector3(0, 0, -12)
	Ref.player = car

func _physics_process(delta : float) -> void:
	t += delta
	if landed_at < 0.0 and car.grounded_wheel_count > 0:
		landed_at = t
	if t >= next_log:
		next_log += 0.2
		var lengths := PackedStringArray()
		for w in car.wheels:
			lengths.append("%s%.2f" % ["" if w.has_contact else "!", w.spring_length])
		print("t=%.1f y=%.2f vy=%.1f v=%.1f grounded=%d springs=[%s] (! = no contact)" % [
			t, car.global_position.y, car.linear_velocity.y, car.forward_speed, car.grounded_wheel_count, ", ".join(lengths)])
	if landed_at > 0.0 and t > landed_at + 3.0:
		get_tree().quit()
