class_name Sheep
extends CharacterBody3D
## A common sheep. Steered only by Turing, the flock, obstacles and the pen's small gate nudge.

enum State { GRAZE, WANDER, ALERT, FLEE, STARTLED, SLIP, PENNED }

const ALERT_RADIUS := 5.0
const FLEE_RADIUS := 3.5
const HEARING_RADIUS := 7.0
const FLEE_SPEED := 3.5
const STARTLED_SPEED := 5.0
const RUN_ABOVE := 2.0
const STARTLED_TIME := 1.5
const CALM_DOWN_TIME := 0.5
const STUCK_TIME := 0.75
const STUCK_DISTANCE := 0.3
const SLIP_TIME := 1.2
const SLIP_ANGLE := deg_to_rad(50.0)
const SLIP_LOOK := 4.0
const FLOCK_RADIUS := 6.0
const WANDER_RADIUS := 4.0
const WANDER_TIME := 4.0
const LOOK_AHEAD := 1.2
const WALL_REACH := 0.9
const WALL_PUSH := 0.35
const SOLID_MASK := 1 | 8  # world and rock
const WANDER_BARRIER_LAYER := 6
const TRAIT_SPREAD := 0.25

@export var ribbon_color := Color.WHITE
@export var rng_seed := 0
@export var wander_speed := 1.2
@export var wander_wait := 4.0
@export var flock_pull := 0.3

var state := State.GRAZE
var turing: Node3D
var flock: Array[Sheep] = []
## Set by the pen while this sheep is right outside the gate.
var nudge := Vector3.ZERO

var _rng := RandomNumberGenerator.new()
var _timer := 0.0
var _calm_time := 0.0
var _stuck_time := 0.0
var _stuck_from := Vector3.ZERO
var _facing := Vector3.BACK
var _slip_way := Vector3.ZERO
var _home := Vector3.ZERO
var _target := Vector3.ZERO

@onready var _sprite: DirectionalSprite = $Sprite


## The same individual every time, in its level and later on the farm.
static func from_level(data: LevelData, index: int) -> Sheep:
	var one: Sheep = load("res://game/sheep.tscn").instantiate()
	var rng := RandomNumberGenerator.new()
	rng.seed = index
	one.rng_seed = index
	one.wander_speed *= rng.randf_range(1.0 - TRAIT_SPREAD, 1.0 + TRAIT_SPREAD)
	one.wander_wait *= rng.randf_range(1.0 - TRAIT_SPREAD, 1.0 + TRAIT_SPREAD)
	one.flock_pull *= rng.randf_range(1.0 - TRAIT_SPREAD, 1.0 + TRAIT_SPREAD)
	one.ribbon_color = data.sheep_ribbons[index]
	return one


## Joins a flock that Turing can herd. The list is shared, so every sheep sees the whole flock.
func join(group: Array[Sheep], dog: Turing) -> void:
	turing = dog
	flock = group
	group.append(self)
	dog.barked.connect(hear_bark)


func _enter_tree() -> void:
	$Sprite.overlay_color = ribbon_color


func _ready() -> void:
	_rng.seed = rng_seed
	_home = global_position
	_enter(State.GRAZE)


func hear_bark(origin: Vector3) -> void:
	if state == State.PENNED or state == State.SLIP:
		return
	if global_position.distance_to(origin) <= HEARING_RADIUS:
		_enter(State.STARTLED)


## Called once by the pen. The sheep walks to its spot and stays there.
func secure(rest_spot: Vector3) -> void:
	_target = rest_spot
	_enter(State.PENNED)


func _physics_process(delta: float) -> void:
	_timer -= delta
	_think(delta)
	velocity = _wanted_velocity()
	move_and_slide()
	if velocity.length() > 0.1:
		_facing = velocity.normalized()
	elif state == State.ALERT:
		_facing = -_away_from_turing()
	_sprite.face(_facing)
	_sprite.moving = velocity.length() > 0.1
	_sprite.gait = "run" if velocity.length() > RUN_ABOVE else "walk"
	_sprite.pastime = "graze" if state in [State.GRAZE, State.PENNED] else ""


func _think(delta: float) -> void:
	var distance := _turing_distance()
	match state:
		State.GRAZE, State.WANDER, State.ALERT:
			if distance < FLEE_RADIUS:
				_enter(State.FLEE)
			elif distance < ALERT_RADIUS:
				if state != State.ALERT:
					_enter(State.ALERT)
			elif state == State.ALERT:
				_enter(State.GRAZE)
			elif state == State.GRAZE and _timer <= 0.0:
				_enter(State.WANDER)
			elif state == State.WANDER and (_timer <= 0.0 or global_position.distance_to(_target) < 0.2):
				_enter(State.GRAZE)
		State.FLEE:
			_calm_time = _calm_time + delta if distance > FLEE_RADIUS else 0.0
			if distance > ALERT_RADIUS:
				_enter(State.GRAZE)
			elif _calm_time > CALM_DOWN_TIME:
				_enter(State.ALERT)
			else:
				_check_stuck(delta)
		State.STARTLED:
			if _timer <= 0.0:
				_enter(State.FLEE)
			else:
				_check_stuck(delta)
		State.SLIP:
			if _timer <= 0.0:
				_enter(State.FLEE)


