class_name Pen
extends Node3D
## The origin is the middle of the gate opening, and the pen extends towards +x.

signal sheep_secured(total: int)

const SIZE := Vector2(8.0, 7.0)
const GATE_WIDTH := 3.0
const FENCE_HEIGHT := 0.8
const FENCE_THICKNESS := 0.2
const SECURE_DEPTH := 1.0
const NUDGE_REACH := 1.5
const NUDGE_STRENGTH := 0.35
const REST_SPOTS: Array[Vector3] = [Vector3(5, 0, -1.5), Vector3(5.5, 0, 0), Vector3(5, 0, 1.5)]
const GATE_SWING_TIME := 0.5
const WORLD := 1
const SHEEP := 4
const ROCK_AND_WANDER_BARRIER := 16 | 32
const WOOD := Color("a9703f")

var closed := false

var _secured := 0
var _nudge_zone: Area3D
var _leaves: Array[Node3D] = []


func _ready() -> void:
	_build_fences()
	add_child(Blocks.solid(Vector3(0, 0.5, 0), Vector3(0.2, 1, GATE_WIDTH), ROCK_AND_WANDER_BARRIER))

	var inside := Blocks.area(Vector3((SIZE.x + SECURE_DEPTH) / 2.0, 0.5, 0),
			Vector3(SIZE.x - SECURE_DEPTH, 1, SIZE.y - 1.0), SHEEP)
	inside.body_entered.connect(_on_sheep_inside)
	add_child(inside)

	_nudge_zone = Blocks.area(Vector3(-NUDGE_REACH / 2.0, 0.5, 0),
			Vector3(NUDGE_REACH, 1, GATE_WIDTH + 1.0), SHEEP)
	_nudge_zone.body_exited.connect(func(sheep: Sheep) -> void: sheep.nudge = Vector3.ZERO)
	add_child(_nudge_zone)


## Only sideways, towards the middle of the opening, so sheep do not catch on the posts.
func _physics_process(_delta: float) -> void:
	for sheep: Sheep in _nudge_zone.get_overlapping_bodies():
		var off_center := to_local(sheep.global_position).z
		sheep.nudge = Vector3(0, 0, -clampf(off_center, -1.0, 1.0) * NUDGE_STRENGTH)


func close_gate() -> void:
	if closed:
		return
	closed = true
	add_child(Blocks.solid(Vector3(0, 0.5, 0), Vector3(FENCE_THICKNESS, 1, GATE_WIDTH), WORLD))
	var swing := create_tween().set_parallel()
	for leaf in _leaves:
		swing.tween_property(leaf, "rotation:y", 0.0, GATE_SWING_TIME)


func _on_sheep_inside(sheep: Sheep) -> void:
	if sheep.state == Sheep.State.PENNED:
		return
	sheep.secure(to_global(REST_SPOTS[_secured % REST_SPOTS.size()]))
	_secured += 1
	sheep_secured.emit(_secured)


func _build_fences() -> void:
	var half := SIZE.y / 2.0
	var side := (SIZE.y - GATE_WIDTH) / 2.0
	_fence(Vector3(SIZE.x / 2.0, 0, -half), Vector2(SIZE.x, FENCE_THICKNESS))
	_fence(Vector3(SIZE.x / 2.0, 0, half), Vector2(SIZE.x, FENCE_THICKNESS))
	_fence(Vector3(SIZE.x, 0, 0), Vector2(FENCE_THICKNESS, SIZE.y))
	for s: float in [-1.0, 1.0]:
		_fence(Vector3(0, 0, s * (GATE_WIDTH + side) / 2.0), Vector2(FENCE_THICKNESS, side))
		# Gate leaves hang from each post and stand open, outwards.
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 0, s * GATE_WIDTH / 2.0)
		leaf.rotation.y = s * deg_to_rad(100.0)
		leaf.add_child(Blocks.mesh(Vector3(0, FENCE_HEIGHT / 2.0, -s * GATE_WIDTH / 4.0),
				Vector3(0.1, FENCE_HEIGHT * 0.8, GATE_WIDTH / 2.0), Color("c98a4b")))
		_leaves.append(leaf)
		add_child(leaf)


## Solid, but drawn as two rails and posts.
func _fence(center: Vector3, size: Vector2) -> void:
	add_child(Blocks.solid(center + Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD))
	for height: float in [0.35, 0.7]:
		add_child(Blocks.mesh(center + Vector3(0, height, 0), Vector3(size.x, 0.12, size.y), WOOD))
	var along := Vector3.RIGHT if size.x > size.y else Vector3.BACK
	var length := maxf(size.x, size.y)
	var posts := ceili(length / 2.0)
	for i in posts + 1:
		var at := center + along * (float(i) / posts - 0.5) * length
		add_child(Blocks.mesh(at + Vector3(0, FENCE_HEIGHT / 2.0, 0), Vector3(0.25, FENCE_HEIGHT, 0.25), WOOD.darkened(0.15)))
