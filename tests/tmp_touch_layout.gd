extends Node

## Temporary: shows the in-game HUD as it looks on a touchscreen.
func _ready() -> void:
	var main : Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Bus.on_play_button_pressed.emit(&"race")
	var hud : Hud = main.get_node("HUDRoot/Hud")
	var touch : TouchControls = hud.get_node("%TouchControls")
	touch.force_visible = true
	touch.show()
	hud._layout_for_touch()
