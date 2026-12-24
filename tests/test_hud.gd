extends RefCounted


func _level(t) -> HerdingLevel:
	var level: HerdingLevel = load("res://game/herding_level.tscn").instantiate()
	t.add(level)
	return level


## Which faces in the counter are filled in.
func _home(level: HerdingLevel) -> Array:
	return level.hud.counter.get_children().map(func(face: TextureRect) -> bool: return face.texture == Hud.HOME)


func test_counter(t) -> void:
	var level := _level(t)
	t.check(_home(level) == [false, false, false], "starts at %s" % [_home(level)])
	level.progress.emit(2, 3)
	t.check(_home(level) == [true, true, false], "shows %s" % [_home(level)])


func test_pause_stops_the_world(t) -> void:
	var level := _level(t)
	level.hud.pause()
	t.check(t.paused, "paused")
	t.check(level.hud.main_button.has_focus() and level.hud.main_button.text == "Resume", "Resume has focus")
	Input.action_press("move_right")
	var before := level.turing.position
	await t.seconds(0.3)
	t.check(level.turing.position == before, "Turing waits")
	level.hud.main_button.pressed.emit()
	t.check(not t.paused and not level.hud.panel.visible, "resumed")


func test_pause_button_toggles(t) -> void:
	_level(t)
	for expected: bool in [true, false]:
		var press := InputEventJoypadButton.new()
		press.button_index = JOY_BUTTON_START
		press.pressed = true
		Input.parse_input_event(press)
		await t.seconds(0.1)
		t.check(t.paused == expected, "paused should be %s" % expected)
		press = press.duplicate()
		press.pressed = false
		Input.parse_input_event(press)
		await t.seconds(0.1)


func test_completed_screen(t) -> void:
	var level := _level(t)
	level.completed.emit()
	t.check(level.hud.panel.visible, "panel shows")
	t.check(level.hud.title.text == "All the sheep are home!", level.hud.title.text)
	t.check(level.hud.main_button.text == "Play again" and level.hud.main_button.has_focus(), "Play again has focus")
	level.hud.pause()
	t.check(not t.paused and level.hud.main_button.text == "Play again", "pause does nothing now")


func test_restart_while_dragging(t) -> void:
	var level := _level(t)
	t.current_scene = level
	level.turing.position = level.rocks[0].position + Vector3(1.1, 0, 0)
	await t.seconds(0.1)
	level.turing.toggle_grab()
	t.check(level.turing.held_rock != null, "holding the rock")
	level.progress.emit(1, 3)
	level.hud.pause()
	level.hud.restart_button.pressed.emit()
	await t.seconds(2.0)
	var fresh: HerdingLevel = t.current_scene
	t.check(fresh != null and fresh != level, "a new level is running")
	t.check(not t.paused, "not paused")
	t.check(fresh.turing.held_rock == null, "nothing held")
	t.check(_home(fresh) == [false, false, false], "counter reset")
	fresh.queue_free()


func test_controller_unplugged(t) -> void:
	_level(t)
	Input.joy_connection_changed.emit(0, false)
	t.check(t.paused, "paused")


func test_hints_follow_the_device_in_use(t) -> void:
	var level := _level(t)
	var hint: Hint = level.hud.controls.get_child(1)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	key.pressed = true
	Input.parse_input_event(key)
	await t.seconds(0.1)
	t.check(hint.letter.text == "B" and hint.letter.visible, "keyboard shows B")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	pad.pressed = true
	Input.parse_input_event(pad)
	await t.seconds(0.1)
	t.check(not hint.letter.visible and hint.glyph.texture.resource_path.ends_with("pad-right.png"), "controller shows its button")


func test_tips_teach_each_action_until_it_is_used(t) -> void:
	Tip.learned.clear()
	var level := _level(t)
	await t.seconds(0.1)
	t.check(level.hud.tip.action == "move", "first: %s" % level.hud.tip.action)
	level.turing.position = level.rocks[0].position + Vector3(1.2, 0, 0)
	await t.seconds(0.1)
	t.check(level.hud.tip.action == "grab", "beside the rock: %s" % level.hud.tip.action)
	level.turing.toggle_grab()
	await t.seconds(0.1)
	t.check(level.hud.tip.action != "grab", "learned to grab")
	level.turing.toggle_grab()
	level.turing.position = level.sheep[0].position + Vector3(0, 0, 4)
	await t.seconds(0.1)
	t.check(level.hud.tip.action == "bark", "near a sheep: %s" % level.hud.tip.action)
	level.turing.bark()
	await t.seconds(0.1)
	t.check(level.hud.tip.action != "bark", "learned to bark")


func test_nothing_to_read_while_playing(t) -> void:
	Tip.learned.clear()
	var level := _level(t)
	await t.seconds(0.1)
	for label: Label in level.hud.find_children("*", "Label", true, false):
		t.check(not label.is_visible_in_tree() or label.text.length() <= 4, "on screen: %s" % label.text)
	Input.action_press("move_right")
	await t.seconds(0.2)
	t.check(level.hud.tip.action == "", "moving is learned by moving: %s" % level.hud.tip.action)
	level.hud.pause()
	t.check(level.hud.controls.is_visible_in_tree(), "controls are there for whoever looks")


func test_menus_hide_the_tip(t) -> void:
	Tip.learned.clear()
	var level := _level(t)
	await t.seconds(0.1)
	t.check(level.hud.tip.visible, "a tip to begin with")
	level.hud.pause()
	t.check(not level.hud.tip.visible, "hidden behind the menu")
	level.hud.resume()
	t.check(level.hud.tip.visible, "back afterwards")
