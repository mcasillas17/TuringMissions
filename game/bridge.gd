class_name Bridge
extends Node3D
## A drawbridge along z, held down by a rock on its plate. It never rises under anyone.

const PLATE_RADIUS := 0.6
const OCCUPIED_MARGIN := 0.3
const SWING_TIME := 0.4
const RAISED_ANGLE := deg_to_rad(65.0)
const WORLD := 1
const ANIMALS := 2 | 4
const ROCK := 8

## Width (x) and length (z). Set before adding to the tree.
var size := Vector2(2.5, 3.0)
## Where the plate sits relative to the bridge.
var plate_offset := Vector3.ZERO
var lowered := false

var _plate: Area3D
var _occupied: Area3D
var _gap: StaticBody3D
var _hinge: Node3D


func _ready() -> void:
	_gap = Blocks.solid(Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD)
	add_child(_gap)
	_occupied = Blocks.area(Vector3(0, 0.5, 0),
			Vector3(size.x + 2 * OCCUPIED_MARGIN, 1, size.y + 2 * OCCUPIED_MARGIN), ANIMALS)
	add_child(_occupied)
	_plate = Blocks.area(plate_offset + Vector3(0, 0.5, 0), Vector3(PLATE_RADIUS, 1, PLATE_RADIUS), ROCK)
	add_child(_plate)
	# Drawn at an angle, so lay it flat and stretch it back into a circle.
	var disc := Scenery.prop("orchard/pressure-plate", plate_offset + Vector3(0, 0.03, 0), 2.4)
	disc.offset.y = 83.0  # centers the disc, which sits low in its image
	disc.rotation.x = -PI / 2.0
	disc.scale.y = 1.6
	add_child(disc)
	_hinge = Node3D.new()
	_hinge.position.z = -size.y / 2.0
	_hinge.rotation.x = -RAISED_ANGLE
	_hinge.add_child(Blocks.drawn(Vector3(0, -0.06, size.y / 2.0), Vector3(size.x, 0.12, size.y), "terrain/bridge-planks", 2.5))
	add_child(_hinge)


func _physics_process(_delta: float) -> void:
	if _plate.has_overlapping_bodies():
		_set_lowered(true)
	elif not _occupied.has_overlapping_bodies():
		_set_lowered(false)


func _set_lowered(down: bool) -> void:
	if down == lowered:
		return
	lowered = down
	_gap.get_child(0).set_deferred("disabled", down)
	create_tween().tween_property(_hinge, "rotation:x", 0.0 if down else -RAISED_ANGLE, SWING_TIME)
