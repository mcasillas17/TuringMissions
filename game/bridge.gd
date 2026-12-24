class_name Bridge
extends Node3D
## A drawbridge along z, held down by a rock on its plate. It never rises under anyone.

const PLATE_RADIUS := 0.6
const OCCUPIED_MARGIN := 0.3
const SWING_TIME := 0.4
const RAISED_ANGLE := deg_to_rad(65.0)
const BUTTON_UP := 0.16
const BUTTON_DOWN := 0.03
const POST_HEIGHT := 2.5
const PLANK := 0.33
const PLANK_TINTS: Array[Color] = [Color("ffffff"), Color("e9c9b6"), Color("f6dccb"), Color("dcb49d")]
const WORLD := 1
const ANIMALS := 2 | 4
const ROCK := 8

## Width (x) and length (z). Set before adding to the tree.
var size := Vector2(2.5, 3.0)
## Where the plate sits relative to the bridge.
var plate_offset := Vector3.ZERO
var lowered := false
var button: Node3D
var deck: Node3D
var ropes: Array[MeshInstance3D] = []

var _plate: Area3D
var _occupied: Area3D
var _gap: StaticBody3D


func _ready() -> void:
	_gap = Blocks.solid(Vector3(0, 0.5, 0), Vector3(size.x, 1, size.y), WORLD)
	add_child(_gap)
	_occupied = Blocks.area(Vector3(0, 0.5, 0),
			Vector3(size.x + 2 * OCCUPIED_MARGIN, 1, size.y + 2 * OCCUPIED_MARGIN), ANIMALS)
	add_child(_occupied)
	_plate = Blocks.area(plate_offset + Vector3(0, 0.5, 0), Vector3(PLATE_RADIUS, 1, PLATE_RADIUS), ROCK)
	add_child(_plate)
	_build_button()
	_build_deck()
	_build_frame()


## A wooden disc in a ring of stone. It sinks under the rock.
func _build_button() -> void:
	add_child(Blocks.disc(plate_offset + Vector3(0, 0.03, 0), 1.25, 0.1, "terrain/orchard-path", Color(0.6, 0.75, 0.95)))
	add_child(Blocks.disc(plate_offset + Vector3(0, 0.045, 0), 1.18, 0.1, "terrain/orchard-path", Color(0.8, 1.0, 1.25)))
	add_child(Blocks.disc(plate_offset + Vector3(0, 0.05, 0), 1.0, 0.1, "terrain/orchard-path", Color("4b3a3c")))
	button = Node3D.new()
	button.position = plate_offset + Vector3(0, BUTTON_UP, 0)
	button.add_child(Blocks.disc(Vector3(0, -0.06, 0), 0.94, 0.24, "terrain/bridge-planks", Color("b98a72")))
	button.add_child(Blocks.disc(Vector3(0, 0.055, 0), 0.94, 0.02, "terrain/orchard-path", Color("e8b04a")))
	button.add_child(Blocks.disc(Vector3(0, 0.06, 0), 0.82, 0.03, "terrain/bridge-planks", Color("e8bfa4")))
	var diamond := Blocks.mesh(Vector3(0, 0.09, 0), Vector3(0.5, 0.05, 0.5), Color("ffd04f"))
	diamond.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	diamond.rotation.y = PI / 4.0
	button.add_child(diamond)
	for i in 8:
		button.add_child(Blocks.disc(Vector3(0.88, 0.07, 0).rotated(Vector3.UP, i * TAU / 8.0), 0.045, 0.03, "terrain/orchard-path", Color("8a5a2a")))
	add_child(button)


