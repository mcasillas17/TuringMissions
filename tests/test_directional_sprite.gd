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
