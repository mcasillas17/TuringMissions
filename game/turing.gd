class_name Turing
extends CharacterBody3D
## The player: moves relative to the screen, barks and drags rocks.

signal barked(origin: Vector3)

const SPEED := 5.0
const DRAG_SPEED := 2.0
const GRAB_RANGE := 1.5
const LOSE_GRIP_RANGE := 2.2
const BARK_RADIUS := 7.0
const BARK_COOLDOWN := 0.6
const BARK_RING_TIME := 0.4

var can_control := true
var held_rock: Rock

var _bark_wait := 0.0
var _ring_tween: Tween

@onready var _sprite: DirectionalSprite = $Sprite
@onready var _ring: MeshInstance3D = $BarkRing


func _physics_process(delta: float) -> void:
	_bark_wait = maxf(0.0, _bark_wait - delta)
	var input := Vector2.ZERO
	if can_control:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	elif held_rock:
		_release()
	velocity = Vector3(input.x, 0.0, input.y) * (DRAG_SPEED if held_rock else SPEED)
	if held_rock:
		velocity = held_rock.drag(velocity)
		if global_position.distance_to(held_rock.global_position) > LOSE_GRIP_RANGE:
			_release()
	move_and_slide()
	_sprite.face(velocity)
	_sprite.moving = velocity.length() > 0.1
	if held_rock:
		_sprite.wake()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("bark") and not event.is_echo():
		bark()
	elif event.is_action_pressed("grab") and not event.is_echo():
		toggle_grab()


func toggle_grab() -> void:
	if held_rock:
		_release()
		return
	if not can_control:
		return
	var nearest := GRAB_RANGE
	for rock: Rock in get_tree().get_nodes_in_group("rocks"):
		var distance := global_position.distance_to(rock.global_position)
		if distance <= nearest:
			nearest = distance
			held_rock = rock
	if held_rock:
		add_collision_exception_with(held_rock)


func _release() -> void:
	remove_collision_exception_with(held_rock)
	held_rock = null


func bark() -> void:
	if not can_control or _bark_wait > 0.0:
		return
	_bark_wait = BARK_COOLDOWN
	_sprite.bark()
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
