class_name SecurityDrone
extends Area2D

## Patrolling Helios Corp security drone.
## Damages the player on contact; destroyed cleanly by the player's plasma katana slash.

signal destroyed(world_pos: Vector2)

@export var patrol_distance: float = 160.0
@export var patrol_speed: float = 125.0

var _origin: Vector2 = Vector2.ZERO
var _direction: float = 1.0
var _time: float = 0.0
var _alive: bool = true


func _ready() -> void:
	_origin = position
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_time += delta
	position.x += _direction * patrol_speed * delta
	if position.x > _origin.x + patrol_distance:
		position.x = _origin.x + patrol_distance
		_direction = -1.0
	elif position.x < _origin.x - patrol_distance:
		position.x = _origin.x - patrol_distance
		_direction = 1.0

	position.y = _origin.y + sin(_time * 4.2) * 10.0
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not _alive:
		return
	if body is Player:
		body.take_damage(1, global_position.x)


func take_hit() -> void:
	if not _alive:
		return
	_alive = false
	destroyed.emit(global_position)
	queue_free()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 9.0)
	var f := _direction

	# Red scanning cone pointing in patrol direction.
	var cone := PackedVector2Array([
		Vector2(f * 10.0, 0.0),
		Vector2(f * 92.0, -26.0),
		Vector2(f * 92.0, 26.0),
	])
	draw_colored_polygon(cone, Color(1.0, 0.14, 0.28, 0.16 + pulse * 0.08))

	# Armored hexagonal drone chassis with comic ink border.
	var hull := PackedVector2Array([
		Vector2(-26, 0),
		Vector2(-14, -18),
		Vector2(14, -18),
		Vector2(26, 0),
		Vector2(14, 18),
		Vector2(-14, 18),
	])
	draw_colored_polygon(hull, Color(0.12, 0.13, 0.19))
	draw_polyline(hull, Color(0.02, 0.02, 0.04), 3.5, true)

	# Glowing crimson eye.
	draw_circle(Vector2(f * 6.0, 0.0), 10.0, Color(1.0, 0.15, 0.28, 0.35 + pulse * 0.25))
	draw_circle(Vector2(f * 6.0, 0.0), 6.0, Color(1.0, 0.22, 0.34))
	draw_circle(Vector2(f * 6.0, 0.0), 2.5, Color(1.0, 0.92, 0.92))
