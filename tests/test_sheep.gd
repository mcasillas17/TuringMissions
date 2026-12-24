extends RefCounted

const WORLD := 1
const WANDER_BARRIER := 32

var turing: Node3D


func _spawn(t, at: Vector3, turing_at: Vector3) -> Sheep:
	if turing == null:
		turing = t.add(Node3D.new())
	turing.position = turing_at
	var sheep: Sheep = load("res://game/sheep.tscn").instantiate()
	sheep.position = at
	sheep.turing = turing
	t.add(sheep)
	return sheep


func _wall(t, center: Vector3, size: Vector3, layer: int) -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	wall.add_child(shape)
	wall.collision_layer = layer
	wall.position = center
	t.add(wall)


func test_alert_then_flee(t) -> void:
	var sheep := _spawn(t, Vector3.ZERO, Vector3(4.5, 0, 0))
	await t.seconds(0.2)
	t.check(sheep.state == Sheep.State.ALERT, "state %d at 4.5 m" % sheep.state)
	t.check(sheep.velocity.length() < 0.01, "stands still")
	turing.position.x = 3.0
	await t.seconds(0.4)
	t.check(sheep.state == Sheep.State.FLEE, "state %d at 3 m" % sheep.state)
	t.check(sheep.position.distance_to(turing.position) > 3.5, "gets away")


func test_reverses_from_other_side(t) -> void:
	var sheep := _spawn(t, Vector3.ZERO, Vector3(2, 0, 0))
	await t.seconds(0.4)
	t.check(sheep.position.x < -0.5, "pushed left: %f" % sheep.position.x)
	var from := sheep.position.x
	turing.position = Vector3(from - 2.0, 0, 0)
	await t.seconds(0.4)
	t.check(sheep.position.x > from + 0.5, "pushed right: %f" % sheep.position.x)


func test_settles_when_left_alone(t) -> void:
	var sheep := _spawn(t, Vector3.ZERO, Vector3(2, 0, 0))
	await t.seconds(0.2)
	t.check(sheep.state == Sheep.State.FLEE, "fleeing first")
	turing.position.x = 20.0
	await t.seconds(1.0)
	t.check(sheep.state in [Sheep.State.GRAZE, Sheep.State.WANDER], "state %d" % sheep.state)


func test_bark_scatters(t) -> void:
	var a := _spawn(t, Vector3(-0.5, 0, 0), Vector3.ZERO)
	var b := _spawn(t, Vector3(0.5, 0, 0), Vector3.ZERO)
	var flock: Array[Sheep] = [a, b]
	a.flock = flock
	b.flock = flock
	a.hear_bark(Vector3.ZERO)
	b.hear_bark(Vector3.ZERO)
	t.check(a.state == Sheep.State.STARTLED and b.state == Sheep.State.STARTLED, "both startled")
	await t.seconds(1.4)
	t.check(a.position.distance_to(b.position) > 4.0, "gap %f" % a.position.distance_to(b.position))


func test_bark_out_of_range(t) -> void:
	var sheep := _spawn(t, Vector3.ZERO, Vector3(7.5, 0, 0))
	sheep.hear_bark(Vector3(7.5, 0, 0))
	t.check(sheep.state != Sheep.State.STARTLED, "too far to hear")


func test_escapes_corner(t) -> void:
	_wall(t, Vector3(-0.5, 0.5, 5), Vector3(1, 2, 12), WORLD)
	_wall(t, Vector3(5, 0.5, -0.5), Vector3(12, 2, 1), WORLD)
	var sheep := _spawn(t, Vector3(0.5, 0, 0.5), Vector3(1.56, 0, 1.56))
	await t.seconds(6.0)
	t.check(sheep.position.length() > 3.0, "still in the corner at %s" % sheep.position)


func test_turing_on_top_of_sheep(t) -> void:
	var sheep := _spawn(t, Vector3.ZERO, Vector3.ZERO)
	await t.seconds(0.5)
	t.check(sheep.position.is_finite(), "position %s" % sheep.position)
	t.check(sheep.position.length() > 0.5, "moves off")


