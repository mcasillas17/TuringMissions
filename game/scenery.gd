class_name Scenery
## Placeholder scenery shared by the farm and the levels. GPT's art replaces most of this.

const MARGIN := 90.0
const EDGE := 1.0
const HEDGE_HEIGHT := 0.6
const FENCE_HEIGHT := 0.8
const WORLD := 1
const GRASS := Color("a8b84a")
const HEDGE := Color("7d9440")
const DIRT := Color("d9a868")
const WATER := Color("4f9fc4")
const WOOD := Color("a9703f")


## Solid hedge just outside the playable area.
static func hedge(parent: Node3D, bounds: Rect2) -> void:
	var middle := bounds.get_center()
	var size := bounds.size
	for side: float in [-1.0, 1.0]:
		_hedge_side(parent, Vector3(middle.x + side * (size.x + EDGE) / 2.0, 0, middle.y), Vector2(EDGE, size.y + 2 * EDGE))
		_hedge_side(parent, Vector3(middle.x, 0, middle.y + side * (size.y + EDGE) / 2.0), Vector2(size.x + 2 * EDGE, EDGE))


static func _hedge_side(parent: Node3D, center: Vector3, size: Vector2) -> void:
	parent.add_child(Blocks.solid(center + Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD))
	parent.add_child(Blocks.mesh(center + Vector3(0, HEDGE_HEIGHT / 2.0, 0), Vector3(size.x, HEDGE_HEIGHT, size.y), HEDGE))


static func ground(parent: Node3D, area: Rect2, color: Color) -> void:
	parent.add_child(Blocks.mesh(Vector3(area.get_center().x, 0, area.get_center().y) + Vector3(0, -0.5, 0), Vector3(area.size.x, 1, area.size.y), color))


## Placeholder hills and a snowy peak, as in the Orchard Hollow concept.
static func backdrop(parent: Node3D, bounds: Rect2) -> void:
	var back := bounds.position.y - 60.0
	for hill: Array in [[-55.0, 26.0, 9.0], [-15.0, 32.0, 7.0], [30.0, 30.0, 10.0], [70.0, 28.0, 8.0]]:
		var mound := SphereMesh.new()
		mound.radius = hill[1]
		mound.height = hill[2] * 2.0
		parent.add_child(Blocks.colored(mound, Vector3(hill[0], 0, back), Color("8fa05a")))
	for peak: Array in [[22.0, 38.0, 20.0], [-28.0, 34.0, 13.0], [62.0, 34.0, 12.0]]:
		parent.add_child(_cone(Vector3(peak[0], 0, back - 25.0), peak[1], peak[2], Color("8078b0")))
	parent.add_child(_cone(Vector3(22.0, 20.0 * 0.62, back - 24.8), 38.0 * 0.385, 20.0 * 0.385, Color("fbf6ec")))


static func _cone(base: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	return Blocks.colored(cone, base + Vector3(0, height / 2.0, 0), color)


static func tree(parent: Node3D, at: Vector3, leaf_color: Color) -> void:
	parent.add_child(Blocks.solid(at + Vector3(0, 0.5, 0), Vector3(0.6, 1, 0.6), WORLD))
	parent.add_child(Blocks.mesh(at + Vector3(0, 0.6, 0), Vector3(0.35, 1.2, 0.35), Color("6b4a34")))
	var leaves := SphereMesh.new()
	leaves.radius = 1.1
	leaves.height = 2.0
	parent.add_child(Blocks.colored(leaves, at + Vector3(0, 2.0, 0), leaf_color))


## Solid, but drawn as two rails and posts.
static func fence(parent: Node3D, center: Vector3, size: Vector2) -> void:
	parent.add_child(Blocks.solid(center + Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD))
	for height: float in [0.35, 0.7]:
		parent.add_child(Blocks.mesh(center + Vector3(0, height, 0), Vector3(size.x, 0.12, size.y), WOOD))
	var along := Vector3.RIGHT if size.x > size.y else Vector3.BACK
	var length := maxf(size.x, size.y)
	var posts := ceili(length / 2.0)
	for i in posts + 1:
		var at := center + along * (float(i) / posts - 0.5) * length
		parent.add_child(Blocks.mesh(at + Vector3(0, FENCE_HEIGHT / 2.0, 0), Vector3(0.25, FENCE_HEIGHT, 0.25), WOOD.darkened(0.15)))

