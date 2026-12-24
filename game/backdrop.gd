class_name Backdrop
extends Node3D
## Sky, drifting clouds and mountains. It travels with the camera, and each layer slides by at
## its own speed: the nearer the faster.

const ART := "res://art/production/parallax/"
const DISTANCE := 80.0
## Half of the widest view to fill, in meters at that distance.
const REACH := 110.0
## Back to front: drawing, height of its top edge, width, how much of the camera's movement it
## shows (0 is infinitely far away, 1 stands still in the world), and drift in meters a second.
## The view shows heights from about 5, the horizon, to 15.
const LAYERS := [
	["01-sky", 54.0, 240.0, 0.0, 0.0],
	["02-cloud-01", 15.0, 20.0, 0.05, 0.45],
	["02-cloud-02", 14.2, 16.0, 0.03, 0.3],
	["02-cloud-03", 15.2, 19.0, 0.05, 0.5],
	["02-cloud-04", 13.6, 21.0, 0.04, 0.35],
	["02-cloud-05", 13.4, 25.0, 0.03, 0.25],
	["02-cloud-06", 14.4, 23.0, 0.04, 0.4],
	["03-far-ridge", 8.6, 115.0, 0.09, 0.0],
	["04-snow-peaks", 10.6, 120.0, 0.2, 0.0],
	["05-foothills", 7.2, 126.0, 0.36, 0.0],
	["06-pines", 6.5, 140.0, 0.58, 0.0],
	["07-orchard", 6.0, 151.0, 1.0, 0.0],
]
const CLOUDS := 6
## Each cloud comes around again after this many meters.
const CLOUD_LAP := 200.0

var _time := 0.0
var _laps: Array[float] = []


func _init() -> void:
	process_priority = 1  # after the camera has moved
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in LAYERS.size():
		var layer: Array = LAYERS[i]
		var band := Node3D.new()
		band.name = layer[0]
		add_child(band)
		# Strips repeat with every other copy flipped, so their edges meet.
		var cloud: bool = layer[0].contains("cloud")
		var step: float = CLOUD_LAP if cloud else layer[2]
		_laps.append(step if cloud else step * 2.0)
		for copy in range(-2, ceili((REACH + _laps[i]) / step) + 1):
			var piece := Sprite3D.new()
			piece.texture = load(ART + layer[0] + ".png")
			piece.pixel_size = layer[2] / piece.texture.get_width()
			piece.position = Vector3(copy * step, layer[1] - piece.texture.get_height() * piece.pixel_size / 2.0, 0)
			piece.flip_h = not cloud and copy % 2 != 0
			piece.render_priority = i - LAYERS.size()  # behind everything else, in this order
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			band.add_child(piece)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	_time += delta
	var eye := camera.global_position
	position = Vector3(eye.x, 0, eye.z - DISTANCE)
	for i in LAYERS.size():
		var start := i * CLOUD_LAP / CLOUDS  # spreads the clouds out
		get_child(i).position.x = -fposmod(eye.x * LAYERS[i][3] + _time * LAYERS[i][4] + start, _laps[i]) if LAYERS[i][3] else 0.0
