class_name SeeThrough
extends Node
## Fades any scenery drawing that covers Turing, so the player never loses sight of him and can
## find what is hidden behind things.

const FADED := 0.45
const FADE_SPEED := 2.6  # share of full opacity per second
## Stays faded this long after he comes out, so gaps between leaves do not flicker.
const HOLD := 0.25
## Points on his body, from the middle of his feet. This many must be covered.
const ENOUGH := 4
const BODY_X := [-0.28, 0.0, 0.28]
const BODY_Y := [0.25, 0.65, 1.05]
const MASK_SHRINK := 8

static var _masks := {}

var _turing: Node3D
var _hold := {}


func _init(turing: Node3D) -> void:
	_turing = turing
	process_priority = 2  # after the camera has moved


static func opacity(drawing: Sprite3D) -> float:
	return drawing.get_meta("opacity", 1.0)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var eye := camera.global_position
	var feet := _turing.get_global_transform_interpolated().origin
	for drawing: Sprite3D in get_tree().get_nodes_in_group("cover"):
		if _turing.visible and _covers(drawing, eye, feet):
			_hold[drawing] = HOLD
		if not _hold.has(drawing):
			continue
		_hold[drawing] -= delta
		var next := move_toward(opacity(drawing), FADED if _hold[drawing] > 0.0 else 1.0, FADE_SPEED * delta)
		_set_opacity(drawing, next)
		if next == 1.0:
			_hold.erase(drawing)


func _set_opacity(drawing: Sprite3D, value: float) -> void:
	drawing.set_meta("opacity", value)
	if drawing.material_override:
		drawing.material_override.set_shader_parameter("opacity", value)
	else:
		drawing.modulate.a = value


## Follows the line of sight from the camera to each point of his body, and looks at the pixel
## it crosses in the drawing.
func _covers(drawing: Sprite3D, eye: Vector3, feet: Vector3) -> bool:
	var at := drawing.global_position
	if at.z <= feet.z or at.z >= eye.z:
		return false
	var size := drawing.texture.get_size()
	var share := (at.z - eye.z) / (feet.z - eye.z)
	if absf(lerpf(eye.x, feet.x, share) - at.x) > size.x * drawing.pixel_size:
		return false
	var covered := 0
	for x: float in BODY_X:
		for y: float in BODY_Y:
			var crossing := eye.lerp(feet + Vector3(x, y, 0), share) - at
			var pixel := Vector2(crossing.x, -crossing.y) / drawing.pixel_size + size / 2.0 + Vector2(0, drawing.offset.y)
			if drawing.flip_h:
				pixel.x = size.x - pixel.x
			if Rect2(Vector2.ZERO, size).has_point(pixel) and _mask(drawing.texture).get_bitv(Vector2i(pixel) / MASK_SHRINK):
				covered += 1
	return covered >= ENOUGH


## Small map of where a drawing is painted.
static func _mask(texture: Texture2D) -> BitMap:
	if not _masks.has(texture):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		image.resize(ceili(float(image.get_width()) / MASK_SHRINK), ceili(float(image.get_height()) / MASK_SHRINK), Image.INTERPOLATE_BILINEAR)
		var mask := BitMap.new()
		mask.create_from_image_alpha(image, 0.5)
		_masks[texture] = mask
	return _masks[texture]