func test_penned_ignores_everything(t) -> void:
	var sheep := _spawn(t, Vector3.ZERO, Vector3(20, 0, 0))
	var spot := Vector3(2, 0, 1)
	sheep.secure(spot)
	turing.position = spot
	sheep.hear_bark(spot)
	await t.seconds(4.0)
	t.check(sheep.state == Sheep.State.PENNED, "state %d" % sheep.state)
	t.check(sheep.position.distance_to(spot) < 0.5, "rests at %s" % sheep.position)


func test_wander_stops_at_barrier(t) -> void:
	for side in [-1, 1]:
		_wall(t, Vector3(side * 2.1, 0.5, 0), Vector3(0.2, 2, 4.4), WANDER_BARRIER)
		_wall(t, Vector3(0, 0.5, side * 2.1), Vector3(4.4, 2, 0.2), WANDER_BARRIER)
	var sheep := _spawn(t, Vector3.ZERO, Vector3(50, 0, 0))
	var wandered := false
	for i in 600:
		await t.seconds(0.1)
		wandered = wandered or sheep.position.length() > 0.5
		if absf(sheep.position.x) > 2.0 or absf(sheep.position.z) > 2.0:
			t.check(false, "left the box at %s" % sheep.position)
			return
	t.check(wandered, "never wandered at all")


func test_flee_passes_barrier(t) -> void:
	_wall(t, Vector3(-2, 0.5, 0), Vector3(0.2, 2, 10), WANDER_BARRIER)
	var sheep := _spawn(t, Vector3.ZERO, Vector3(2, 0, 0))
	for i in 20:
		turing.position.x = sheep.position.x + 2.0
		await t.seconds(0.1)
	t.check(sheep.position.x < -3.0, "stopped at %f" % sheep.position.x)


func test_leaves_the_wall_when_driven_along_it(t) -> void:
	_wall(t, Vector3(0, 0.5, -0.5), Vector3(60, 2, 1), WORLD)
	var sheep := _spawn(t, Vector3(0, 0, 0.42), Vector3(2, 0, 0.6))
	for i in 20:
		turing.position = Vector3(sheep.position.x + 2.0, 0, 0.6)
		await t.seconds(0.1)
	t.check(sheep.position.x < -4.0, "keeps going: %s" % sheep.position)
	t.check(sheep.position.z > 0.9, "comes off the wall: %s" % sheep.position)


func test_escapes_corner_while_turing_keeps_barking(t) -> void:
	_wall(t, Vector3(1, 0.5, 0), Vector3(1, 1, 10), WORLD)
	_wall(t, Vector3(0, 0.5, 1), Vector3(10, 1, 1), WORLD)
	var sheep := _spawn(t, Vector3(0.1, 0, 0.1), Vector3(-1.2, 0, -1.2))
	var farthest := 0.0
	for bark in 8:
		sheep.hear_bark(turing.position)
		await t.seconds(0.65)
		farthest = maxf(farthest, sheep.position.length())
	t.check(farthest > 2.0, "pinned, got only %.2f m away" % farthest)


func test_grazes_walks_and_runs_with_its_own_drawings(t) -> void:
	var sheep := _spawn(t, Vector3.ZERO, Vector3(30, 0, 0))
	var sprite: DirectionalSprite = sheep.get_node("Sprite")
	await t.seconds(0.2)
	t.check("sheep-graze-" in sprite.texture.resource_path, "grazing: %s" % sprite.texture.resource_path)
	sheep._enter(Sheep.State.WANDER)
	await t.seconds(0.3)
	t.check("sheep-walk-" in sprite.texture.resource_path, "strolling: %s" % sprite.texture.resource_path)
	turing.position = sheep.position + Vector3(2, 0, 0)
	await t.seconds(0.3)
	t.check("sheep-run-" in sprite.texture.resource_path, "fleeing: %s" % sprite.texture.resource_path)
	var bow: Sprite3D = sprite._overlay
	t.check(bow.texture.resource_path == sprite.texture.resource_path.replace("-base", "-bow"), "bow matches: %s" % bow.texture.resource_path)
	t.check(bow.frame == sprite.frame and bow.hframes == sprite.hframes, "bow in step")
