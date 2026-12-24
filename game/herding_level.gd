class_name HerdingLevel
extends Node3D
## Builds a level from its data and is the only place that knows about the mission.

signal progress(total: int, goal: int)
signal completed

const SHEEP_SCENE := preload("res://game/sheep.tscn")
const ROCK_SCENE := preload("res://game/rock.tscn")
const WORLD := 1
const ROCK_AND_WANDER_BARRIER := 16 | 32
const EDGE := 1.0
const HEDGE_HEIGHT := 0.6
const SCENERY_MARGIN := 90.0
const CREEK_DEPTH := 0.5
const TRAIT_SPREAD := 0.25
const GRASS := Color("a8b84a")
const HEDGE := Color("7d9440")
const DIRT := Color("d9a868")
const WATER := Color("4f9fc4")

@export var data: LevelData

var sheep: Array[Sheep] = []
var rocks: Array[Rock] = []
var bridges: Array[Bridge] = []
var pen: Pen

@onready var turing: Turing = $Turing
@onready var camera: FollowCamera = $FollowCamera
@onready var hud: Hud = $Hud


func _ready() -> void:
	_build_ground()
	_build_backdrop()
	_build_openings()
	_build_pen()
	for spot in data.trees:
		_add_tree(_at(spot))
	for spot in data.rocks:
		var rock: Rock = ROCK_SCENE.instantiate()
		rock.position = _at(spot)
		rocks.append(rock)
		add_child(rock)
	turing.position = _at(data.turing_start)
	_add_sheep()
	turing.reset_physics_interpolation()
	camera.follow(turing)


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_sheep_secured(total: int) -> void:
	progress.emit(total, sheep.size())
	if total == sheep.size():
		pen.close_gate()
		turing.can_control = false
		completed.emit()


func _add_sheep() -> void:
	for i in data.sheep_positions.size():
		var one: Sheep = SHEEP_SCENE.instantiate()
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		one.rng_seed = i
		one.wander_speed *= rng.randf_range(1.0 - TRAIT_SPREAD, 1.0 + TRAIT_SPREAD)
		one.wander_wait *= rng.randf_range(1.0 - TRAIT_SPREAD, 1.0 + TRAIT_SPREAD)
		one.flock_pull *= rng.randf_range(1.0 - TRAIT_SPREAD, 1.0 + TRAIT_SPREAD)
		one.ribbon_color = data.sheep_ribbons[i]
		one.position = _at(data.sheep_positions[i])
		one.turing = turing
		one.flock = sheep  # shared, so every sheep sees the whole flock
		sheep.append(one)
		add_child(one)
		turing.barked.connect(one.hear_bark)


## The land and water carry on past the hedge, so the camera never sees where the world stops.
func _build_ground() -> void:
	var land := data.bounds.grow(SCENERY_MARGIN)
	if data.creek.has_area():
		var top := data.creek.position.y
		var bottom := data.creek.end.y
		_ground(Rect2(land.position.x, land.position.y, land.size.x, top - land.position.y), GRASS)
		_ground(Rect2(land.position.x, bottom, land.size.x, land.end.y - bottom), GRASS)
		add_child(Blocks.mesh(_at(data.creek.get_center()) + Vector3.DOWN * (CREEK_DEPTH + 0.5),
				Vector3(land.size.x, 1, data.creek.size.y), WATER))
	else:
		_ground(land, GRASS)
	var middle := data.bounds.get_center()
	var size := data.bounds.size
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(middle.x + side * (size.x + EDGE) / 2.0, 0, middle.y), Vector2(EDGE, size.y + 2 * EDGE))
		_wall(Vector3(middle.x, 0, middle.y + side * (size.y + EDGE) / 2.0), Vector2(size.x + 2 * EDGE, EDGE))


