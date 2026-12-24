class_name Farm
extends Node3D
## The Dream Farm: home between missions. Walk to the train to travel.

const SCENE_PATH := "res://game/farm.tscn"
const ORCHARD_PATH := "res://game/herding_level.tscn"
const SHEEP_SCENE := preload("res://game/sheep.tscn")
const BOUNDS := Rect2(-20, -8, 40, 17)
const COTTAGE := Vector3(-12, 0, -5)
const WAKE_SPOT := Vector3(-12, 0, -1)
const TREE := Vector3(-4, 0, 2.5)
const POND := Vector3(-13, 0, 5)
const WATER_LEVEL := -0.4
const PATH: Array[Vector2] = [Vector2(-10.7, -2.8), Vector2(-8.6, -1.9), Vector2(-3.0, -2.6), Vector2(2.5, -1.7), Vector2(7.0, -2.6), Vector2(8.3, -6.3)]
const PATH_WIDTH := 1.3
const PATH_DEPTH := 0.1
const BED := Rect2(-1.2, 5.2, 4.4, 2.8)
const BED_HEIGHT := 0.35
const PASTURE := Rect2(4, 1, 10, 6)
const TRAIN := Vector3(8, 0, -10.2)
const PLATFORM := Rect2(3, -8, 12, 1.8)
const BOARDING_REACH := 1.8
const HOP_TIME := 0.5
const WATCH_TRAIN_TIME := 1.1

## Set by a mission on its way out, so Turing arrives at the station and not in bed.
static var arriving_by_train := false

var sheep: Array[Sheep] = []
var water: MeshInstance3D

var _boarding := false

@onready var turing: Turing = $Turing
@onready var camera: FollowCamera = $FollowCamera
@onready var hud: Hud = $Hud
@onready var _train: Train = $Train


func _ready() -> void:
	var shore := _pond_outline()
	Scenery.dug_ground(self, BOUNDS.grow(Scenery.MARGIN), "terrain/farm-meadow", 5.0, [
		[Transform2D(0.0, Vector2(POND.x, POND.z)) * shore, 0.9, "terrain/orchard-path"],
		[_path_outline(), PATH_DEPTH, "terrain/orchard-path"],
	])
	Scenery.hedge(self, BOUNDS)
	add_child(Backdrop.new())
	Scenery.orchard_rows(self, Rect2(BOUNDS.position - Vector2(0, 12), BOUNDS.size))
	_build_cottage()
	_build_yard()
	_build_pasture()
	_build_station()
	_decorate()
	turing.position = boarding_spot() + Vector3(0, 0, 1.5) if arriving_by_train else WAKE_SPOT
	arriving_by_train = false
	turing.reset_physics_interpolation()
	camera.follow(turing)


func _process(_delta: float) -> void:
	if turing.velocity.length() > 0.1:
		Tip.learned["move"] = true
	if _can_board():
		hud.tip.say("interact", turing, 1.5)
	elif not Tip.learned.has("move"):
		hud.tip.say("move", turing, 1.5)
	else:
		hud.tip.hush()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo() and _can_board():
		_board()


## Where to stand to catch the train.
func boarding_spot() -> Vector3:
	return Vector3(TRAIN.x, 0, BOUNDS.position.y + 0.7)


func _can_board() -> bool:
	return not _boarding and not Fade.busy and turing.position.distance_to(boarding_spot()) < BOARDING_REACH


func _board() -> void:
	_boarding = true
	turing.can_control = false
	var hop := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	hop.tween_property(turing, "position", TRAIN + Vector3(0, 0.5, 1.1), HOP_TIME)
	await hop.finished
	turing.hide()
	_train.depart()
	await get_tree().create_timer(WATCH_TRAIN_TIME, false).timeout
	Fade.to_scene(ORCHARD_PATH)


func _build_cottage() -> void:
	add_child(Blocks.solid(COTTAGE + Vector3(0, 0.5, 0), Vector3(6, 1, 4), Scenery.WORLD))
	add_child(Scenery.prop("farm/cottage", COTTAGE + Vector3(0, 0, 1.9), 5.8, Vector2(7.5, 2.0)))
	var box := COTTAGE + Vector3(3.8, 0, 4.8)
	add_child(Blocks.solid(box + Vector3(0, 0.5, 0), Vector3(0.3, 1, 0.3), Scenery.WORLD))
	add_child(Scenery.prop("farm/mailbox", box, 1.5, Vector2(0.9, 0.5)))


