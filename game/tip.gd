class_name Tip
extends Hint
## The key or button for something Turing can do right now, floating over it. No words:
## players learn by trying, and a tip never returns once its action has been used.

const HEIGHT := 56.0
const POP_TIME := 0.18

## Actions already used, until the game is closed.
static var learned := {}

var _target: Node3D
var _above := 0.0


func _init() -> void:
	super("", "", HEIGHT)
	hide()


## Safe to call every frame.
func say(about: String, target: Node3D, above: float) -> void:
	_target = target
	_above = above
	if action == about:
		return
	action = about
	show()
	_follow()
	pivot_offset = glyph.custom_minimum_size / 2.0
	scale = Vector2.ONE * 0.6
	create_tween().tween_property(self, "scale", Vector2.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hush() -> void:
	action = ""
	_target = null
	hide()


func _process(delta: float) -> void:
	super(delta)
	if _target:
		_follow()


func _follow() -> void:
	var spot := _target.get_global_transform_interpolated().origin + Vector3.UP * _above
	position = get_viewport().get_camera_3d().unproject_position(spot) - glyph.custom_minimum_size * Vector2(0.5, 1.0)
