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


static func _box_shape(size: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	return shape
