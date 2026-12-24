extends RefCounted

const Driver := preload("res://tests/driver.gd")
const GATE := [Vector2(5.5, 7.5), Vector2(10, 7.5)]
const CROSSING_OUT := [Vector2(6, 7.5), Vector2(-15.5, 3), Vector2(-15.5, -6)]
const CROSSING_BACK := [Vector2(-15.5, -7), Vector2(-15.5, 2.5), Vector2(-5, 6)]
const BRIDGE_OUT := [Vector2(6, 7.5), Vector2(4.25, 2), Vector2(4.25, -5)]
const BRIDGE_BACK := [Vector2(4.25, -5.5), Vector2(4.25, 2)]

var completions := 0
var progress := []


func _level(t, data: LevelData = null) -> HerdingLevel:
	var level: HerdingLevel = load("res://game/herding_level.tscn").instantiate()
	if data:
		level.data = data
	level.completed.connect(func() -> void: completions += 1)
	level.progress.connect(func(total: int, goal: int) -> void: progress.append([total, goal]))
	t.add(level)
	return level


func _flat(node: Node3D) -> Vector2:
	return Vector2(node.position.x, node.position.z)


func _check_won(t, level: HerdingLevel) -> void:
	await t.seconds(0.5)
	t.check(completions == 1, "%d completions" % completions)
	t.check(progress == [[1, 3], [2, 3], [3, 3]], "progress %s" % [progress])
	t.check(level.pen.closed, "gate closed")


func test_bridge_route(t) -> void:
	var level := _level(t)
	var driver := Driver.new(t, level)
	if not await driver.drag_rock_to(level.rocks[0], level.data.plates[0]):
		return
	t.check(level.bridges[0].lowered, "bridge is down")
	if not await driver.herd(level.sheep[0], GATE):
		return
	for i in [1, 2]:
		if level.sheep[i].state == Sheep.State.PENNED:
			continue  # followed its friend home
		if not await driver.go(BRIDGE_OUT) or not await driver.herd(level.sheep[i], BRIDGE_BACK + GATE):
			return
	await _check_won(t, level)


func test_long_route(t) -> void:
	var level := _level(t)
	var driver := Driver.new(t, level)
	if not await driver.herd(level.sheep[0], GATE):
		return
	for i in [2, 1]:
		if level.sheep[i].state == Sheep.State.PENNED:
			continue  # followed its friend home
		if not await driver.go(CROSSING_OUT) or not await driver.herd(level.sheep[i], CROSSING_BACK + GATE):
			return
	t.check(not level.bridges[0].lowered, "never used the bridge")
	await _check_won(t, level)


func test_does_not_solve_itself(t) -> void:
	var level := _level(t)
	await t.seconds(300.0)
	t.check(progress.is_empty(), "progress %s" % [progress])
	for i in 3:
		var side := signf(level.data.sheep_positions[i].y + 1.5)
		t.check(signf(level.sheep[i].position.z + 1.5) == side, "sheep %d changed bank" % i)


## Calm sheep settled right beside every opening must stay on their own side the whole time.
func test_calm_sheep_never_stroll_through_an_opening(t) -> void:
	var data: LevelData = load("res://levels/orchard_1.tres").duplicate()
	data.turing_start = Vector2(18, 12)
	data.rocks = [data.plates[0]] as Array[Vector2]  # bridge down
	data.sheep_positions = [Vector2(7, 7.5), Vector2(-15.5, 1), Vector2(-15.5, -4), Vector2(4.25, 1), Vector2(4.25, -4)] as Array[Vector2]
	data.sheep_ribbons = [Color.RED, Color.RED, Color.RED, Color.RED, Color.RED] as Array[Color]
	var level := _level(t, data)
	var strayed := {}
	for tick in 120 * 60:
		await t.physics_frame
		if level.sheep[0].position.x > data.pen.x:
			strayed["into the pen"] = true
		for i in range(1, 5):
			var far := data.sheep_positions[i].y < 0.0
			if (level.sheep[i].position.z < -1.5) != far:
				strayed["over the creek from %s" % data.sheep_positions[i]] = true
	t.check(level.bridges[0].lowered, "bridge is down")
	t.check(strayed.is_empty(), "strayed %s" % [strayed.keys()])


