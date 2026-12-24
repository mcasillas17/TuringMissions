class_name Blocks
## Small helpers for building level pieces out of boxes.


static func solid(center: Vector3, size: Vector3, layer_bits: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer_bits
	body.collision_mask = 0
	body.position = center
	body.add_child(_box_shape(size))
	return body


static func area(center: Vector3, size: Vector3, mask_bits: int) -> Area3D:
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = mask_bits
	zone.position = center
	zone.add_child(_box_shape(size))
	return zone


static func mesh(center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return colored(box, center, color)


static func colored(shape: PrimitiveMesh, center: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	shape.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.position = center
	return instance


## A box covered in a drawing that repeats every few meters.
static func drawn(center: Vector3, size: Vector3, drawing: String, meters: float) -> MeshInstance3D:
	var box := mesh(center, size, Color.WHITE)
	box.mesh.material = paint(drawing, meters)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return box


## A piece of wood in its own shade, so that neighbors stand apart.
static func board(center: Vector3, size: Vector3, tint := Color.WHITE) -> MeshInstance3D:
	var piece := drawn(center, size, "terrain/bridge-planks", 1.6)
	piece.mesh.material.albedo_color = tint
	return piece


## A round slab in one drawing and shade.
static func disc(center: Vector3, radius: float, height: float, drawing: String, tint: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 40
	shape.material = paint(drawing, 1.6)
	shape.material.albedo_color = tint
	var slab := MeshInstance3D.new()
	slab.mesh = shape
	slab.position = center
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return slab


## A rope, one meter long until stretch() lays it.
static func rope(thickness := 0.035) -> MeshInstance3D:
	var line := disc(Vector3.ZERO, thickness, 1.0, "terrain/orchard-path", Color("c9a171"))
	line.mesh.radial_segments = 6
	return line


## Lays a rope from one point to another, both relative to its parent.
static func stretch(line: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var side := way.cross(Vector3.FORWARD if absf(way.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
	line.transform = Transform3D(Basis(side, way, side.cross(way.normalized())), (from + to) / 2.0)


static func paint(drawing: String, meters: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://art/production/%s.png" % drawing)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE / meters
	return material


static func _box_shape(size: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	return shape
