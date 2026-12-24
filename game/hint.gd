class_name Hint
extends HBoxContainer
## Shows which key or controller button does something, for the device used last.

const ART := "res://art/production/ui/"
const KEYS := {"move": "WASD", "bark": "B", "grab": "F", "interact": "E"}
const PAD := {"move": "pad-stick", "bark": "pad-right", "grab": "pad-left", "interact": "pad-bottom"}
const STICK_MOVED := 0.5

static var using_pad := false

var action := "":
	set(value):
		action = value
		_refresh()
var glyph := TextureRect.new()
var letter := Label.new()

var _shown_pad := false


func _init(for_action := "", words := "", height := 40.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.custom_minimum_size = Vector2(height, height)
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(glyph)
	letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	letter.offset_bottom = -height * 0.14  # the key's face sits above its front edge
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter.add_theme_font_size_override("font_size", int(height * 0.55))
	glyph.add_child(letter)
	if words:
		var label := Label.new()
		label.text = words
		label.add_theme_color_override("font_outline_color", Color("faf0da"))
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)
	action = for_action


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > STICK_MOVED):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false


func _process(_delta: float) -> void:
	if _shown_pad != using_pad:
		_refresh()


func _refresh() -> void:
	if not action:
		return
	_shown_pad = using_pad
	letter.visible = not using_pad
	letter.text = KEYS[action]
	var wide := letter.text.length() > 1
	glyph.texture = load(ART + (PAD[action] if using_pad else "key-wide-blank" if wide else "key-blank") + ".png")
	glyph.custom_minimum_size.x = glyph.custom_minimum_size.y * (2.0 if wide and not using_pad else 1.0)
