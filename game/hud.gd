class_name Hud
extends CanvasLayer
## Pause menu everywhere, plus the sheep counter and completion screen in a level.
## Keeps running while the game is paused.

const PAUSED_TEXT := "Paused"
const COMPLETED_TEXT := "All three sheep are home!"

var _finished := false

@onready var counter: Label = $Counter
@onready var panel: Control = $Panel
@onready var title: Label = $Panel/Box/Title
@onready var main_button: Button = $Panel/Box/Main
@onready var restart_button: Button = $Panel/Box/Restart
@onready var farm_button: Button = $Panel/Box/Farm
@onready var controls: Label = $Controls
## Null on the farm.
@onready var _level := get_parent() as HerdingLevel


func _ready() -> void:
	main_button.pressed.connect(_on_main_pressed)
	counter.visible = _level != null
	restart_button.visible = _level != null
	farm_button.visible = _level != null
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


func _on_main_pressed() -> void:
	if _finished:
		_level.restart()
	else:
		resume()


func _on_completed() -> void:
	_finished = true
	_open(COMPLETED_TEXT, "Play again")
	restart_button.hide()


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		pause()


func _open(heading: String, button_text: String) -> void:
	title.text = heading
	main_button.text = button_text
	panel.show()
	main_button.grab_focus()


func _show_progress(total: int, goal: int) -> void:
	counter.text = "%d / %d" % [total, goal]
