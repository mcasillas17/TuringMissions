class_name Hud
extends CanvasLayer
## Pause menu everywhere, plus the sheep counter and completion screen in a level.
## Keeps running while the game is paused.

const PAUSED_TEXT := "Paused"
const COMPLETED_TEXT := "All the sheep are home!"
const WAITING := preload("res://art/production/ui/sheep-empty.png")
const HOME := preload("res://art/production/ui/sheep-home.png")
const WAITING_TINT := Color(0.4, 0.35, 0.35)  # the pale outline gets lost against the sky
const FACE_SIZE := Vector2(64, 64)

var tip := Tip.new()

var _finished := false

@onready var counter: HBoxContainer = $Counter
@onready var panel: Control = $Panel
@onready var title: Label = $Panel/Box/Title
@onready var main_button: Button = $Panel/Box/Main
@onready var restart_button: Button = $Panel/Box/Restart
@onready var farm_button: Button = $Panel/Box/Farm
@onready var controls: HBoxContainer = $Panel/Box/Controls
## Null on the farm.
@onready var _level := get_parent() as HerdingLevel


func _ready() -> void:
	add_child(tip)
	move_child(tip, 0)  # under the menus
	main_button.pressed.connect(_on_main_pressed)
	restart_button.visible = _level != null
	farm_button.visible = _level != null
	var last := ["grab", "Grab"] if _level else ["interact", "Ride"]
	for hint: Array in [["move", "Move"], ["bark", "Bark"], last]:
		controls.add_child(Hint.new(hint[0], hint[1]))
	if _level:
		_show_progress(0, _level.data.sheep_positions.size())
		_level.progress.connect(_show_progress)
		_level.completed.connect(_on_completed)
		restart_button.pressed.connect(_level.restart)
		farm_button.pressed.connect(_level.return_to_farm)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		if get_tree().paused:
			resume()
		else:
			pause()


func pause() -> void:
	if _finished or Fade.busy:
		return
	get_tree().paused = true
	_open(PAUSED_TEXT, "Resume")


func resume() -> void:
	get_tree().paused = false
	panel.hide()
	tip.visible = tip.action != ""


func _on_main_pressed() -> void:
	if _finished:
		_level.restart()
	else:
		resume()


func _on_completed() -> void:
	_finished = true
	restart_button.hide()
	controls.hide()
	$Panel/Box/Celebrate.show()
	$Confetti.position = Vector2(get_viewport().get_visible_rect().size.x / 2.0, -40.0)
	$Confetti.emitting = true
	_open(COMPLETED_TEXT, "Play again")


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		pause()


func _open(heading: String, button_text: String) -> void:
	title.text = heading
	main_button.text = button_text
	tip.hide()
	panel.show()
	main_button.grab_focus()


## One sheep face for each sheep, filled in as they come home.
func _show_progress(total: int, goal: int) -> void:
	while counter.get_child_count() < goal:
		var face := TextureRect.new()
		face.custom_minimum_size = FACE_SIZE
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		counter.add_child(face)
	for i in goal:
		var face: TextureRect = counter.get_child(i)
		face.texture = HOME if i < total else WAITING
		face.self_modulate = Color.WHITE if i < total else WAITING_TINT
