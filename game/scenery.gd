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
## Drawings lower than this never hide Turing. Taller ones turn see-through (see SeeThrough).
const LOW := 1.2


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
	if height > LOW:
		sprite.add_to_group("cover")
	if shadow != Vector2.ZERO:
		sprite.add_child(DirectionalSprite.make_shadow(shadow))
	return sprite


static func ground(parent: Node3D, area: Rect2, drawing: String, meters := 6.0) -> void:
	var middle := area.get_center()
	parent.add_child(Blocks.drawn(Vector3(middle.x, -0.5, middle.y), Vector3(area.size.x, 1, area.size.y), drawing, meters))


## Ground with real holes in it. Each hole is [outline as x and z, depth, drawing for its sides
## and floor].
static func dug_ground(parent: Node3D, area: Rect2, drawing: String, meters: float, holes: Array) -> void:
	var land := CSGCombiner3D.new()
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var slab := CSGBox3D.new()
	slab.size = Vector3(area.size.x, 1, area.size.y)
	slab.position = Vector3(area.get_center().x, -0.5, area.get_center().y)
	slab.material = Blocks.paint(drawing, meters)
	land.add_child(slab)
	for hole: Array in holes:
		var pit := CSGPolygon3D.new()
		pit.operation = CSGShape3D.OPERATION_SUBTRACTION
		pit.polygon = hole[0]
		pit.depth = hole[1] + 0.2
		pit.rotation.x = PI / 2.0  # lies flat and extrudes upwards
		pit.position.y = -hole[1]
		pit.material = Blocks.paint(hole[2], 2.0)
		land.add_child(pit)
	parent.add_child(land)


## Water that fills an outline around a center: shaded under the banks, light in the shallows and
## deeper blue in the middle. It drifts slowly.
static func water(parent: Node3D, center: Vector3, outline: PackedVector2Array) -> MeshInstance3D:
	var rings := [[1.02, Color("6f8fa6")], [0.93, Color("c9e6e4")], [0.8, Color.WHITE], [0.35, Color("9dbfe0")], [0.0, Color("8fb2d9")]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for ring in rings.size() - 1:
		for i in outline.size():
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			for corner: Array in [[a, ring], [b, ring], [b, ring + 1], [a, ring], [b, ring + 1], [a, ring + 1]]:
				tool.set_color(rings[corner[1]][1])
				tool.add_vertex(Vector3(corner[0].x, 0, corner[0].y) * rings[corner[1]][0])
	var material := Blocks.paint("terrain/creek-water", 4.0)
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := MeshInstance3D.new()
	surface.mesh = tool.commit()
	surface.material_override = material
	surface.position = center
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(surface)
	surface.create_tween().set_loops().tween_property(material, "uv1_offset:x", 1.0, 40.0).from(0.0)
	return surface


## Solid row of bushes just outside the playable area. Nothing grows in the gap, but it stays solid.
static func hedge(parent: Node3D, bounds: Rect2, gap := Rect2()) -> void:
	var middle := bounds.get_center()
	var size := bounds.size
	for side: float in [-1.0, 1.0]:
		_hedge_side(parent, Vector3(middle.x + side * (size.x + EDGE) / 2.0, 0, middle.y), Vector2(EDGE, size.y + 2 * EDGE), gap)
		_hedge_side(parent, Vector3(middle.x, 0, middle.y + side * (size.y + EDGE) / 2.0), Vector2(size.x + 2 * EDGE, EDGE), gap)


static func _hedge_side(parent: Node3D, center: Vector3, size: Vector2, gap: Rect2) -> void:
	parent.add_child(Blocks.solid(center + Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD))
	var along := Vector3.RIGHT if size.x > size.y else Vector3.BACK
	var length := maxf(size.x, size.y)
	var bushes := ceili(length / BUSH_STEP)
	for i in bushes:
		var at := center + along * ((i + 0.5) / bushes - 0.5) * length
		if gap.has_point(Vector2(at.x, at.z)):
			continue
		var bush := prop("orchard/hedge", at, 1.45)
		bush.flip_h = i % 2 == 1
		bush.position.z += 0.02 * (i % 2)  # neighbors overlap without flickering
		parent.add_child(bush)


## Rows of orchard trees outside the hedge, out of reach.
static func orchard_rows(parent: Node3D, bounds: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for row in 5:
		for i in 17:
			var at := Vector3(bounds.get_center().x + (i - 8) * 6.0 + rng.randf_range(-1.2, 1.2) + row % 2 * 3.0, 0,
					bounds.position.y - 5.0 - row * 6.5 + rng.randf_range(-1.0, 1.0))
			var one := prop(ORCHARD_TREES[rng.randi() % 3], at, rng.randf_range(3.6, 4.6), Vector2(3.4, 1.4))
			parent.add_child(one)
			if row == 0:  # farther back it is too small to see
				_breeze(one)


static func tree(parent: Node3D, at: Vector3, drawing: String, height := 4.0) -> void:
	_breeze(obstacle(parent, drawing, at, height, Vector2(0.6, 0.6), Vector2(3.0, 1.2)))


static func _breeze(tree_drawing: Sprite3D) -> void:
	if tree_drawing.texture.resource_path.contains("jacaranda"):
		tree_drawing.add_child(Breeze.new(tree_drawing, ART + "ambient/jacaranda-petal-turns.png", 0.22))
	else:
		tree_drawing.add_child(Breeze.new(tree_drawing, ART + "orchard/leaf-turns-red-gold-green.png", 0.2))


## A drawing to walk around. The footprint is its solid width and depth.
static func obstacle(parent: Node3D, drawing: String, at: Vector3, height: float, footprint: Vector2, shadow := Vector2.ZERO) -> Sprite3D:
	parent.add_child(Blocks.solid(at + Vector3(0, 0.5, 0), Vector3(footprint.x, 1, footprint.y), WORLD))
	var sprite := prop(drawing, at, height, shadow)
	parent.add_child(sprite)
	return sprite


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
		piece.remove_from_group("cover")
		if not across:
			piece.rotation.y = PI / 2.0
		parent.add_child(piece)
	if across:
		return
	for i in pieces + 1:
		var post := prop("orchard/fence", center + along * (float(i) / pieces - 0.5) * length, pixel * GROUND_LINE[416])
		post.remove_from_group("cover")
		post.region_enabled = true
		post.region_rect = Rect2(50, 160, 72, 218)
		post.offset.y = 107.0
		parent.add_child(post)