## Placeholder hills and a snowy peak, as in the Orchard Hollow concept.
func _build_backdrop() -> void:
	var back := data.bounds.position.y - 60.0
	for hill: Array in [[-55.0, 26.0, 9.0], [-15.0, 32.0, 7.0], [30.0, 30.0, 10.0], [70.0, 28.0, 8.0]]:
		var mound := SphereMesh.new()
		mound.radius = hill[1]
		mound.height = hill[2] * 2.0
		add_child(Blocks.colored(mound, Vector3(hill[0], 0, back), Color("8fa05a")))
	for peak: Array in [[22.0, 38.0, 20.0], [-28.0, 34.0, 13.0], [62.0, 34.0, 12.0]]:
		add_child(_cone(Vector3(peak[0], 0, back - 25.0), peak[1], peak[2], Color("8078b0")))
	add_child(_cone(Vector3(22.0, 20.0 * 0.62, back - 24.8), 38.0 * 0.385, 20.0 * 0.385, Color("fbf6ec")))


func _cone(base: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	return Blocks.colored(cone, base + Vector3(0, height / 2.0, 0), color)


func _wall(center: Vector3, size: Vector2) -> void:
	add_child(Blocks.solid(center + Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD))
	add_child(Blocks.mesh(center + Vector3(0, HEDGE_HEIGHT / 2.0, 0), Vector3(size.x, HEDGE_HEIGHT, size.y), HEDGE))


## Crossings and bridges are openings in the creek; everything between them is blocked.
func _build_openings() -> void:
	var openings: Array[Rect2] = data.crossings + data.bridges
	openings.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var x := data.creek.position.x
	for opening in openings:
		_block_creek(x, opening.position.x)
		x = opening.end.x
		for z: float in [opening.position.y, opening.end.y]:
			add_child(Blocks.solid(Vector3(opening.get_center().x, 0.5, z),
					Vector3(opening.size.x, 1, 0.2), ROCK_AND_WANDER_BARRIER))
	_block_creek(x, data.creek.end.x)
	for crossing in data.crossings:
		_ground(crossing, DIRT)
	for i in data.bridges.size():
		var bridge := Bridge.new()
		bridge.size = data.bridges[i].size
		bridge.position = _at(data.bridges[i].get_center())
		bridge.plate_offset = _at(data.plates[i]) - bridge.position
		bridges.append(bridge)
		add_child(bridge)


func _block_creek(from_x: float, to_x: float) -> void:
	if to_x > from_x:
		add_child(Blocks.solid(Vector3((from_x + to_x) / 2.0, 0.5, data.creek.get_center().y),
				Vector3(to_x - from_x, 1, data.creek.size.y), WORLD))


func _build_pen() -> void:
	pen = Pen.new()
	pen.position = _at(data.pen)
	pen.sheep_secured.connect(_on_sheep_secured)
	add_child(pen)
	# Tufts of wool hint that sheep belong here.
	for tuft: Vector3 in [Vector3(-0.3, 0.1, -1.7), Vector3(-0.7, 0.08, 1.8), Vector3(-1.2, 0.08, 0.6), Vector3(0.1, 0.75, -1.6)]:
		var wool := SphereMesh.new()
		wool.radius = 0.12
		wool.height = 0.18
		pen.add_child(Blocks.colored(wool, tuft, Color("f3ead6")))


func _add_tree(at: Vector3) -> void:
	add_child(Blocks.solid(at + Vector3(0, 0.5, 0), Vector3(0.6, 1, 0.6), WORLD))
	add_child(Blocks.mesh(at + Vector3(0, 0.6, 0), Vector3(0.35, 1.2, 0.35), Color("6b4a34")))
	var leaves := SphereMesh.new()
	leaves.radius = 1.1
	leaves.height = 2.0
	add_child(Blocks.colored(leaves, at + Vector3(0, 2.0, 0), Color("e08a34")))


func _ground(area: Rect2, color: Color) -> void:
	add_child(Blocks.mesh(_at(area.get_center()) + Vector3(0, -0.5, 0), Vector3(area.size.x, 1, area.size.y), color))


func _at(spot: Vector2) -> Vector3:
	return Vector3(spot.x, 0, spot.y)