## Loose planks on two beams, hinged on the far bank.
func _build_deck() -> void:
	deck = Node3D.new()
	deck.position.z = -size.y / 2.0
	deck.rotation.x = -RAISED_ANGLE
	var planks := roundi(size.y / PLANK)
	for i in planks:
		var tint: Color = PLANK_TINTS[i * 5 % PLANK_TINTS.size()]
		deck.add_child(Blocks.board(Vector3(0.03 * (i % 3 - 1), -0.03, (i + 0.5) * size.y / planks),
				Vector3(size.x - 0.08, 0.09, size.y / planks - 0.035), tint))
	for side: float in [-1.0, 1.0]:
		deck.add_child(Blocks.board(Vector3(side * (size.x / 2.0 - 0.18), -0.16, size.y / 2.0), Vector3(0.18, 0.16, size.y), Color("b98a72")))
		deck.add_child(Blocks.board(Vector3(side * (size.x / 2.0 - 0.03), 0.06, size.y / 2.0), Vector3(0.12, 0.12, size.y), Color("dcb49d")))
	add_child(deck)


## Tall posts carry the ropes that lift the deck. They stand in the creek's edge, out of the way.
func _build_frame() -> void:
	var far := -size.y / 2.0
	for side: float in [-1.0, 1.0]:
		var x := side * (size.x / 2.0 + 0.2)
		add_child(Blocks.board(Vector3(x, POST_HEIGHT / 2.0 - 0.3, far + 0.12), Vector3(0.24, POST_HEIGHT + 0.6, 0.24), Color("cc9f87")))
		add_child(Blocks.board(Vector3(x, POST_HEIGHT + 0.04, far + 0.12), Vector3(0.34, 0.1, 0.34), Color("ffe3d2")))
		add_child(Blocks.board(Vector3(x, 0.1, -far - 0.12), Vector3(0.24, 1.0, 0.24), Color("cc9f87")))
		add_child(Blocks.board(Vector3(x, 0.63, -far - 0.12), Vector3(0.32, 0.08, 0.32), Color("ffe3d2")))
		var line := Blocks.rope()
		ropes.append(line)
		add_child(line)
	add_child(Blocks.board(Vector3(0, POST_HEIGHT - 0.2, far + 0.12), Vector3(size.x + 0.7, 0.2, 0.18), Color("dcb49d")))
	# A rope over low pegs shows that the button works the bridge.
	var post := Vector3((size.x / 2.0 + 0.2) * (1.0 if plate_offset.x > 0.0 else -1.0), 0.45, -far - 0.12)
	var from := plate_offset + (post - plate_offset).normalized() * 1.2
	from.y = 0.12
	var pegs := maxi(1, roundi(from.distance_to(post) / 1.1))
	var last := from
	for i in range(1, pegs + 1):
		var next := from.lerp(post, float(i) / pegs)
		next.y = post.y if i == pegs else 0.24
		var piece := Blocks.rope(0.03)
		add_child(piece)
		Blocks.stretch(piece, last, next)
		if i < pegs:
			add_child(Blocks.board(Vector3(next.x, 0.12, next.z), Vector3(0.1, 0.3, 0.1), Color("cc9f87")))
		last = next


func _process(_delta: float) -> void:
	for i in ropes.size():
		var side := -1.0 if i == 0 else 1.0
		Blocks.stretch(ropes[i], Vector3(side * (size.x / 2.0 + 0.2), POST_HEIGHT - 0.15, -size.y / 2.0 + 0.12),
				deck.transform * Vector3(side * (size.x / 2.0 - 0.03), 0.1, size.y - 0.1))


func _physics_process(_delta: float) -> void:
	if _plate.has_overlapping_bodies():
		_set_lowered(true)
	elif not _occupied.has_overlapping_bodies():
		_set_lowered(false)


func _set_lowered(down: bool) -> void:
	if down == lowered:
		return
	lowered = down
	_gap.get_child(0).set_deferred("disabled", down)
	var swing := create_tween().set_parallel()
	swing.tween_property(deck, "rotation:x", 0.0 if down else -RAISED_ANGLE, SWING_TIME)
	swing.tween_property(button, "position:y", BUTTON_DOWN if down else BUTTON_UP, SWING_TIME / 2.0)
