extends RefCounted
## Plays a level through the real input actions, the way a person would.

const TIME_LIMIT := 240.0
const PUSH_DISTANCE := 2.5
const CIRCLE_DISTANCE := 5.5
const REACHED_SHEEP := 1.5
const REACHED_POINT := 0.4

var t
var level: HerdingLevel

var _last := Vector2.INF
var _blocked_ticks := 0
var _sidestep_ticks := 0


func _init(runner, on_level: HerdingLevel) -> void:
	t = runner
	level = on_level


func go(points: Array) -> bool:
	for point: Vector2 in points:
		for tick in int(TIME_LIMIT * 60):
			if not level.turing.can_control:  # the last sheep walked in by itself
				_steer(Vector2.ZERO)
				return true
			if _flat(level.turing).distance_to(point) < REACHED_POINT:
				break
			_steer(point - _flat(level.turing))
			await t.physics_frame
			if tick == int(TIME_LIMIT * 60) - 1:
				return _give_up("walking to %s from %s" % [point, _flat(level.turing)])
	_steer(Vector2.ZERO)
	return true


func drag_rock_to(rock: Rock, spot: Vector2) -> bool:
	if not await go([_flat(rock) + Vector2(1.0, 0)]):
		return false
	level.turing.toggle_grab()
	for tick in int(60 * 60):
		if _flat(rock).distance_to(spot) < 0.2:
			level.turing.toggle_grab()
			_steer(Vector2.ZERO)
			return true
		_steer(spot - _flat(rock))
		await t.physics_frame
	return _give_up("dragging the rock")


func herd(sheep: Sheep, waypoints: Array) -> bool:
	var ticks := 0
	for point: Vector2 in waypoints:
		while sheep.state != Sheep.State.PENNED and _flat(sheep).distance_to(point) > REACHED_SHEEP:
			ticks += 1
			if ticks > TIME_LIMIT * 60:
				return _give_up("herding to %s, sheep at %s, Turing at %s" % [point, _flat(sheep), _flat(level.turing)])
			_steer(_herding_spot(_flat(sheep), point) - _flat(level.turing))
			await t.physics_frame
	_steer(Vector2.ZERO)
	return true


## Behind the sheep, or a step around it when Turing is on the wrong side.
func _herding_spot(sheep: Vector2, point: Vector2) -> Vector2:
	var bank := _bank_of(sheep)
	var spot := sheep + (sheep - point).normalized() * PUSH_DISTANCE
	if not (_on_crossing(sheep) or _on_crossing(point)):
		spot = spot.clamp(bank.position, bank.end)
	var behind := (spot - sheep).normalized()
	var from_sheep := (_flat(level.turing) - sheep).normalized()
	var turn := from_sheep.angle_to(behind)
	if absf(turn) < deg_to_rad(50.0):
		return spot
	var step := sheep + from_sheep.rotated(clampf(turn, -0.5, 0.5)) * CIRCLE_DISTANCE
	return step.clamp(bank.position, bank.end)


func _on_crossing(point: Vector2) -> bool:
	return level.data.creek.grow(3.0).has_point(point)


func _bank_of(point: Vector2) -> Rect2:
	var bounds := level.data.bounds
	var creek := level.data.creek
	if creek.has_area() and point.y < creek.get_center().y:
		return Rect2(bounds.position, Vector2(bounds.size.x, creek.position.y - bounds.position.y)).grow(-0.5)
	var top := creek.end.y if creek.has_area() else bounds.position.y
	return Rect2(bounds.position.x, top, bounds.size.x, bounds.end.y - top).grow(-0.5)


func _steer(way: Vector2) -> void:
	way = way.normalized() if way.length() > 0.1 else Vector2.ZERO
	# Walk around whatever is in the way, such as a tree.
	var here := _flat(level.turing)
	_blocked_ticks = _blocked_ticks + 1 if way != Vector2.ZERO and here.distance_to(_last) < 0.01 else 0
	_last = here
	if _blocked_ticks > 15:
		_sidestep_ticks = 30
	if _sidestep_ticks > 0:
		_sidestep_ticks -= 1
		way = way.orthogonal()
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	Input.action_press("move_right" if way.x > 0 else "move_left", absf(way.x))
	Input.action_press("move_down" if way.y > 0 else "move_up", absf(way.y))


func _give_up(what: String) -> bool:
	_steer(Vector2.ZERO)
	t.check(false, "gave up " + what)
	return false


func _flat(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)
