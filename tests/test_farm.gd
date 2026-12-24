extends RefCounted


func _open(t, path: String) -> Node:
	var scene: Node = load(path).instantiate()
	t.add(scene)
	t.current_scene = scene
	return scene


func _farm(t) -> Farm:
	return _open(t, "res://game/farm.tscn")


## Walks with the real controls, like the player would.
func _walk_to(t, turing: Turing, spot: Vector3) -> bool:
	for tick in 60 * 20:
		var way := spot - turing.position
		if Vector2(way.x, way.z).length() < 0.3:
			_steer(Vector3.ZERO)
			return true
		_steer(way.normalized())
		await t.physics_frame
	_steer(Vector3.ZERO)
	return false


func _steer(way: Vector3) -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	if way != Vector3.ZERO:
		Input.action_press("move_right" if way.x > 0 else "move_left", absf(way.x))
		Input.action_press("move_down" if way.z > 0 else "move_up", absf(way.z))


func _press_interact() -> void:
	var press := InputEventKey.new()
	press.physical_keycode = KEY_E
	press.pressed = true
	Input.parse_input_event(press)


func test_walk_to_train_and_ride_to_orchard(t) -> void:
	Tip.learned.clear()
	var farm := _farm(t)
	await t.seconds(0.1)
	t.check(farm.hud.tip.action == "move", "only how to move, at the cottage")
	t.check(await _walk_to(t, farm.turing, farm.boarding_spot()), "reached the train from the cottage")
	await t.seconds(0.1)
	t.check(farm.hud.tip.action == "interact", "prompt beside the train")
	_press_interact()
	await t.seconds(0.2)
	t.check(not farm.turing.can_control and not farm.hud.tip.visible, "boarding takes over")
	await t.seconds(5.0)
	t.check(t.current_scene is HerdingLevel, "arrived at %s" % t.current_scene)
	t.check(not Fade.busy and Fade.darkness() == 0.0, "faded back in")


func test_interact_away_from_train_does_nothing(t) -> void:
	var farm := _farm(t)
	await t.seconds(0.1)
	_press_interact()
	await t.seconds(1.0)
	t.check(t.current_scene == farm and farm.turing.can_control, "still on the farm")


func test_return_from_mission_arrives_at_the_station(t) -> void:
	var level: HerdingLevel = _open(t, "res://game/herding_level.tscn")
	level.hud.pause()
	t.check(level.hud.farm_button.visible, "offers the farm")
	level.hud.farm_button.pressed.emit()
	await t.seconds(2.0)
	var farm := t.current_scene as Farm
	t.check(farm != null and not t.paused, "back on the farm, running")
	if farm:
		t.check(farm.turing.position.distance_to(farm.boarding_spot()) < 3.0, "beside the train: %s" % farm.turing.position)


func test_farm_pause_has_no_mission_buttons(t) -> void:
	var farm := _farm(t)
	farm.hud.pause()
	t.check(farm.hud.panel.visible and farm.hud.main_button.has_focus(), "pause works here too")
	t.check(not farm.hud.restart_button.visible and not farm.hud.farm_button.visible, "nothing to restart or leave")
	t.check(farm.hud.counter.get_child_count() == 0, "no sheep counter")


func test_fade_goes_dark_then_clears_and_ignores_a_second_request(t) -> void:
	var farm := _farm(t)
	Fade.to_scene("res://game/herding_level.tscn")
	Fade.to_scene("res://game/farm.tscn")
	t.check(Fade.busy, "busy")
	await t.seconds(Fade.OUT_TIME * 0.9)
	t.check(Fade.darkness() > 0.7 and t.current_scene == farm, "dark before the scene changes: %f" % Fade.darkness())
	await t.seconds(2.0)
	t.check(t.current_scene is HerdingLevel, "only the first request counts")
	t.check(Fade.darkness() == 0.0 and not Fade.busy, "clear again")


func test_cannot_pause_while_fading(t) -> void:
	var farm := _farm(t)
	Fade.to_scene("res://game/herding_level.tscn")
	farm.hud.pause()
	t.check(not t.paused, "a paused fade would strand the player in the dark")
	await t.seconds(2.0)


func test_farm_sheep_and_buildings(t) -> void:
	var farm := _farm(t)
	Input.action_press("move_up")
	await t.seconds(3.0)
	t.check(farm.turing.position.z > farm.COTTAGE.z, "cottage is solid: %s" % farm.turing.position)
	Input.action_release("move_up")
	await t.seconds(60.0)
	for sheep in farm.sheep:
		t.check(farm.BOUNDS.has_point(Vector2(sheep.position.x, sheep.position.z)), "sheep wandered off to %s" % sheep.position)
