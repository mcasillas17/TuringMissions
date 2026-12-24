class_name HerdingLevel
extends Node3D
## Builds a level from its data and is the only place that knows about the mission.

signal progress(total: int, goal: int)
signal completed

const ROCK_SCENE := preload("res://game/rock.tscn")
const WORLD := 1
const ROCK_AND_WANDER_BARRIER := 16 | 32
const CREEK_DEPTH := 0.25

const TIP_NEAR_SHEEP := 5.0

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
	add_child(Backdrop.new())
	Scenery.orchard_rows(self, data.bounds)
	_build_openings()
	_build_pen()
	for i in data.trees.size():
		Scenery.tree(self, _at(data.trees[i]), Scenery.ORCHARD_TREES[i % Scenery.ORCHARD_TREES.size()])
	for spot in data.rocks:
		var rock: Rock = ROCK_SCENE.instantiate()
		rock.position = _at(spot)
		rocks.append(rock)
		add_child(rock)
	turing.position = _at(data.turing_start)
	_add_sheep()
	turing.reset_physics_interpolation()
	camera.follow(turing)
	add_child(SeeThrough.new(turing))
	turing.barked.connect(func(_origin: Vector3) -> void: Tip.learned["bark"] = true)


func _process(_delta: float) -> void:
	if turing.held_rock:
		Tip.learned["grab"] = true
	if turing.velocity.length() > 0.1:
		Tip.learned["move"] = true
	_show_tip()


## Only what Turing can do right here, and only until the player has done it once.
func _show_tip() -> void:
	var rock := _nearest(rocks, Turing.GRAB_RANGE)
	var one := _nearest(sheep, TIP_NEAR_SHEEP)
	if not turing.can_control:
		hud.tip.hush()
	elif rock and not Tip.learned.has("grab"):
		hud.tip.say("grab", rock, 1.4)
	elif one and not Tip.learned.has("bark"):
		hud.tip.say("bark", turing, 1.5)
	elif not Tip.learned.has("move"):
		hud.tip.say("move", turing, 1.5)
	else:
		hud.tip.hush()


func _nearest(things: Array, reach: float) -> Node3D:
	var found: Node3D = null
	for thing: Node3D in things:
		var distance := thing.position.distance_to(turing.position)
		if distance <= reach:
			reach = distance
			found = thing
	return found


func restart() -> void:
	Fade.to_scene(scene_file_path)


func return_to_farm() -> void:
	if not Fade.busy:
		Farm.arriving_by_train = true
		Fade.to_scene(Farm.SCENE_PATH)


func _on_sheep_secured(total: int) -> void:
	progress.emit(total, sheep.size())
	if total == sheep.size():
		pen.close_gate()
		turing.can_control = false
		Progress.finish(data.resource_path)
		completed.emit()


func _add_sheep() -> void:
	for i in data.sheep_positions.size():
		var one := Sheep.from_level(data, i)
		one.position = _at(data.sheep_positions[i])
		one.join(sheep, turing)
		add_child(one)


func _build_ground() -> void:
	var land := data.bounds.grow(Scenery.MARGIN)
	if data.creek.has_area():
		var holes := []
		var x := land.position.x
		for crossing in data.crossings:
			holes.append([_creek_outline(x, crossing.position.x), CREEK_DEPTH + 0.5, "terrain/orchard-path"])
			holes.append([_ford_outline(crossing), 0.05, "terrain/orchard-path"])
			_edge_with_stones(crossing)
			x = crossing.end.x
		holes.append([_creek_outline(x, land.end.x), CREEK_DEPTH + 0.5, "terrain/orchard-path"])
		Scenery.dug_ground(self, land, "terrain/meadow-grass", 6.0, holes)
		add_child(Blocks.drawn(_at(data.creek.get_center()) + Vector3.DOWN * (CREEK_DEPTH + 0.1),
				Vector3(land.size.x, 0.2, data.creek.size.y + 1.0), "terrain/creek-water", 4.0))
	else:
		Scenery.ground(self, land, "terrain/meadow-grass")
	Scenery.hedge(self, data.bounds)


## Uneven banks. They stay within a hand's width of the real edge.
func _creek_outline(from_x: float, to_x: float) -> PackedVector2Array:
	var far := PackedVector2Array()
	var near := PackedVector2Array()
	var steps := ceili((to_x - from_x) / 0.5)
	for i in steps + 1:
		var x := lerpf(from_x, to_x, float(i) / steps)
		far.append(Vector2(x, data.creek.position.y + 0.1 * sin(x * 0.9) + 0.06 * sin(x * 2.3 + 1.0)))
		near.append(Vector2(x, data.creek.end.y + 0.1 * sin(x * 0.8 + 2.0) + 0.06 * sin(x * 2.1)))
	near.reverse()
	return far + near


## The dry way across runs out a little onto both banks.
func _ford_outline(crossing: Rect2) -> PackedVector2Array:
	var outline := PackedVector2Array([crossing.position, Vector2(crossing.position.x, crossing.end.y)])
	for i in 11:
		var share := i / 10.0
		outline.append(Vector2(lerpf(crossing.position.x, crossing.end.x, share), crossing.end.y + 0.2 + 0.7 * sin(share * PI)))
	for i in 11:
		var share := 1.0 - i / 10.0
		outline.append(Vector2(lerpf(crossing.position.x, crossing.end.x, share), crossing.position.y - 0.2 - 0.7 * sin(share * PI)))
	return outline


## Round stones hold the ford in place.
func _edge_with_stones(crossing: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for x: float in [crossing.position.x, crossing.end.x]:
		for i in 6:
			var spot := Vector3(x + rng.randf_range(-0.1, 0.1), -0.06, lerpf(crossing.position.y + 0.2, crossing.end.y - 0.1, i / 5.0))
			var stone := Scenery.prop("orchard/rock", spot, rng.randf_range(0.4, 0.65))
			stone.flip_h = rng.randf() < 0.5
			add_child(stone)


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


func _at(spot: Vector2) -> Vector3:
	return Vector3(spot.x, 0, spot.y)
