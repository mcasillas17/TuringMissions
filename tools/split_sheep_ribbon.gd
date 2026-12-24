extends SceneTree
## Splits GPT's blue-bowed sheep into a plain sheep and a white bow the game can tint.
## Godot --headless --path . --script tools/split_sheep_ribbon.gd

const SOURCE := "res://art/production/sheep/sheep-blue-standing.png"


func _initialize() -> void:
	var sheep := Image.load_from_file(SOURCE)
	sheep.convert(Image.FORMAT_RGBA8)
	var bow := Image.create(sheep.get_width(), sheep.get_height(), false, Image.FORMAT_RGBA8)
	for y in sheep.get_height():
		for x in sheep.get_width():
			var c := sheep.get_pixel(x, y)
			if c.a == 0.0 or c.b - c.r < 0.08:
				continue
			var light := clampf(c.v * 1.1, 0.0, 1.0)
			bow.set_pixel(x, y, Color(light, light, light, c.a))
			var gray := c.get_luminance()
			sheep.set_pixel(x, y, Color(gray, gray, gray, c.a))
	sheep.save_png("res://art/sheep/sheep-standing.png")
	bow.save_png("res://art/sheep/sheep-bow.png")
	quit()
