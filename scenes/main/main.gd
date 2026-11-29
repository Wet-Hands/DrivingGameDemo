extends Node

@export var player_scene_uid : String
@export var level_scene_uid : String

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_init_references()
	
	$MainMenuRoot/PlayButton.pressed.connect(_on_play_button_pressed)
	#Bus.on_play_button_pressed.connect(_on_play_button_pressed)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

#----------------#
# Public Methods #
#----------------#

func init_player() -> void:
	var player_scene : PackedScene = load(player_scene_uid)
	var player_node : VehicleController3D = player_scene.instantiate()
	Ref.entity_root.add_child(player_node)
	print(player_scene)


func init_level() -> void:
	var level_scene : PackedScene = load(level_scene_uid)
	var level_node : Level3D = level_scene.instantiate()
	Ref.level_root.add_child(level_node)

#-----------------#
# Private Methods #
#-----------------#

func _init_references() -> void:
	Ref.level_root = $LevelRoot
	Ref.entity_root = $EntityRoot
	Ref.main_menu_root = $MainMenuRoot
	Ref.pause_root = $PauseRoot
	Ref.debug_root = $DebugRoot


func _on_play_button_pressed() -> void:
	init_level()
	init_player()
	$MainMenuRoot.hide()
