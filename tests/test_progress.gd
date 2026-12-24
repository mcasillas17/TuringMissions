extends RefCounted

const LEVEL := "res://levels/orchard_1.tres"


func _farm(t) -> Farm:
	var farm: Farm = load("res://game/farm.tscn").instantiate()
	t.add(farm)
	return farm


func test_finished_levels_survive_closing_the_game(t) -> void:
	var file := "user://test_progress_%d.cfg" % OS.get_process_id()
	Progress.open(file)
	t.check(Progress.finished.is_empty(), "nothing finished in a new game")
	Progress.finish(LEVEL)
	Progress.finish(LEVEL)
	Progress.finished.clear()
	Progress.open(file)
	t.check(Progress.finished == [LEVEL], "remembered once: %s" % [Progress.finished])
	DirAccess.remove_absolute(file)


func test_damaged_save_starts_fresh(t) -> void:
	var file := "user://test_damaged_%d.cfg" % OS.get_process_id()
	for junk: String in ["[progress]\nfinished=7\n", "[progress]\nfinished=[3, \"res://levels/gone.tres\"]\n"]:
		FileAccess.open(file, FileAccess.WRITE).store_string(junk)
		Progress.open(file)
		t.check(Progress.finished.is_empty(), "ignored: %s" % [Progress.finished])
	DirAccess.remove_absolute(file)


func test_rescued_sheep_live_on_the_farm(t) -> void:
	var before := _farm(t)
	t.check(before.sheep.is_empty(), "empty pasture in a new game")
	before.queue_free()
	var level: HerdingLevel = load("res://game/herding_level.tscn").instantiate()
	t.add(level)
	for i in level.sheep.size():
		level.pen.sheep_secured.emit(i + 1)
	var farm := _farm(t)
	t.check(farm.sheep.size() == 3, "all three came home: %d" % farm.sheep.size())
	for i in farm.sheep.size():
		t.check(farm.sheep[i].ribbon_color == level.sheep[i].ribbon_color, "same ribbon")
		t.check(farm.sheep[i].wander_speed == level.sheep[i].wander_speed, "same temper")


func test_turing_visits_but_sheep_stay_in(t) -> void:
	Progress.finish(LEVEL)
	var farm := _farm(t)
	farm.turing.position = Vector3(Farm.GATE_X, 0, Farm.PASTURE.position.y - 1.5)
	Input.action_press("move_down")
	await t.seconds(0.8)
	Input.action_release("move_down")
	t.check(Farm.PASTURE.has_point(Vector2(farm.turing.position.x, farm.turing.position.z)), "walked in: %s" % farm.turing.position)
	# Chase each sheep at the opening, barking.
	for one in farm.sheep:
		one.position = Vector3(Farm.GATE_X, 0, Farm.PASTURE.position.y + 1.0)
		farm.turing.position = one.position + Vector3(0, 0, 1.5)
		for bark in 4:
			farm.turing.bark()
			await t.seconds(0.7)
	for one in farm.sheep:
		t.check(Farm.PASTURE.has_point(Vector2(one.position.x, one.position.z)), "sheep got out to %s" % one.position)
