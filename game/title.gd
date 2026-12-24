class_name Title
extends Control
## The first screen: logo, Turing in the wind, and a small menu.

const BREATH_TIME := 1.6
const BREATH := 1.012

@onready var logo: TextureRect = $Logo
@onready var turing: TextureRect = $Turing
@onready var play_button: Button = $Menu/Play
@onready var quit_button: Button = $Menu/Quit


func _ready() -> void:
	play_button.pressed.connect(func() -> void: Fade.to_scene(Farm.SCENE_PATH))
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	play_button.grab_focus()
	var breath := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	breath.tween_property(turing, "scale:y", BREATH, BREATH_TIME)
	breath.tween_property(turing, "scale:y", 1.0, BREATH_TIME)
