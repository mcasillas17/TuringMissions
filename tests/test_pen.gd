extends RefCounted

var totals: Array[int] = []


func _pen(t) -> Pen:
	var pen := Pen.new()
	pen.sheep_secured.connect(func(total: int) -> void: totals.append(total))
	t.add(pen)
	return pen


func _sheep(t, at: Vector3) -> Sheep:
	var sheep: Sheep = load("res://game/sheep.tscn").instantiate()
	sheep.position = at
	sheep.wander_wait = 1000.0
	t.add(sheep)
	return sheep


func test_secures_once(t) -> void:
	_pen(t)
	var sheep := _sheep(t, Vector3(2, 0, 0))
	await t.seconds(0.2)
	t.check(totals == [1], "totals %s" % [totals])
	await t.seconds(5.0)
	t.check(totals == [1], "totals later %s" % [totals])
	t.check(sheep.state == Sheep.State.PENNED, "penned")


func test_two_in_the_same_frame(t) -> void:
	_pen(t)
	var a := _sheep(t, Vector3(2, 0, -1))
	var b := _sheep(t, Vector3(2, 0, 1))
	await t.seconds(6.0)
	t.check(totals == [1, 2], "totals %s" % [totals])
	t.check(a.position.distance_to(b.position) > 1.0, "rest apart: %s %s" % [a.position, b.position])


func test_nudge_only_at_gate(t) -> void:
	_pen(t)
	var sheep := _sheep(t, Vector3(-1, 0, 1))
	await t.seconds(0.1)
	t.check(sheep.nudge.z < 0.0 and sheep.nudge.x == 0.0, "nudge at the gate %s" % sheep.nudge)
	sheep.position.x = -3.0
	await t.seconds(0.1)
	t.check(sheep.nudge == Vector3.ZERO, "nudge away from the gate %s" % sheep.nudge)


func test_closed_gate_blocks(t) -> void:
	var pen := _pen(t)
	var turing: Turing = load("res://game/turing.tscn").instantiate()
	turing.position = Vector3(-2, 0, 0)
	t.add(turing)
	Input.action_press("move_right")
	await t.seconds(0.8)
	t.check(turing.position.x > 1.0, "open gate lets him in: %f" % turing.position.x)
	turing.position = Vector3(-2, 0, 0)
	pen.close_gate()
	t.check(pen.closed, "closed")
	await t.seconds(1.0)
	t.check(turing.position.x < 0.0, "closed gate stops him: %f" % turing.position.x)


func test_fence_holds(t) -> void:
	_pen(t)
	var turing: Turing = load("res://game/turing.tscn").instantiate()
	turing.position = Vector3(4, 0, 6)
	t.add(turing)
	Input.action_press("move_up")
	await t.seconds(1.0)
	t.check(turing.position.z > 3.5, "stopped outside: %f" % turing.position.z)
