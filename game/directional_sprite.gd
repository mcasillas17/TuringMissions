class_name DirectionalSprite
extends Sprite3D
## A camera-facing character sheet: 8 rows (E, SE, S, SW, W, NW, N, NE) by 4 walk drawings.
## Column 0 doubles as the standing pose. The lowest drawn pixel sits at the node's origin.
## A 4 by 2 sheet is a turnaround: one drawing per direction, in the same order. It hops along
## in any direction that has no run strip yet.

const DRAWINGS_PER_SECOND := 12.0
const HOPS_PER_SECOND := 4.0
const HOP_HEIGHT := 0.12
const RUN_DRAWINGS := 6
const REST_DRAWINGS := 8
const SIT_AFTER := 5.0
const TILT_AFTER := 3.0
const REST_DRAWING_TIME := 0.15
const BLINK_AT := 1.6
const BARK_TIME := 0.3
const DIRECTIONS := ["right", "front-right", "front", "front-left", "left", "back-left", "back", "back-right"]
const SECTOR := PI / 4.0
const BORDER_MARGIN := deg_to_rad(8.0)

@export var shadow_size := Vector2(1.1, 0.7)
## Optional second sheet drawn on top in one color, such as a sheep's ribbon.
@export var overlay_texture: Texture2D
@export var overlay_color := Color.WHITE

## Start of the paths to "-run-<direction>.png" strips, "-bark.png" and "-idle-sit-tilt.png", all on one ground
## line with the standing sheet. New strips are picked up by name.
@export var strips := ""

var moving := false
var row := 2

var _time := 0.0
var _rest_time := 0.0
var _overlay: Sprite3D
var _runs: Array[Texture2D] = []
var _rest: Texture2D
var _bark: Texture2D
var _bark_time := 0.0

@onready var _ground_offset := offset.y
@onready var _standing := texture
@onready var _columns := hframes
@onready var _rows := vframes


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
	add_child(make_shadow(shadow_size))
	if strips:
		for direction: String in DIRECTIONS:
			_runs.append(_load_strip("-run-%s.png" % direction))
		_rest = _load_strip("-idle-sit-tilt.png")
		_bark = _load_strip("-bark.png")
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


## Back on his feet at once, for an action that does not move him.
func wake() -> void:
	_rest_time = 0.0


## Opens his mouth for a moment. While he runs, the run keeps playing.
func bark() -> void:
	wake()
	_bark_time = BARK_TIME


func _process(delta: float) -> void:
	_time = _time + delta if moving else 0.0
	_rest_time = 0.0 if moving else _rest_time + delta
	_bark_time -= delta
	offset.y = _ground_offset
	if moving and _runs and _runs[row]:
		_show(_runs[row], RUN_DRAWINGS, 1)
		frame = int(_time * DRAWINGS_PER_SECOND) % RUN_DRAWINGS
	elif _bark and _bark_time > 0.0 and not moving:
		_show(_bark, 4, 2)
		frame = row
	elif _rest and _rest_time >= SIT_AFTER:
		_show(_rest, REST_DRAWINGS, 1)
		frame = _rest_drawing(_rest_time - SIT_AFTER)
		row = 2  # he turned to the camera to sit
	else:
		_show(_standing, _columns, _rows)
		_stand_or_step()
	if _overlay:
		_overlay.frame = frame
		_overlay.offset = offset


func _stand_or_step() -> void:
	if hframes * vframes == 8:
		frame = row
		offset.y += absf(sin(_time * HOPS_PER_SECOND * PI)) * HOP_HEIGHT / pixel_size
	else:
		frame_coords = Vector2i(int(_time * DRAWINGS_PER_SECOND) % hframes, row)


## Sits down, blinks once, then tilts his head and stays that way.
func _rest_drawing(time: float) -> int:
	if time >= TILT_AFTER:
		return mini(4 + int((time - TILT_AFTER) / REST_DRAWING_TIME), 7)
	if time < REST_DRAWING_TIME:
		return 1
	return 3 if time >= BLINK_AT and time < BLINK_AT + REST_DRAWING_TIME else 2


func _show(sheet: Texture2D, columns: int, rows: int) -> void:
	if texture == sheet:
		return
	texture = sheet
	hframes = columns
	vframes = rows


func _load_strip(ending: String) -> Texture2D:
	return load(strips + ending) if ResourceLoader.exists(strips + ending) else null


## Soft dark spot on the ground, for characters and scenery.
static func make_shadow(size: Vector2) -> Sprite3D:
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
	shadow.scale = Vector3(size.x, 1.0, size.y)
	shadow.position.y = 0.02
	return shadow
