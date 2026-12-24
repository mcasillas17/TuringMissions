extends RefCounted

const WORLD := 1
const ROCK_BARRIER := 16

var barks := 0


func _turing(t, at: Vector3) -> Turing:
	var turing: Turing = load("res://game/turing.tscn").instantiate()
	turing.position = at
	t.add(turing)
	return turing


func _rock(t, at: Vector3) -> Rock:
	var rock: Rock = load("res://game/rock.tscn").instantiate()
	rock.position = at
	t.add(rock)
	return rock


## A bridge along z at the origin, 2.5 wide and 3 long, with its plate at (6, 0, 0).
func _bridge(t) -> Bridge:
	var bridge := Bridge.new()
	bridge.size = Vector2(2.5, 3.0)
	bridge.plate_offset = Vector3(6, 0, 0)
	t.add(bridge)
	return bridge


func test_drag_is_slow(t) -> void:
	var rock := _rock(t, Vector3.ZERO)
	var turing := _turing(t, Vector3(-1.1, 0, 0))
	await t.seconds(0.1)
	turing.toggle_grab()
	t.check(turing.held_rock == rock, "holds the rock")
	Input.action_press("move_right")
	await t.seconds(1.0)
	t.check(rock.position.x > 1.7 and rock.position.x < 2.1, "rock moved %f" % rock.position.x)
	t.check(absf(turing.position.x + 1.1 - rock.position.x) < 0.1, "Turing keeps up")


func test_grab_needs_range(t) -> void:
	_rock(t, Vector3.ZERO)
	var turing := _turing(t, Vector3(-2, 0, 0))
	turing.toggle_grab()
	t.check(turing.held_rock == null, "out of reach")


func test_can_bark_while_dragging(t) -> void:
	_rock(t, Vector3.ZERO)
	var turing := _turing(t, Vector3(-1.1, 0, 0))
	turing.barked.connect(func(_origin: Vector3) -> void: barks += 1)
	turing.toggle_grab()
	turing.bark()
	t.check(barks == 1 and turing.held_rock != null, "barks and keeps hold")


func test_losing_control_lets_go(t) -> void:
	_rock(t, Vector3.ZERO)
	var turing := _turing(t, Vector3(-1.1, 0, 0))
	turing.toggle_grab()
	turing.can_control = false
	await t.seconds(0.1)
	t.check(turing.held_rock == null, "released")


func test_rock_stops_at_barrier(t) -> void:
	t.add(Blocks.solid(Vector3(3, 0, 0), Vector3(0.2, 2, 10), ROCK_BARRIER))
	var rock := _rock(t, Vector3.ZERO)
	var turing := _turing(t, Vector3(-1.1, 0, 0))
	turing.toggle_grab()
	Input.action_press("move_right")
	await t.seconds(3.0)
	t.check(rock.position.x > 1.5 and rock.position.x < 2.5, "rock at %f" % rock.position.x)


func test_rock_leaves_corner(t) -> void:
	t.add(Blocks.solid(Vector3(2.5, 0, 0), Vector3(1, 2, 12), WORLD))
	t.add(Blocks.solid(Vector3(0, 0, 2.5), Vector3(12, 2, 1), WORLD))
	var rock := _rock(t, Vector3.ZERO)
	var turing := _turing(t, Vector3(-0.8, 0, -0.8))
	turing.toggle_grab()
	Input.action_press("move_right")
	Input.action_press("move_down")
	await t.seconds(2.0)
	turing.toggle_grab()
	t.check(turing.held_rock == null, "let go")
	Input.action_release("move_right")
	Input.action_release("move_down")
	await t.seconds(0.2)
	var corner := rock.position
	t.check(corner.x > 1.0 and corner.z > 1.0, "rock reached the corner: %s" % corner)
	turing.toggle_grab()
	Input.action_press("move_left")
	Input.action_press("move_up")
	await t.seconds(1.0)
	t.check(rock.position.distance_to(corner) > 1.5, "came out %f" % rock.position.distance_to(corner))


func test_rock_lowers_bridge(t) -> void:
	var bridge := _bridge(t)
	var turing := _turing(t, Vector3(0, 0, 3))
	Input.action_press("move_up")
	await t.seconds(1.5)
	t.check(not bridge.lowered and turing.position.z > 1.0, "raised bridge blocks, z = %f" % turing.position.z)
	_rock(t, Vector3(6, 0, 0))
	await t.seconds(1.5)
	t.check(bridge.lowered and turing.position.z < -1.5, "lowered bridge opens, z = %f" % turing.position.z)


func test_turing_does_not_trigger(t) -> void:
	var bridge := _bridge(t)
	_turing(t, Vector3(6, 0, 0))
	await t.seconds(0.5)
	t.check(not bridge.lowered, "only the rock is heavy enough")


func test_bridge_waits_for_occupants(t) -> void:
	var bridge := _bridge(t)
	var rock := _rock(t, Vector3(6, 0, 0))
	await t.seconds(0.2)
	var sheep: Sheep = load("res://game/sheep.tscn").instantiate()
	sheep.wander_wait = 1000.0
	t.add(sheep)
	await t.seconds(0.2)
	rock.position.x = 12.0
	await t.seconds(1.0)
	t.check(bridge.lowered, "waits while the sheep is on it")
	t.check(sheep.position.length() < 0.1, "sheep was not pushed: %s" % sheep.position)
	sheep.position.z = 5.0
	await t.seconds(0.2)
	t.check(not bridge.lowered, "rises once clear")


func test_button_sinks_under_the_rock(t) -> void:
	var bridge := _bridge(t)
	await t.seconds(0.5)
	var raised := bridge.button.position.y
	t.check(raised > 0.1, "stands out of the ground: %.2f" % raised)
	var rock := _rock(t, Vector3(6, 0, 0))
	await t.seconds(1.0)
	t.check(bridge.button.position.y < raised - 0.08, "pressed down: %.2f" % bridge.button.position.y)
	rock.position.x = 12.0
	await t.seconds(1.0)
	t.check(is_equal_approx(bridge.button.position.y, raised), "back up: %.2f" % bridge.button.position.y)


func test_ropes_hold_the_end_of_the_deck(t) -> void:
	var bridge := _bridge(t)
	await t.seconds(0.2)
	for down: bool in [false, true]:
		if down:
			_rock(t, Vector3(6, 0, 0))
			await t.seconds(1.0)
		for rope in bridge.ropes:
			var end: Vector3 = rope.global_transform * Vector3(0, 0.5, 0)
			var deck_end := bridge.deck.global_transform * Vector3(0, 0, bridge.size.y)
			t.check(absf(end.y - deck_end.y) < 0.2 and absf(end.z - deck_end.z) < 0.2, "rope ends at %s, deck at %s" % [end, deck_end])
