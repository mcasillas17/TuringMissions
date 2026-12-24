extends RefCounted


func _title(t) -> Title:
	var title: Title = load("res://game/title.tscn").instantiate()
	t.add(title)
	t.current_scene = title
	return title


func test_game_opens_on_the_title(t) -> void:
	t.check(ProjectSettings.get_setting("application/run/main_scene") == "res://game/title.tscn", "main scene")


## Keyboard and controller players have no pointer, so Play must be ready to press.
func test_play_with_one_button_press(t) -> void:
	var title := _title(t)
	await t.seconds(0.1)
	t.check(title.play_button.has_focus(), "Play is selected")
	var press := InputEventAction.new()
	press.action = "ui_accept"
	press.pressed = true
	Input.parse_input_event(press)
	await t.physics_frame
	var release := press.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	await t.seconds(2.0)
	t.check(t.current_scene is Farm, "went to %s" % t.current_scene)


func test_everything_fits_on_any_screen_shape(t) -> void:
	var title := _title(t)
	for size: Vector2 in [Vector2(1152, 648), Vector2(1152, 864), Vector2(1512, 648)]:
		title.set_anchors_preset(Control.PRESET_TOP_LEFT)
		title.size = size
		await t.seconds(0.1)
		var screen := Rect2(Vector2.ZERO, size)
		for part: Control in [title.logo, title.turing, title.play_button, title.quit_button]:
			t.check(screen.encloses(part.get_global_rect()), "%s cut off at %s" % [part.name, size])
		t.check(not title.logo.get_global_rect().intersects(title.play_button.get_global_rect()), "logo covers the menu at %s" % size)
