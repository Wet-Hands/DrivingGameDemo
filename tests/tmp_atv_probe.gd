extends Node3D

var car : VehicleController3D
var hud : Hud
var t := 0.0
var next_log := 0.0
var reset_count := 0

func _ready() -> void:
	add_child(load("res://scenes/proving_grounds/proving_grounds.tscn").instantiate())
	car = load("uid://bcgwrrwrk08cb").instantiate()
	# Upside down on the ground.
	car.transform = Transform3D(Basis(Vector3.FORWARD, PI) * Basis(Vector3.UP, 0.7), Vector3(10, 0.0, 10))
	add_child(car)
	car.vehicle_reset.connect(func(): reset_count += 1; print(">>> vehicle_reset at t=%.2f" % t))
	Ref.player = car
	hud = load("res://scenes/hud/hud.tscn").instantiate()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)

func _physics_process(delta: float) -> void:
	t += delta
	if t >= next_log:
		next_log += 0.5
		var flip_panel : Control = hud.get_node("%FlipPanel")
		print("t=%.1f up.y=%.2f reset_left=%.2f hud_prompt=%s resets=%d pos=%s" % [
			t, car.global_basis.y.y, car.auto_reset_time_left, flip_panel.visible, reset_count, car.global_position.snapped(Vector3.ONE * 0.01)])
