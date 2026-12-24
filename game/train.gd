class_name Train
extends Node3D
## Steam train facing +x. The origin is the carriage door, at ground level.

const DEPART_DISTANCE := 30.0
const DEPART_TIME := 3.0
const HEIGHT := 3.5
const LOCOMOTIVE := Vector3(5.45, 0, 0)
const CHIMNEY := Vector3(7.05, 3.1, 0.05)


func _ready() -> void:
	add_child(Scenery.prop("railway/carriage", Vector3.ZERO, HEIGHT, Vector2(6.0, 1.8)))
	add_child(Scenery.prop("railway/locomotive", LOCOMOTIVE, HEIGHT, Vector2(6.0, 1.8)))
	add_child(_steam())


func depart() -> void:
	var go := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	go.tween_property(self, "position:x", position.x + DEPART_DISTANCE, DEPART_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Each puff plays its four drawings once: small, growing, big, gone.
func _steam() -> CPUParticles3D:
	var look := StandardMaterial3D.new()
	look.albedo_texture = load(Scenery.ART + "ambient/steam.png")
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.particles_anim_h_frames = 4
	look.particles_anim_v_frames = 1
	var puff := QuadMesh.new()
	puff.size = Vector2(1.8, 1.5)
	puff.material = look
	var steam := CPUParticles3D.new()
	steam.mesh = puff
	steam.position = CHIMNEY
	steam.amount = 5
	steam.lifetime = 2.5
	steam.anim_speed_min = 1.0
	steam.anim_speed_max = 1.0
	steam.direction = Vector3(-0.4, 1, 0)
	steam.spread = 12.0
	steam.gravity = Vector3.ZERO
	steam.initial_velocity_min = 0.7
	steam.initial_velocity_max = 1.1
	return steam
