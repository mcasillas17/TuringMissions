extends RefCounted

var barks := 0


func _spawn(t) -> Turing:
	var turing: Turing = load("res://game/turing.tscn").instantiate()
	t.add(turing)
	turing.barked.connect(func(_origin: Vector3) -> void: barks += 1)
	return turing


func test_moves_at_full_speed(t) -> void:
	var turing := _spawn(t)
	Input.action_press("move_right")
	await t.seconds(1.0)
	t.check(turing.position.x > 4.5 and turing.position.x < 5.1, "x = %f" % turing.position.x)
	t.check(absf(turing.position.z) < 0.01, "z = %f" % turing.position.z)


func test_diagonal_is_not_faster(t) -> void:
	var turing := _spawn(t)
	Input.action_press("move_right")
	Input.action_press("move_down")
	await t.seconds(1.0)
	t.check(turing.position.length() > 4.5 and turing.position.length() <= 5.1, "went %f" % turing.position.length())


func test_up_moves_away_from_camera(t) -> void:
	var turing := _spawn(t)
	Input.action_press("move_up")
	await t.seconds(0.5)
	t.check(turing.position.z < -2.0, "z = %f" % turing.position.z)


func test_bark_has_cooldown(t) -> void:
	var turing := _spawn(t)
	turing.bark()
	turing.bark()
	t.check(barks == 1, "%d barks at once" % barks)
	await t.seconds(0.7)
	turing.bark()
	t.check(barks == 2, "%d barks after the cooldown" % barks)


func test_bark_button(t) -> void:
	_spawn(t)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_B
	press.pressed = true
	Input.parse_input_event(press)
	await t.seconds(0.1)
	t.check(barks == 1, "%d barks" % barks)


func test_no_control_means_no_move(t) -> void:
	var turing := _spawn(t)
	turing.can_control = false
	Input.action_press("move_right")
	turing.bark()
	await t.seconds(0.5)
	t.check(turing.position == Vector3.ZERO, "moved to %s" % turing.position)
	t.check(barks == 0, "barked")
