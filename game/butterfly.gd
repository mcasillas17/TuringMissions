class_name Butterfly
extends Sprite3D
## Flutters around its flowers.

const SIZE := 0.0016
const WINGBEATS := 10.0

var home := Vector3.ZERO

var _time := randf() * 10.0


func _init(around := Vector3.ZERO) -> void:
	home = around
	texture = load("res://art/production/ambient/butterfly.png")
	hframes = 4
	pixel_size = SIZE
	alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	_time += delta
	frame = int(_time * WINGBEATS) % hframes
	position = home + Vector3(sin(_time * 0.7) * 1.3, 1.1 + sin(_time * 2.3) * 0.25, cos(_time * 0.5) * 0.7)