func test_creek_blocks(t) -> void:
	var level := _level(t)
	for x: float in [10.0, 4.0, -8.0]:
		level.turing.position = Vector3(x, 0, 2)
		Input.action_press("move_up")
		await t.seconds(3.0)
		t.check(level.turing.position.z > 0.0, "crossed at x = %.0f" % x)


func test_rock_cannot_block(t) -> void:
	var data: LevelData = load("res://levels/orchard_1.tres").duplicate()
	data.rocks = [Vector2(-6, 11), data.plates[0]] as Array[Vector2]
	var level := _level(t, data)
	var rock := level.rocks[0]
	await t.seconds(0.5)
	t.check(level.bridges[0].lowered, "bridge is down")
	# start of the rock, start of Turing, input, how far it may get
	for run: Array in [
		[Vector3(6, 0, 7.5), Vector3(-1.1, 0, 0), "move_right", func() -> bool: return rock.position.x < 8.0],
		[Vector3(4.25, 0, 2), Vector3(0, 0, 1.1), "move_up", func() -> bool: return rock.position.z > 0.0],
		[Vector3(-15.5, 0, 2), Vector3(0, 0, 1.1), "move_up", func() -> bool: return rock.position.z > 0.0],
	]:
		rock.position = run[0]
		level.turing.position = run[0] + run[1]
		await t.seconds(0.1)
		level.turing.toggle_grab()
		t.check(level.turing.held_rock == rock, "holds the rock")
		Input.action_press(run[2])
		await t.seconds(3.0)
		Input.action_release(run[2])
		t.check(run[3].call(), "%s got to %s" % [run[2], rock.position])
		if level.turing.held_rock:
			level.turing.toggle_grab()


func test_finish_with_input_held(t) -> void:
	var level := _level(t)
	level.turing.position = Vector3(10, 0, 9)
	Input.action_press("move_right")
	for sheep in level.sheep:
		sheep.position = Vector3(11, 0, 7)
	await t.seconds(0.3)
	t.check(completions == 1, "%d completions" % completions)
	var stopped_at := level.turing.position
	await t.seconds(0.5)
	t.check(level.turing.position == stopped_at, "kept moving")


func test_other_level_works(t) -> void:
	var data := LevelData.new()
	data.bounds = Rect2(-10, -8, 26, 16)
	data.pen = Vector2(4, 0)
	data.turing_start = Vector2(-7, 5)
	data.sheep_positions = [Vector2(-2, 1)] as Array[Vector2]
	data.sheep_ribbons = [Color.RED] as Array[Color]
	var level := _level(t, data)
	if await Driver.new(t, level).herd(level.sheep[0], [Vector2(2, 0), Vector2(6, 0)]):
		await t.seconds(0.2)
		t.check(progress == [[1, 1]] and completions == 1, "progress %s" % [progress])


## The concept art shows sky and mountains near the top of the frame, wherever Turing is.
func test_horizon_stays_in_view(t) -> void:
	var level := _level(t)
	for spot: Vector2 in [level.data.turing_start, Vector2(-19, -15), Vector2(19, 13)]:
		level.turing.position = Vector3(spot.x, 0, spot.y)
		await t.seconds(2.0)
		var view := level.camera.get_viewport().get_visible_rect().size
		var horizon := level.camera.unproject_position(level.camera.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -5000))
		var height := horizon.y / view.y
		t.check(height > 0.08 and height < 0.3, "horizon at %.2f of the screen" % height)


func test_camera_never_turns(t) -> void:
	var level := _level(t)
	await t.seconds(0.5)
	var rotation := level.camera.global_rotation
	t.check(is_equal_approx(rotation.x, deg_to_rad(-20.0)), "tilt %f" % rad_to_deg(rotation.x))
	var view := level.camera.get_viewport().get_visible_rect()
	for corner: Array in [["move_right", "move_down"], ["move_left", "move_up"]]:
		for action: String in corner:
			Input.action_press(action)
		for i in 40:
			await t.seconds(0.1)
			t.check(level.camera.global_rotation == rotation, "camera turned")
			var seen := level.camera.unproject_position(level.turing.global_position)
			t.check(view.has_point(seen), "Turing off screen at %s" % seen)
		for action: String in corner:
			Input.action_release(action)
