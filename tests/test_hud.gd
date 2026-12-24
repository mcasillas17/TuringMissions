extends RefCounted


func _level(t) -> HerdingLevel:
	var level: HerdingLevel = load("res://game/herding_level.tscn").instantiate()
	t.add(level)
	return level


func test_counter(t) -> void:
	var level := _level(t)
	t.check(level.hud.counter.text == "0 / 3", "starts at %s" % level.hud.counter.text)
	level.progress.emit(2, 3)
	t.check(level.hud.counter.text == "2 / 3", "shows %s" % level.hud.counter.text)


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
	t.check(level.hud.title.text == "All three sheep are home!", level.hud.title.text)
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
	t.check(fresh.hud.counter.text == "0 / 3", "counter reset")
	fresh.queue_free()


func test_controller_unplugged(t) -> void:
	_level(t)
	Input.joy_connection_changed.emit(0, false)
	t.check(t.paused, "paused")
