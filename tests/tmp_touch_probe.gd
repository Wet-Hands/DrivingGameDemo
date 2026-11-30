extends Node

## Temporary: boots Main into free roam, forces the touch controls on and drives them with
## real InputEventScreenTouch / ScreenDrag events (two fingers at once).
var main : Node
var touch : TouchControls
var arm : CameraSpringArm
var t := 0.0
var step := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Keep checking after the Pause tap.
	main = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Bus.on_play_button_pressed.emit(&"free_roam")
	touch = main.get_node("HUDRoot/Hud/%TouchControls")
	touch.force_visible = true
	touch.show()
	await get_tree().process_frame
	arm = Ref.player.get_node("SpringArm3D")
	print("touch visible=", touch.is_visible_in_tree(), " hint hidden? (forced after ready, layout unchanged) ")

func _center(path : String) -> Vector2:
	var c : Control = touch.get_node(path)
	return get_viewport().get_final_transform() * c.get_global_rect().get_center()

func _touch(index : int, pos : Vector2, pressed : bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)

func _drag(index : int, pos : Vector2, relative : Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = relative
	Input.parse_input_event(e)

func _physics_process(delta : float) -> void:
	if touch == null or !is_instance_valid(Ref.player): return
	t += delta
	var car := Ref.player
	match step:
		0 when t > 0.5:
			_touch(0, _center("Gas"), true) # finger 0 holds gas
			var stick := _center("Stick")
			_touch(1, stick, true) # finger 1 on the stick...
			_drag(1, stick + Vector2(-110, 0), Vector2(-110, 0)) # ...pushed left = steer left
			step = 1
		1 when t > 2.5:
			print("gas+steer: speed=%.1f yaw_rate=%.2f turn_left=%.2f accel=%.2f wheel_angle=%.1f" % [
				car.forward_speed, car.angular_velocity.y, Input.get_action_strength("turn_left"),
				Input.get_action_strength("acceleration"), rad_to_deg(car.wheels[0].rotation.y)])
			_touch(1, _center("Stick"), false)
			_touch(0, _center("Gas"), false)
			step = 2
		2 when t > 2.7:
			print("released: accel=%.2f turn_left=%.2f" % [Input.get_action_strength("acceleration"), Input.get_action_strength("turn_left")])
			# Finger on empty screen orbits the camera; an emulated mouse motion must not.
			var yaw_before := arm._yaw_offset
			_touch(2, Vector2(960, 300), true)
			_drag(2, Vector2(1060, 300), Vector2(100, 0))
			_touch(2, Vector2(1060, 300), false)
			await get_tree().process_frame
			var yaw_after_drag := arm._yaw_offset
			var fake := InputEventMouseMotion.new()
			fake.device = InputEvent.DEVICE_ID_EMULATION
			fake.relative = Vector2(300, 0)
			Input.parse_input_event(fake)
			await get_tree().process_frame
			print("camera: yaw before=%.3f after drag=%.3f after emulated mouse=%.3f" % [yaw_before, yaw_after_drag, arm._yaw_offset])
			step = 3
		3 when t > 3.0:
			_touch(3, _center("Pause"), true)
			_touch(3, _center("Pause"), false)
			step = 4
	if step == 4:
		await get_tree().process_frame
		await get_tree().process_frame
		print("after Pause tap: tree paused=", get_tree().paused, " pause menu visible=", main.get_node("PauseRoot/PauseMenu").visible)
		get_tree().quit()
		step = 5
