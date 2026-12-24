class_name Scenery
## Hand-drawn scenery shared by the farm and the levels. The camera never turns, so upright
## drawings that face it are enough.

const MARGIN := 90.0
const EDGE := 1.0
const WORLD := 1
const ART := "res://art/production/"
## Row of the ground line in each size of drawing, by image height.
const GROUND_LINE := {416: 376, 448: 394, 544: 486, 640: 584, 672: 610}
const ORCHARD_TREES := ["orchard/apple-tree-amber", "orchard/apple-tree-gold", "orchard/maple-red"]
const FENCE_POST_GAP := 240.0  # between the two posts of the drawing, in pixels
const FENCE_STEP := 0.9
const BUSH_STEP := 1.0
const SKY_DISTANCE := 62.0
const SKY_HEIGHT := 25.0
const SKY_WIDTH := SKY_HEIGHT * 3.0


## A standing drawing. The height goes from the ground to the top of the image.
static func prop(drawing: String, at: Vector3, height: float, shadow := Vector2.ZERO) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load(ART + drawing + ".png")
	var tall := sprite.texture.get_height()
	var ground_line: int = GROUND_LINE[tall]
	sprite.pixel_size = height / ground_line
	sprite.offset.y = ground_line - tall / 2.0
	sprite.position = at
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shadow != Vector2.ZERO:
		sprite.add_child(DirectionalSprite.make_shadow(shadow))
	return sprite


static func ground(parent: Node3D, area: Rect2, drawing: String, meters := 6.0) -> void:
	var middle := area.get_center()
	parent.add_child(Blocks.drawn(Vector3(middle.x, -0.5, middle.y), Vector3(area.size.x, 1, area.size.y), drawing, meters))


## Solid row of bushes just outside the playable area.
static func hedge(parent: Node3D, bounds: Rect2) -> void:
	var middle := bounds.get_center()
	var size := bounds.size
	for side: float in [-1.0, 1.0]:
		_hedge_side(parent, Vector3(middle.x + side * (size.x + EDGE) / 2.0, 0, middle.y), Vector2(EDGE, size.y + 2 * EDGE))
		_hedge_side(parent, Vector3(middle.x, 0, middle.y + side * (size.y + EDGE) / 2.0), Vector2(size.x + 2 * EDGE, EDGE))


static func _hedge_side(parent: Node3D, center: Vector3, size: Vector2) -> void:
	parent.add_child(Blocks.solid(center + Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD))
	var along := Vector3.RIGHT if size.x > size.y else Vector3.BACK
	var length := maxf(size.x, size.y)
	var bushes := ceili(length / BUSH_STEP)
	for i in bushes:
		var bush := prop("orchard/hedge", center + along * ((i + 0.5) / bushes - 0.5) * length, 1.45)
		bush.flip_h = i % 2 == 1
		bush.position.z += 0.02 * (i % 2)  # neighbors overlap without flickering
		parent.add_child(bush)


## Mountains and sky, far behind everything. Every other copy is flipped so the edges meet.
static func backdrop(parent: Node3D, bounds: Rect2) -> void:
	for i in range(-2, 3):
		var sky := Sprite3D.new()
		sky.texture = load(ART + "terrain/mountain-horizon.png")
		sky.pixel_size = SKY_HEIGHT / sky.texture.get_height()
		sky.position = Vector3(bounds.get_center().x + i * SKY_WIDTH, SKY_HEIGHT / 2.0, bounds.position.y - SKY_DISTANCE)
		sky.flip_h = i % 2 != 0
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(sky)


## Rows of orchard trees outside the hedge, out of reach.
static func orchard_rows(parent: Node3D, bounds: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for row in 5:
		for i in 17:
			var at := Vector3(bounds.get_center().x + (i - 8) * 6.0 + rng.randf_range(-1.2, 1.2) + row % 2 * 3.0, 0,
					bounds.position.y - 5.0 - row * 6.5 + rng.randf_range(-1.0, 1.0))
			parent.add_child(prop(ORCHARD_TREES[rng.randi() % 3], at, rng.randf_range(3.6, 4.6), Vector2(3.4, 1.4)))


static func tree(parent: Node3D, at: Vector3, drawing: String, height := 4.0) -> void:
	parent.add_child(Blocks.solid(at + Vector3(0, 0.5, 0), Vector3(0.6, 1, 0.6), WORLD))
	parent.add_child(prop(drawing, at, height, Vector2(3.0, 1.2)))


## Solid. Runs across the screen show the drawing; runs away from the camera turn it sideways
## and add posts that face the camera, so it never looks paper thin.
static func fence(parent: Node3D, center: Vector3, size: Vector2) -> void:
	parent.add_child(Blocks.solid(center + Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD))
	var across := size.x > size.y
	var along := Vector3.RIGHT if across else Vector3.BACK
	var length := maxf(size.x, size.y)
	var pieces := maxi(1, roundi(length / FENCE_STEP))
	var pixel := length / pieces / FENCE_POST_GAP
	for i in pieces:
		var piece := prop("orchard/fence", center + along * ((i + 0.5) / pieces - 0.5) * length, pixel * GROUND_LINE[416])
		if not across:
			piece.rotation.y = PI / 2.0
		parent.add_child(piece)
	if across:
		return
	for i in pieces + 1:
		var post := prop("orchard/fence", center + along * (float(i) / pieces - 0.5) * length, pixel * GROUND_LINE[416])
		post.region_enabled = true
		post.region_rect = Rect2(50, 160, 72, 218)
		post.offset.y = 107.0
		parent.add_child(post)
