extends Node3D

func _ready() -> void:
	add_child(load("res://scenes/dirt_track/dirt_track.tscn").instantiate())
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(40, 120, 90)
	cam.look_at(Vector3(40, 0, -5))
	cam.far = 1000.0
	cam.current = true
