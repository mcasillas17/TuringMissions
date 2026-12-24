class_name DirectionalSprite
extends Sprite3D
## A camera-facing character sheet: 8 rows (E, SE, S, SW, W, NW, N, NE) by 4 walk drawings.
## Column 0 doubles as the standing pose. The lowest drawn pixel sits at the node's origin.
## A 4 by 2 sheet is a turnaround: one drawing per direction, in the same order, that hops along.

const DRAWINGS_PER_SECOND := 12.0
const HOPS_PER_SECOND := 4.0
const HOP_HEIGHT := 0.12
const SECTOR := PI / 4.0
const BORDER_MARGIN := deg_to_rad(8.0)

@export var shadow_size := Vector2(1.1, 0.7)
## Optional second sheet drawn on top in one color, such as a sheep's ribbon.
@export var overlay_texture: Texture2D
@export var overlay_color := Color.WHITE

var moving := false
var row := 2

var _time := 0.0
var _overlay: Sprite3D

@onready var _ground_offset := offset.y


## Row for a ground direction. Keeps the current row until clearly past its border, to avoid flicker.
static func nearest_row(dir: Vector3, current_row: int) -> int:
	if Vector2(dir.x, dir.z).length() < 0.01:
		return current_row
	var angle := atan2(dir.z, dir.x)
	if absf(angle_difference(current_row * SECTOR, angle)) <= SECTOR / 2.0 + BORDER_MARGIN:
		return current_row
	return posmod(roundi(angle / SECTOR), 8)


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Turing uses a depth prepass to keep translucent pencil strokes at the fur tips.
	if alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED:
		alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_make_shadow())
	if overlay_texture:
		_overlay = Sprite3D.new()
		_overlay.texture = overlay_texture
		_overlay.hframes = hframes
		_overlay.vframes = vframes
		_overlay.pixel_size = pixel_size
		_overlay.offset = offset
		_overlay.billboard = billboard
		_overlay.alpha_cut = alpha_cut
		_overlay.modulate = overlay_color
		_overlay.cast_shadow = cast_shadow
		_overlay.position = Vector3(0, 0.02, 0.03)  # just in front, towards the fixed camera
		add_child(_overlay)


func face(dir: Vector3) -> void:
	row = nearest_row(dir, row)


func _process(delta: float) -> void:
	_time = _time + delta if moving else 0.0
	if hframes * vframes == 8:
		frame = row
		offset.y = _ground_offset + absf(sin(_time * HOPS_PER_SECOND * PI)) * HOP_HEIGHT / pixel_size
	else:
		frame_coords = Vector2i(int(_time * DRAWINGS_PER_SECOND) % hframes, row)
	if _overlay:
		_overlay.frame = frame


func _make_shadow() -> Sprite3D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.12, 0.08, 0.15, 0.5))
	gradient.set_color(1, Color(0.12, 0.08, 0.15, 0.0))
	var spot := GradientTexture2D.new()
	spot.gradient = gradient
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	var shadow := Sprite3D.new()
	shadow.texture = spot
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.axis = Vector3.AXIS_Y
	shadow.pixel_size = 1.0 / spot.get_width()
	shadow.scale = Vector3(shadow_size.x, 1.0, shadow_size.y)
	shadow.position.y = 0.02
	return shadow