func _build_yard() -> void:
	Scenery.tree(self, TREE, "farm/jacaranda", 4.6)
	var swing := TREE + Vector3(2.6, 0, 0)
	for x: float in [-0.8, 0.8]:
		add_child(Blocks.solid(swing + Vector3(x, 0.5, 0), Vector3(0.2, 1, 0.2), Scenery.WORLD))
	add_child(Scenery.prop("farm/swing", swing, 2.6, Vector2(2.2, 0.8)))
	_build_pond()


func _build_pond() -> void:
	var shore := _pond_outline()
	water = Scenery.water(self, POND + Vector3(0, WATER_LEVEL, 0), shore)
	add_child(Scenery.prop("farm/waterlilies", POND + Vector3(1.0, WATER_LEVEL + 0.12, 0.7), 1.5))
	for reeds: Vector3 in [Vector3(-3.2, 0, -1.2), Vector3(-2.3, 0, -2.0), Vector3(3.5, 0, -0.9), Vector3(2.7, 0, -1.7)]:
		add_child(Scenery.prop("farm/reeds", POND + reeds, 1.5))
	var edge := StaticBody3D.new()
	var shape := CollisionPolygon3D.new()
	shape.polygon = shore
	shape.depth = 2.0
	shape.rotation.x = PI / 2.0
	edge.add_child(shape)
	edge.position = POND
	add_child(edge)


## A soft, uneven shore around the origin.
func _pond_outline() -> PackedVector2Array:
	var shore := PackedVector2Array()
	for i in 48:
		var angle := i * TAU / 48
		var reach := 1.0 + 0.07 * sin(angle * 2.0 + 0.6) + 0.05 * sin(angle * 3.0 + 2.0) + 0.015 * sin(angle * 11.0)
		shore.append(Vector2(cos(angle) * 3.3, sin(angle) * 2.9) * reach)
	return shore


## A winding path with worn edges.
func _path_outline() -> PackedVector2Array:
	var middle := Curve2D.new()
	for i in PATH.size():
		var lean := (PATH[mini(i + 1, PATH.size() - 1)] - PATH[maxi(i - 1, 0)]) / 6.0
		middle.add_point(PATH[i], -lean, lean)
	var one_side := PackedVector2Array()
	var other_side := PackedVector2Array()
	var steps := int(middle.get_baked_length() / 0.35)
	for i in steps + 1:
		var spot := middle.sample_baked_with_rotation(i * middle.get_baked_length() / steps, true)
		var half := PATH_WIDTH / 2.0
		one_side.append(spot * Vector2(0, half + 0.09 * sin(i * 1.3) + 0.05 * sin(i * 2.9)))
		other_side.append(spot * Vector2(0, -half - 0.09 * sin(i * 1.7 + 1.0) - 0.05 * sin(i * 3.1)))
	other_side.reverse()
	return one_side + other_side


func _build_pasture() -> void:
	var middle := Vector3(PASTURE.get_center().x, 0, PASTURE.get_center().y)
	for side: float in [-1.0, 1.0]:
		Scenery.fence(self, middle + Vector3(0, 0, side * PASTURE.size.y / 2), Vector2(PASTURE.size.x, 0.2))
		Scenery.fence(self, middle + Vector3(side * PASTURE.size.x / 2, 0, 0), Vector2(0.2, PASTURE.size.y))
	for i in 2:
		var one: Sheep = SHEEP_SCENE.instantiate()
		one.position = middle + Vector3(i * 3 - 1.5, 0, 0)
		one.rng_seed = i
		one.turing = turing
		one.flock = sheep
		one.ribbon_color = [Color("e8573f"), Color("7fc26b")][i]
		sheep.append(one)
		add_child(one)
		turing.barked.connect(one.hear_bark)


func _build_station() -> void:
	add_child(Blocks.drawn(Vector3(PLATFORM.get_center().x, 0.0, PLATFORM.get_center().y),
			Vector3(PLATFORM.size.x, 0.06, PLATFORM.size.y), "terrain/bridge-planks", 2.0))
	add_child(Scenery.prop("farm/station", Vector3(18.5, 0, -13), 5.6, Vector2(7.0, 2.0)))
	add_child(Scenery.prop("farm/barn", Vector3(-3.5, 0, -15), 6.5, Vector2(8.0, 2.0)))
	for z: float in [-0.7, 0.7]:
		add_child(Blocks.mesh(Vector3(0, 0.05, TRAIN.z + z), Vector3(160, 0.1, 0.12), Color("6a6673")))
	for i in 81:
		add_child(Blocks.drawn(Vector3(i * 2 - 80, 0.02, TRAIN.z), Vector3(0.4, 0.06, 2.2), "terrain/bridge-planks", 2.0))


