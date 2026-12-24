extends RefCounted


func test_all_eight_directions(t) -> void:
	for row in 8:
		var a: float = row * PI / 4.0
		t.check(DirectionalSprite.nearest_row(Vector3(cos(a), 0, sin(a)), (row + 4) % 8) == row, "row %d" % row)


func test_borderline_angle_keeps_current_row(t) -> void:
	var a := deg_to_rad(25.0)  # just past the 22.5 degree E/SE border
	var dir := Vector3(cos(a), 0, sin(a))
	t.check(DirectionalSprite.nearest_row(dir, 0) == 0, "stays E")
	t.check(DirectionalSprite.nearest_row(dir, 1) == 1, "stays SE")


func test_zero_direction_keeps_current_row(t) -> void:
	t.check(DirectionalSprite.nearest_row(Vector3.ZERO, 5) == 5, "unchanged")


func test_twelve_drawings_a_second_only_while_moving(t) -> void:
	var sprite := DirectionalSprite.new()
	sprite.hframes = 4
	sprite.vframes = 8
	t.add(sprite)
	sprite.face(Vector3.FORWARD)
	sprite._process(1.5 / 12.0)
	t.check(sprite.frame_coords == Vector2i(0, 6), "stands facing north")
	sprite.moving = true
	sprite._process(1.5 / 12.0)
	t.check(sprite.frame_coords == Vector2i(1, 6), "second drawing after 1.5 frames")


func test_turnaround_sheet_has_one_drawing_per_direction(t) -> void:
	var sprite := DirectionalSprite.new()
	sprite.hframes = 4
	sprite.vframes = 2
	sprite.offset = Vector2(0, 198)
	t.add(sprite)
	for row in 8:
		var a: float = row * PI / 4.0
		sprite.face(Vector3(cos(a), 0, sin(a)))
		sprite.moving = true
		sprite._process(0.07)  # never lands exactly between two hops
		t.check(sprite.frame == row, "row %d shows drawing %d" % [row, sprite.frame])
		t.check(sprite.offset.y > 198.0, "hops while moving")
	sprite.moving = false
	sprite._process(0.1)
	t.check(sprite.offset.y == 198.0, "paws back on the ground")


func _turing_sprite(t) -> DirectionalSprite:
	var turing: Turing = load("res://game/turing.tscn").instantiate()
	t.add(turing)
	turing.set_physics_process(false)
	var sprite: DirectionalSprite = turing.get_node("Sprite")
	sprite.set_process(false)
	return sprite


func test_runs_with_drawings_where_they_exist(t) -> void:
	var sprite := _turing_sprite(t)
	var standing := sprite.texture
	sprite.face(Vector3.RIGHT)
	sprite.moving = true
	var seen := {}
	for i in 12:
		sprite._process(1.0 / 12.0)
		seen[sprite.frame] = true
	t.check(sprite.texture != standing and sprite.hframes == 6, "uses the run drawings")
	t.check(seen.size() == 6, "all six drawings play: %s" % [seen.keys()])
	sprite.face(Vector3.LEFT)
	sprite._process(0.01)
	t.check(sprite.texture.resource_path.ends_with("run-left.png"), "never mirrored: %s" % sprite.texture.resource_path)
	sprite.moving = false
	sprite._process(0.01)
	t.check(sprite.texture == standing and sprite.frame == 4, "stands facing left again")


func test_sits_after_five_seconds(t) -> void:
	var sprite := _turing_sprite(t)
	var standing := sprite.texture
	sprite._process(4.9)
	t.check(sprite.texture == standing, "still standing before five seconds")
	sprite._process(0.2)
	sprite._process(0.2)
	t.check(sprite.texture != standing and sprite.frame == 2, "sitting, drawing %d" % sprite.frame)
	sprite.wake()
	sprite._process(0.01)
	t.check(sprite.texture == standing, "an action stands him up at once")


## Head tilts come and go at random, with blinks and glances in between.
func test_sitting_never_freezes(t) -> void:
	seed(3)
	var sprite := _turing_sprite(t)
	sprite._process(5.1)
	var tilts: Array[float] = []
	var seen := {}
	var last := -1
	var held := 0.0
	var longest := 0.0
	for step in 180 * 20:
		sprite._process(0.05)
		seen[sprite.frame] = true
		held = held + 0.05 if sprite.frame == last else 0.0
		longest = maxf(longest, held)
		if sprite.frame == 7 and last != 7:
			tilts.append(step * 0.05)
		if last == 7 and sprite.frame != 7:
			t.check(sprite.frame == 6, "eases out of the tilt through drawing %d" % sprite.frame)
		last = sprite.frame
	t.check(tilts.size() >= 4, "tilts in three minutes: %d" % tilts.size())
	t.check(longest < 6.0, "never stuck: %.1f s in one pose" % longest)
	t.check(seen.has(2) and seen.has(3) and seen.has(4), "sits, blinks and glances: %s" % [seen.keys()])
	var gaps := {}
	for i in range(1, tilts.size()):
		gaps[roundi(tilts[i] - tilts[i - 1])] = true
	t.check(gaps.size() >= 3, "at random times: %s" % [gaps.keys()])


func test_bark_opens_his_mouth_for_a_moment(t) -> void:
	var sprite := _turing_sprite(t)
	var standing := sprite.texture
	sprite.face(Vector3.LEFT)
	sprite._process(20.0)  # sitting
	sprite.face(Vector3.LEFT)
	sprite.bark()
	sprite._process(0.1)
	t.check(sprite.texture.resource_path.ends_with("-bark.png") and sprite.frame == 4, "barks to the left")
	sprite._process(0.5)
	t.check(sprite.texture == standing, "then stands, not sits")
