extends Node3D

func _ready() -> void:
	add_child(load("res://scenes/proving_grounds/proving_grounds.tscn").instantiate())
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 110, 70)
	cam.look_at(Vector3(0, 0, -75))
	cam.far = 1000.0
	cam.current = true