## Paths, garden and everything that makes it a home.
func _decorate() -> void:
	_build_garden()
	Scenery.tree(self, Vector3(-18.3, 0, -2.5), "orchard/apple-tree-gold")
	Scenery.tree(self, Vector3(17.6, 0, 6.0), "orchard/maple-red")
	Scenery.obstacle(self, "orchard/hay-shed", Vector3(17.4, 0, -3.6), 4.4, Vector2(3.6, 1.2), Vector2(4.5, 1.4))
	Scenery.obstacle(self, "orchard/hay-bales", Vector3(15.6, 0, 1.2), 1.4, Vector2(1.1, 0.6), Vector2(1.5, 0.6))
	Scenery.obstacle(self, "farm/noticeboard", Vector3(0.2, 0, -7.2), 2.5, Vector2(1.9, 0.4), Vector2(2.2, 0.7))
	Scenery.obstacle(self, "orchard/apple-sign", Vector3(5.4, 0, -3.9), 1.6, Vector2(0.3, 0.3), Vector2(0.9, 0.4))
	Scenery.obstacle(self, "orchard/apple-bushel", Vector3(-5.6, 0, 3.0), 0.9, Vector2(0.6, 0.4), Vector2(0.9, 0.4))
	for pot: Vector3 in [Vector3(3.4, 0, -7.5), Vector3(14.6, 0, -7.5), Vector3(-7.4, 0, -0.5)]:
		Scenery.obstacle(self, "farm/marigolds", pot, 1.0, Vector2(0.4, 0.3), Vector2(0.8, 0.4))
	add_child(Scenery.prop("farm/balloons", Vector3(1.8, 0, -7.1), 2.0))
	for bush: Vector3 in [Vector3(-16.2, 0, -3.0), Vector3(-7.6, 0, -4.2), Vector3(-6.2, 0, -4.5), Vector3(-8.4, 0, 7.6), Vector3(-17.8, 0, 6.8)]:
		Scenery.obstacle(self, "farm/roses", bush, 1.3, Vector2(0.9, 0.4), Vector2(1.4, 0.5))
		add_child(Butterfly.new(bush + Vector3(0, 0, 0.6)))
	_grow_grass()


## A raised bed with a wooden frame.
func _build_garden() -> void:
	var middle := Vector3(BED.get_center().x, 0, BED.get_center().y)
	add_child(Blocks.solid(middle + Vector3(0, 0.5, 0), Vector3(BED.size.x, 1, BED.size.y), Scenery.WORLD))
	var soil := Blocks.drawn(middle + Vector3(0, BED_HEIGHT / 2.0 - 0.06, 0), Vector3(BED.size.x - 0.1, BED_HEIGHT - 0.12, BED.size.y - 0.1), "terrain/orchard-path", 2.0)
	soil.mesh.material.albedo_color = Color("a8877a")
	add_child(soil)
	for side: float in [-1.0, 1.0]:
		for plank: Array in [[Vector3(0, 0, side * BED.size.y / 2.0), Vector3(BED.size.x + 0.12, BED_HEIGHT, 0.12)],
				[Vector3(side * BED.size.x / 2.0, 0, 0), Vector3(0.12, BED_HEIGHT, BED.size.y)]]:
			add_child(Blocks.drawn(middle + plank[0] + Vector3(0, BED_HEIGHT / 2.0, 0), plank[1], "terrain/bridge-planks", 1.2))
	for row in 2:
		for i in 4:
			var spot := Vector3(BED.position.x + 0.7 + i, BED_HEIGHT - 0.12, BED.position.y + 0.8 + row * 1.3)
			add_child(Scenery.prop("orchard/corn-stalks" if row == 0 else "orchard/pumpkins", spot, 1.5 if row == 0 else 0.9, Vector2(1.0, 0.5)))


## Tufts along the edges of the path and pond, and here and there in the meadow.
func _grow_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var path := _path_outline()
	var shore := Transform2D(0.0, Vector2(POND.x, POND.z)) * _pond_outline()
	var spots: Array[Vector2] = []
	for i in 14:
		spots.append(path[rng.randi() % path.size()])
	for i in 9:
		var edge := shore[rng.randi() % shore.size()]
		spots.append(edge + edge.direction_to(Vector2(POND.x, POND.z)) * -0.15)
	for i in 24:
		var at := Vector2(rng.randf_range(-19, 19), rng.randf_range(-5.5, 8.5))
		if not (BED.grow(0.4).has_point(at) or Geometry2D.is_point_in_polygon(at, shore) or Geometry2D.is_point_in_polygon(at, path)):
			spots.append(at)
	for at in spots:
		add_child(Scenery.prop("orchard/grass-tuft", Vector3(at.x, 0, at.y), rng.randf_range(0.4, 0.75)))
