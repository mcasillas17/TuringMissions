class_name Train
extends Node3D
## Placeholder steam train facing +x. The origin is the carriage door, at ground level.

const DEPART_DISTANCE := 30.0
const DEPART_TIME := 3.0


func _ready() -> void:
	var red := Color("b5382f")
	var dark := Color("37323f")
	add_child(Blocks.mesh(Vector3(0, 1.3, 0), Vector3(5, 1.6, 1.8), red))
	add_child(Blocks.mesh(Vector3(0, 2.2, 0), Vector3(5.4, 0.2, 2.1), dark))
	add_child(Blocks.mesh(Vector3(0, 1.1, 0.91), Vector3(0.9, 1.3, 0.05), Color("6b2a28")))
	for x: float in [-1.6, 1.6]:
		add_child(Blocks.mesh(Vector3(x, 1.6, 0.91), Vector3(1.0, 0.6, 0.05), Color("ffd98a")))
	add_child(Blocks.mesh(Vector3(3.8, 1.5, 0), Vector3(1.6, 2.2, 1.8), dark))
	var boiler := CylinderMesh.new()
	boiler.top_radius = 0.75
	boiler.bottom_radius = 0.75
	boiler.height = 3.0
	var body := Blocks.colored(boiler, Vector3(6.0, 1.35, 0), Color("3f6b5c"))
	body.rotation.z = PI / 2.0
	add_child(body)
	add_child(Blocks.mesh(Vector3(6.8, 2.4, 0), Vector3(0.4, 0.8, 0.4), dark))
	for x: float in [-1.8, 1.8, 3.8, 5.4, 6.8]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.42
		wheel.bottom_radius = 0.42
		wheel.height = 2.0
		var pair := Blocks.colored(wheel, Vector3(x, 0.42, 0), Color("4a4453"))
		pair.rotation.x = PI / 2.0
		add_child(pair)
	add_child(_steam())


func depart() -> void:
	var go := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	go.tween_property(self, "position:x", position.x + DEPART_DISTANCE, DEPART_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _steam() -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.25
	puff.height = 0.5
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("f7f0e2")
	puff.material = white
	steam.mesh = puff
	steam.position = Vector3(6.8, 2.9, 0)
	steam.amount = 10
	steam.lifetime = 2.5
	steam.direction = Vector3(-0.4, 1, 0)
	steam.spread = 12.0
	steam.gravity = Vector3.ZERO
	steam.initial_velocity_min = 0.7
	steam.initial_velocity_max = 1.1
	return steam
