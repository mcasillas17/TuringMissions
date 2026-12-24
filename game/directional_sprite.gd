class_name DirectionalSprite
extends Sprite3D
## A camera-facing character sheet: 8 rows (E, SE, S, SW, W, NW, N, NE) by 4 walk drawings.
## Column 0 doubles as the standing pose. The lowest drawn pixel sits at the node's origin.
## A 4 by 2 sheet is a turnaround: one drawing per direction, in the same order. It hops along
## in any direction that has no run strip yet.

const DRAWINGS_PER_SECOND := 12.0
const HOPS_PER_SECOND := 4.0
const HOP_HEIGHT := 0.12
const STRIP_DRAWINGS := 6
const PASTIME_DRAWINGS_PER_SECOND := 3.0
const REST_DRAWINGS := 8
const SIT_AFTER := 5.0
const REST_DRAWING_TIME := 0.15
## Columns of the resting sheet.
const LOWERING := 1
const SITTING := 2
const BLINKING := 3
const GLANCING := 4
const BARK_TIME := 0.3
const DIRECTIONS := ["right", "front-right", "front", "front-left", "left", "back-left", "back", "back-right"]
const SECTOR := PI / 4.0
const BORDER_MARGIN := deg_to_rad(8.0)

@export var shadow_size := Vector2(1.1, 0.7)
## Optional second sheet drawn on top in one color, such as a sheep's ribbon.
@export var overlay_texture: Texture2D
@export var overlay_color := Color.WHITE

## Start of the paths to the "-<action>-<direction>.png" strips, all on one ground line with the
## standing sheet. New strips are picked up by name.
@export var strips := ""
@export var actions: Array[String] = ["run"]
## Endings of the strips when the overlay has its own, such as "-base" and "-bow".
@export var strip_ending := ""
@export var overlay_ending := ""

## Which strip plays while moving.
var gait := "run"
## Strip that plays while standing still, or none.
var pastime := ""
var moving := false
var row := 2

var _time := 0.0
var _rest_time := 0.0
var _overlay: Sprite3D
var _strips := {}
## Overlay for each sheet.
var _bows := {}
var _rest: Texture2D
var _bark: Texture2D
## What he does next while sitting: pairs of drawing and seconds.
var _poses := []
var _pose := SITTING
var _pose_time := 0.0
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
		for action in actions:
			for direction: String in DIRECTIONS:
				var path := "-%s-%s" % [action, direction]
				_strips[action + direction] = _load_strip(path + strip_ending + ".png")
				if overlay_ending:
					_bows[_strips[action + direction]] = _load_strip(path + overlay_ending + ".png")
		_rest = _load_strip("-idle-sit-tilt.png")
		_bark = _load_strip("-bark.png")
	if overlay_texture:
		_bows[texture] = overlay_texture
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
	if _rest_time < SIT_AFTER:
		_poses = [[LOWERING, REST_DRAWING_TIME], [SITTING, 1.5]]
		_pose_time = 0.0
	var strip: Texture2D = _strips.get((gait if moving else pastime) + DIRECTIONS[row])
	if strip:
		_show(strip, STRIP_DRAWINGS, 1)
		var speed := DRAWINGS_PER_SECOND if moving else PASTIME_DRAWINGS_PER_SECOND
		frame = int((_time if moving else _rest_time) * speed) % STRIP_DRAWINGS
	elif _bark and _bark_time > 0.0 and not moving:
		_show(_bark, 4, 2)
		frame = row
	elif _rest and _rest_time >= SIT_AFTER:
		_show(_rest, REST_DRAWINGS, 1)
		frame = _rest_drawing(delta)
		row = 2  # he turned to the camera to sit
	else:
		_show(_standing, _columns, _rows)
		_stand_or_step()
	if _overlay:
		if _overlay.texture != _bows[texture]:
			_overlay.texture = _bows[texture]
			_overlay.hframes = hframes
			_overlay.vframes = vframes
		_overlay.frame = frame
		_overlay.offset = offset


func _stand_or_step() -> void:
	if hframes * vframes == 8:
		frame = row
		offset.y += absf(sin(_time * HOPS_PER_SECOND * PI)) * HOP_HEIGHT / pixel_size
	else:
		frame_coords = Vector2i(int(_time * DRAWINGS_PER_SECOND) % hframes, row)


func _rest_drawing(delta: float) -> int:
	_pose_time -= delta
	while _pose_time <= 0.0:
		if not _poses:
			_poses = _next_habit()
		var next: Array = _poses.pop_front()
		_pose = next[0]
		_pose_time += next[1]
	return _pose


## A blink, a glance or a head tilt, then he sits still for a while.
func _next_habit() -> Array:
	var still := [SITTING, randf_range(1.0, 4.0)]
	match randi() % 4:
		0:
			return [[GLANCING, randf_range(0.8, 1.8)], still]
		1:
			var tilt := [[4, REST_DRAWING_TIME], [5, REST_DRAWING_TIME], [6, REST_DRAWING_TIME]]
			var back := tilt.duplicate()
			back.reverse()
			return tilt + [[7, randf_range(1.2, 2.8)]] + back + [still]
	return [[BLINKING, REST_DRAWING_TIME], still]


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
