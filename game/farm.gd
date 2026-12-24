class_name Farm
extends Node3D
## The Dream Farm: home between missions. Walk to the train to travel.

const SCENE_PATH := "res://game/farm.tscn"
const ORCHARD_PATH := "res://game/herding_level.tscn"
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
const PASTURE := Rect2(4.2, 0, 10.6, 8.2)
## Middle of the opening on the side of the path.
const GATE_X := 9.0
const GATE_WIDTH := 2.2
## Only sheep bump into this, so Turing can visit them.
const SHEEP_BARRIER := 64
## Where the carriage door meets the top of the near rail.
const TRAIN := Vector3(8, 0.42, -10.2)
const GAUGE := 1.4
const PLATFORM := Rect2(3, -8, 12, 1.8)
const PLATFORM_HEIGHT := 0.35
## The boards go on behind the walkable part, up to the rails.
const PLATFORM_BACK := 1.25
const RAMP := Rect2(6.3, -6.2, 4.0, 1.3)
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
	Scenery.hedge(self, BOUNDS, Rect2(PLATFORM.position - Vector2(0.3, 2.0), PLATFORM.size + Vector2(0.6, 0)))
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
	add_child(SeeThrough.new(turing))


func _process(_delta: float) -> void:
	if turing.velocity.length() > 0.1:
		Tip.learned["move"] = true
	if _can_board():
		hud.tip.say("interact", turing, 1.5)
	elif not _boarding and not Tip.learned.has("move"):
		hud.tip.say("move", turing, 1.5)
	else:
		hud.tip.hush()


func _physics_process(_delta: float) -> void:
	if not _boarding:
		turing.position.y = _floor_height(turing.position)


## Everything is flat but the platform and its ramp.
func _floor_height(at: Vector3) -> float:
	var spot := Vector2(at.x, at.z)
	if RAMP.has_point(spot):
		return PLATFORM_HEIGHT * (RAMP.end.y - at.z) / RAMP.size.y
	return PLATFORM_HEIGHT if PLATFORM.has_point(spot) else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo() and _can_board():
		_board()


## Where to stand to catch the train.
func boarding_spot() -> Vector3:
	return Vector3(TRAIN.x, PLATFORM_HEIGHT, BOUNDS.position.y + 0.7)


func _can_board() -> bool:
	return not _boarding and not Fade.busy and turing.position.distance_to(boarding_spot()) < BOARDING_REACH


func _board() -> void:
	_boarding = true
	turing.can_control = false
	var hop := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	hop.tween_property(turing, "position", TRAIN + Vector3(0, 0.3, 0.6), HOP_TIME)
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
	var steps := int(middle.get_baked_length() / 0.15)
	for i in steps + 1:
		var spot := middle.sample_baked_with_rotation(i * middle.get_baked_length() / steps, true)
		var half := PATH_WIDTH / 2.0
		one_side.append(spot * Vector2(0, half + 0.09 * sin(i * 0.31) + 0.04 * sin(i * 0.83)))
		other_side.append(spot * Vector2(0, -half - 0.09 * sin(i * 0.37 + 1.0) - 0.04 * sin(i * 0.71)))
	other_side.reverse()
	return one_side + other_side


## Everyone rescued so far lives here.
func _build_pasture() -> void:
	var middle := Vector3(PASTURE.get_center().x, 0, PASTURE.get_center().y)
	for side: float in [-1.0, 1.0]:
		Scenery.fence(self, middle + Vector3(side * PASTURE.size.x / 2, 0, 0), Vector2(0.2, PASTURE.size.y))
	Scenery.fence(self, middle + Vector3(0, 0, PASTURE.size.y / 2), Vector2(PASTURE.size.x, 0.2))
	for piece: Vector2 in [Vector2(PASTURE.position.x, GATE_X - GATE_WIDTH / 2), Vector2(GATE_X + GATE_WIDTH / 2, PASTURE.end.x)]:
		Scenery.fence(self, Vector3((piece.x + piece.y) / 2, 0, PASTURE.position.y), Vector2(piece.y - piece.x, 0.2))
	add_child(Blocks.solid(Vector3(GATE_X, 0.5, PASTURE.position.y), Vector3(GATE_WIDTH, 1, 0.2), SHEEP_BARRIER))
	add_child(Scenery.prop("orchard/gate", Vector3(GATE_X + GATE_WIDTH + 0.1, 0, PASTURE.position.y + 0.12), 1.5))
	for path in Progress.finished:
		var level: LevelData = load(path)
		for i in level.sheep_positions.size():
			var one := Sheep.from_level(level, i)
			var place := sheep.size()
			one.position = Vector3(PASTURE.position.x + 2.0 + place % 4 * 2.2, 0, PASTURE.position.y + 2.5 + place / 4 % 3 * 2.0)
			one.join(sheep, turing)
			add_child(one)


func _build_station() -> void:
	add_child(Scenery.prop("farm/station", Vector3(18.5, 0, -14), 5.6, Vector2(7.0, 2.0)))
	add_child(Scenery.prop("farm/barn", Vector3(-3.5, 0, -15.5), 6.5, Vector2(8.0, 2.0)))
	_build_platform()
	_build_track(TRAIN.z - GAUGE / 2.0)


