extends CanvasLayer
## Autoload. Fades the game in when it opens, and out and back in between places.

const OPENING_TIME := 1.4
const OUT_TIME := 0.5
const IN_TIME := 0.7
const DARK := Color(0.1, 0.08, 0.15)

## True from the moment a journey starts until the new place is fully visible.
var busy := false

var _cover := ColorRect.new()
var _tween: Tween


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover.color = DARK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	_fade(0.0, OPENING_TIME)


## Ignored while another journey is under way.
func to_scene(path: String) -> void:
	if busy:
		return
	busy = true
	await _fade(1.0, OUT_TIME).finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await _fade(0.0, IN_TIME).finished
	busy = false


func darkness() -> float:
	return _cover.color.a


func _fade(to: float, time: float) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_cover, "color:a", to, time).set_trans(Tween.TRANS_SINE)
	return _tween
