class_name Turing
extends CharacterBody3D
## The player: moves relative to the screen and barks.

signal barked(origin: Vector3)

const SPEED := 5.0
const BARK_RADIUS := 7.0
const BARK_COOLDOWN := 0.6
const BARK_RING_TIME := 0.4

var can_control := true

var _bark_wait := 0.0
var _ring_tween: Tween

@onready var _sprite: DirectionalSprite = $Sprite
@onready var _ring: MeshInstance3D = $BarkRing


func _physics_process(delta: float) -> void:
	_bark_wait = maxf(0.0, _bark_wait - delta)
	var input := Vector2.ZERO
	if can_control:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector3(input.x, 0.0, input.y) * SPEED
	move_and_slide()
	_sprite.face(velocity)
	_sprite.moving = velocity.length() > 0.1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("bark") and not event.is_echo():
		bark()


func bark() -> void:
	if not can_control or _bark_wait > 0.0:
		return
	_bark_wait = BARK_COOLDOWN
	_show_ring()
	barked.emit(global_position)


func _show_ring() -> void:
	if _ring_tween:
		_ring_tween.kill()
	_ring.visible = true
	_ring.transparency = 0.2
	_ring.scale = Vector3.ONE * 0.1
	_ring_tween = create_tween().set_parallel()
	_ring_tween.tween_property(_ring, "scale", Vector3.ONE * BARK_RADIUS, BARK_RING_TIME)
	_ring_tween.tween_property(_ring, "transparency", 1.0, BARK_RING_TIME)
	_ring_tween.chain().tween_callback(_ring.hide)
