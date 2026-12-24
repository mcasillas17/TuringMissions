class_name FollowCamera
extends Camera3D
## Follows its target without ever turning, so the drawings always match the view.

@export var tilt_degrees := 20.0
@export var distance := 11.0
## Looks a little above Turing, which leaves room for the horizon.
@export var aim_height := 1.0
@export var follow_speed := 5.0

var target: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rotation = Vector3(-deg_to_rad(tilt_degrees), 0, 0)


## Starts following without gliding in from somewhere else.
func follow(node: Node3D) -> void:
	target = node
	global_position = _wanted_position()


func _process(delta: float) -> void:
	if target:
		global_position = global_position.lerp(_wanted_position(), 1.0 - exp(-follow_speed * delta))


func _wanted_position() -> Vector3:
	return target.get_global_transform_interpolated().origin + Vector3.UP * aim_height + basis.z * distance
