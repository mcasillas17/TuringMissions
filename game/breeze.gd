class_name Breeze
extends Node3D
## Makes the tree drawing it is under sway: still most of the time, then a soft gust at a random
## moment, which also shakes a few leaves loose.

const SHADER := preload("res://game/breeze.gdshader")
const WAIT_MIN := 7.0
const WAIT_MAX := 20.0
const GUST_MIN := 5.0
const GUST_MAX := 8.0
const LEAN := 0.011
const SWINGS := 1.5

var bend := 0.0

var _wait := randf_range(1.0, WAIT_MAX)
var _gust := randf_range(GUST_MIN, GUST_MAX)
var _time := 0.0
var _side := 1.0
var _material := ShaderMaterial.new()
var _leaves := CPUParticles3D.new()


## The leaves sheet holds 4 by 3 drawings.
func _init(tree: Sprite3D, leaves: String, leaf_size: float) -> void:
	_material.shader = SHADER
	_material.set_shader_parameter("drawing", tree.texture)
	tree.material_override = _material
	var tall := tree.texture.get_height() * tree.pixel_size
	var leaf := StandardMaterial3D.new()
	leaf.albedo_texture = load(leaves)
	leaf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	leaf.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	leaf.particles_anim_h_frames = 4
	leaf.particles_anim_v_frames = 3
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * leaf_size
	quad.material = leaf
	_leaves.mesh = quad
	_leaves.emitting = false
	_leaves.amount = 7
	_leaves.lifetime = 4.5
	_leaves.position = Vector3(0, tall * 0.62, 0.15)
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(tall * 0.38, tall * 0.12, 0.1)
	_leaves.direction = Vector3.DOWN
	_leaves.spread = 35.0
	_leaves.gravity = Vector3(0.12, -0.18, 0)
	_leaves.initial_velocity_min = 0.15
	_leaves.initial_velocity_max = 0.4
	_leaves.angle_max = 360.0
	_leaves.angular_velocity_min = -80.0
	_leaves.angular_velocity_max = 80.0
	_leaves.anim_offset_max = 1.0
	var fade := Curve.new()
	for point: Vector2 in [Vector2(0, 0), Vector2(0.12, 1), Vector2(0.85, 1), Vector2(1, 0)]:
		fade.add_point(point)
	_leaves.scale_amount_curve = fade
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_leaves)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	_time += delta
	var progress := _time / _gust
	if progress >= 1.0:
		_wait = randf_range(WAIT_MIN, WAIT_MAX)
		_gust = randf_range(GUST_MIN, GUST_MAX)
		_side = [-1.0, 1.0].pick_random()
		_time = 0.0
		bend = 0.0
	else:
		# Swells and dies down, so it starts and ends without a jerk.
		var strength := pow(sin(progress * PI), 2.0)
		bend = LEAN * _side * strength * sin(progress * TAU * SWINGS)
	_leaves.emitting = progress > 0.2 and progress < 0.7
	_material.set_shader_parameter("bend", bend)