func _enter(next: State) -> void:
	# Settle down where a chase ended, not where a stroll did.
	if state in [State.FLEE, State.STARTLED, State.SLIP]:
		_home = global_position
	if next != state:  # a repeated bark must not restart the escape from a corner
		_stuck_time = 0.0
		_stuck_from = global_position
	state = next
	_calm_time = 0.0
	match next:
		State.GRAZE:
			_timer = wander_wait * _rng.randf_range(0.5, 1.5)
		State.WANDER:
			_timer = WANDER_TIME
			_target = _pick_wander_target()
		State.STARTLED:
			_timer = STARTLED_TIME
		State.SLIP:
			_timer = SLIP_TIME
			_slip_way = _slip_direction()
	# Only a calm sheep is kept away from the gate and crossings, so the mission cannot solve itself.
	set_collision_mask_value(WANDER_BARRIER_LAYER, next in [State.GRAZE, State.WANDER, State.ALERT])


func _wanted_velocity() -> Vector3:
	match state:
		State.WANDER, State.PENNED:
			var way := _target - global_position
			way.y = 0.0
			return way.normalized() * wander_speed if way.length() > 0.15 else Vector3.ZERO
		State.FLEE:
			return _flee_direction() * FLEE_SPEED
		State.STARTLED:
			return _flee_direction() * STARTLED_SPEED
		State.SLIP:
			return _slip_way * STARTLED_SPEED
	return Vector3.ZERO


func _check_stuck(delta: float) -> void:
	_stuck_time += delta
	if _stuck_time < STUCK_TIME:
		return
	if global_position.distance_to(_stuck_from) < STUCK_DISTANCE:
		_enter(State.SLIP)
	_stuck_time = 0.0
	_stuck_from = global_position


func _turing_distance() -> float:
	return global_position.distance_to(turing.global_position) if turing else INF


func _away_from_turing() -> Vector3:
	var away := global_position - turing.global_position
	away.y = 0.0
	# Standing exactly on the sheep gives no direction, so use the way it already faces.
	return away.normalized() if away.length() > 0.01 else _facing


func _flee_direction() -> Vector3:
	var dir := _away_from_turing() + nudge
	if state == State.FLEE:
		dir += _to_flock_center() * flock_pull
	dir = dir.normalized()
	var hit := _cast(dir, LOOK_AHEAD)
	if hit:
		var along := dir.slide(hit.normal)
		if along.length() > 0.2:  # head-on gives no sideways direction; SLIP handles it
			dir = along.normalized()
	return (dir + _off_the_wall() * WALL_PUSH).normalized()


## Away from a wall or rock right beside the sheep, so it can be steered back into the open.
func _off_the_wall() -> Vector3:
	var push := Vector3.ZERO
	for i in 8:
		var hit := _cast(Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4.0), WALL_REACH)
		if hit:
			push += hit.normal
	push.y = 0.0
	return push.normalized()


## Past Turing, to whichever side has more room.
func _slip_direction() -> Vector3:
	var to_turing := -_away_from_turing()
	var left := to_turing.rotated(Vector3.UP, SLIP_ANGLE)
	var right := to_turing.rotated(Vector3.UP, -SLIP_ANGLE)
	return left if _clearance(left) >= _clearance(right) else right


func _to_flock_center() -> Vector3:
	var center := _flock_center()
	return (center - global_position).normalized() if center.is_finite() else Vector3.ZERO


## Average position of nearby free sheep, or infinity when alone.
func _flock_center() -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for other in flock:
		if other != self and other.state != State.PENNED \
				and global_position.distance_to(other.global_position) < FLOCK_RADIUS:
			sum += other.global_position
			count += 1
	return sum / count if count > 0 else Vector3.INF


func _pick_wander_target() -> Vector3:
	var angle := _rng.randf_range(0.0, TAU)
	var spot := _home + Vector3(cos(angle), 0, sin(angle)) * _rng.randf_range(1.0, WANDER_RADIUS)
	var center := _flock_center()
	return spot.lerp(center, flock_pull) if center.is_finite() else spot


func _cast(dir: Vector3, length: float) -> Dictionary:
	var from := global_position + Vector3.UP * 0.5
	var ray := PhysicsRayQueryParameters3D.create(from, from + dir * length, SOLID_MASK)
	return get_world_3d().direct_space_state.intersect_ray(ray)


func _clearance(dir: Vector3) -> float:
	var hit := _cast(dir, SLIP_LOOK)
	return global_position.distance_to(hit.position) if hit else SLIP_LOOK
