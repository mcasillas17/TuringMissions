class_name PawCursor
extends TextureRect
## Points at the selected button, so keyboard and controller players always see where they are.

const SIZE := 44.0


func _ready() -> void:
	texture = load("res://art/production/ui/cursor-paw.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(SIZE, SIZE)


func _process(_delta: float) -> void:
	var button := get_viewport().gui_get_focus_owner() as Button
	visible = button != null and button.is_visible_in_tree()
	if visible:
		global_position = button.global_position + Vector2(-SIZE - 4.0, (button.size.y - SIZE) / 2.0)
