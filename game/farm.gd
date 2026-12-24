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
const PASTURE := Rect2(4, 1, 10, 6)
const TRAIN := Vector3(8, 0, -10.2)
const PLATFORM := Rect2(3, -8, 12, 1.8)
const BOARDING_REACH := 1.8
const HOP_TIME := 0.5
const WATCH_TRAIN_TIME := 1.1

## Set by a mission on its way out, so Turing arrives at the station and not in bed.
static var arriving_by_train := false

var sheep: Array[Sheep] = []

var _boarding := false

@onready var turing: Turing = $Turing
@onready var camera: FollowCamera = $FollowCamera
@onready var hud: Hud = $Hud
@onready var _train: Train = $Train


func _ready() -> void:
	Scenery.ground(self, BOUNDS.grow(Scenery.MARGIN), "terrain/farm-meadow", 5.0)
	Scenery.hedge(self, BOUNDS)
	Scenery.backdrop(self, BOUNDS)
	Scenery.orchard_rows(self, Rect2(BOUNDS.position - Vector2(0, 12), BOUNDS.size))
	_build_cottage()
	_build_yard()
	_build_pasture()
	_build_station()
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
	# Pond
	var water := CylinderMesh.new()
	water.top_radius = 2.4
	water.bottom_radius = 2.4
	water.height = 0.04
	var surface := Blocks.drawn(POND + Vector3(0, 0.02, 0), Vector3.ONE, "terrain/creek-water", 4.0)
	water.material = surface.mesh.material
	surface.mesh = water
	add_child(surface)
	add_child(Scenery.prop("farm/waterlilies", POND + Vector3(0.6, 0, 0.4), 1.6))
	for reeds: Vector3 in [Vector3(-2.0, 0, -1.2), Vector3(-1.2, 0, -2.0), Vector3(2.1, 0, -0.9)]:
		add_child(Scenery.prop("farm/reeds", POND + reeds, 1.5))
	var edge := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 2.4
	shape.shape.height = 2.0
	edge.add_child(shape)
	edge.position = POND
	add_child(edge)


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