func _build_platform() -> void:
	var middle := PLATFORM.get_center()
	add_child(Blocks.drawn(Vector3(middle.x, PLATFORM_HEIGHT / 2.0, middle.y - PLATFORM_BACK / 2.0),
			Vector3(PLATFORM.size.x, PLATFORM_HEIGHT, PLATFORM.size.y + PLATFORM_BACK), "terrain/bridge-planks", 2.0))
	# Shaded front under a lighter lip, with posts.
	var front := PLATFORM.end.y
	_board_piece(Vector3(middle.x, PLATFORM_HEIGHT / 2.0 - 0.05, front + 0.01), Vector3(PLATFORM.size.x, PLATFORM_HEIGHT - 0.1, 0.02), Color("8d6a5c"))
	for i in 13:
		_board_piece(Vector3(PLATFORM.position.x + 0.1 + i * (PLATFORM.size.x - 0.2) / 12, PLATFORM_HEIGHT / 2.0 - 0.05, front + 0.03),
				Vector3(0.18, PLATFORM_HEIGHT - 0.1, 0.08), Color("c79a80"))
	var wedge := PrismMesh.new()
	wedge.left_to_right = 1.0
	wedge.size = Vector3(RAMP.size.y, PLATFORM_HEIGHT, RAMP.size.x)
	wedge.material = Blocks.paint("terrain/bridge-planks", 2.0)
	var ramp := MeshInstance3D.new()
	ramp.mesh = wedge
	ramp.rotation.y = PI / 2.0
	ramp.position = Vector3(RAMP.get_center().x, PLATFORM_HEIGHT / 2.0, RAMP.get_center().y)
	ramp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ramp)
	# Edges, so the ramp is the only way up or down.
	for x: float in [PLATFORM.position.x, PLATFORM.end.x]:
		add_child(Blocks.solid(Vector3(x, 0.5, middle.y), Vector3(0.1, 1, PLATFORM.size.y), Scenery.WORLD))
	for x: float in [RAMP.position.x, RAMP.end.x]:
		add_child(Blocks.solid(Vector3(x, 0.5, RAMP.get_center().y), Vector3(0.1, 1, RAMP.size.y), Scenery.WORLD))
	for side: Vector2 in [Vector2(PLATFORM.position.x, RAMP.position.x), Vector2(RAMP.end.x, PLATFORM.end.x)]:
		add_child(Blocks.solid(Vector3((side.x + side.y) / 2.0, 0.5, front), Vector3(side.y - side.x, 1, 0.1), Scenery.WORLD))


func _board_piece(center: Vector3, size: Vector3, tint: Color) -> void:
	var piece := Blocks.drawn(center, size, "terrain/bridge-planks", 2.0)
	piece.mesh.material.albedo_color = tint
	add_child(piece)


## Steel rails on wooden sleepers on a bank of gravel. Their top is level with the wheels.
func _build_track(middle: float) -> void:
	var length := 160.0
	var bank := CSGPolygon3D.new()
	bank.polygon = PackedVector2Array([Vector2(-1.65, 0), Vector2(-1.2, 0.2), Vector2(1.2, 0.2), Vector2(1.65, 0)])
	bank.depth = length
	bank.rotation.y = -PI / 2.0
	bank.position = Vector3(-length / 2.0, 0, middle)
	bank.material = Blocks.paint("terrain/orchard-path", 1.5)
	bank.material.albedo_color = Color("b9b4bd")
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)
	var sleeper := BoxMesh.new()
	sleeper.size = Vector3(0.32, 0.12, 2.2)
	sleeper.material = Blocks.paint("terrain/bridge-planks", 1.5)
	sleeper.material.albedo_color = Color("b98a72")
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.mesh = sleeper
	row.instance_count = int(length / 0.8)
	for i in row.instance_count:
		row.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(i * 0.8 - length / 2.0, 0.23, middle)))
	var sleepers := MultiMeshInstance3D.new()
	sleepers.multimesh = row
	sleepers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sleepers)
	for side: float in [-1.0, 1.0]:
		var z := middle + side * GAUGE / 2.0
		for part: Array in [[0.31, 0.04, 0.2, "5d5866"], [0.35, 0.08, 0.06, "77727f"], [0.4, 0.04, 0.12, "c3c1cc"]]:
			var rail := Blocks.mesh(Vector3(0, part[0], z), Vector3(length, part[1], part[2]), Color(part[3]))
			rail.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			add_child(rail)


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
	for pot: Vector3 in [Vector3(3.5, PLATFORM_HEIGHT, -7.5), Vector3(14.5, PLATFORM_HEIGHT, -7.5), Vector3(-7.4, 0, -0.5)]:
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
		if RAMP.grow(0.5).has_point(at):
			continue
		add_child(Scenery.prop("orchard/grass-tuft", Vector3(at.x, 0, at.y), rng.randf_range(0.4, 0.75)))
