class_name Player
extends CharacterBody2D

## Cyber-ninja side-scrolling controller with Ninja Gaiden-inspired mechanics:
## responsive running, variable jump height, coyote time, wall-cling/wall-jump,
## and a directional plasma katana slash.

signal health_changed(current: int, max_hp: int)
signal died
signal slash_landed

@export var move_speed: float = 430.0
@export var acceleration: float = 2800.0
@export var friction: float = 2600.0
@export var gravity: float = 1680.0
@export var max_fall_speed: float = 980.0
@export var jump_velocity: float = -670.0
@export var wall_slide_speed: float = 120.0
@export var wall_jump_push: float = 470.0
@export var wall_jump_velocity: float = -630.0
@export var max_health: int = 3

@onready var slash_pivot: Node2D = $SlashPivot
@onready var slash_area: Area2D = $SlashPivot/SlashArea
@onready var slash_shape: CollisionShape2D = $SlashPivot/SlashArea/CollisionShape2D

var health: int = 3
var facing: int = 1

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _wall_jump_lock: float = 0.0
var _attack_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _invuln_timer: float = 0.0
var _anim_time: float = 0.0
var _is_wall_sliding: bool = false


func _ready() -> void:
	health = max_health
	slash_shape.disabled = true
	slash_area.area_entered.connect(_on_slash_area_entered)
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	_anim_time += delta
	_update_timers(delta)

	var input_dir := Input.get_axis("move_left", "move_right")

	# Update facing direction unless locked mid-wall-jump.
	if input_dir != 0.0 and _wall_jump_lock <= 0.0:
		facing = 1 if input_dir > 0.0 else -1
		slash_pivot.scale.x = facing

	# Horizontal movement.
	if _wall_jump_lock <= 0.0:
		if input_dir != 0.0:
			velocity.x = move_toward(velocity.x, input_dir * move_speed, acceleration * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Gravity & Ninja Gaiden wall-cling / slide.
	var on_floor := is_on_floor()
	if on_floor:
		_coyote_timer = 0.10
		_is_wall_sliding = false
	else:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		_is_wall_sliding = is_on_wall_only() and velocity.y > 0.0
		if _is_wall_sliding:
			velocity.y = minf(velocity.y, wall_slide_speed)

	# Jump buffer + execution (ground jump or wall-jump).
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = 0.11

	if _jump_buffer_timer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			AudioManager.play_sfx("jump", 0.06)
		elif is_on_wall_only():
			var wall_normal := get_wall_normal()
			velocity.x = wall_normal.x * wall_jump_push
			velocity.y = wall_jump_velocity
			facing = 1 if wall_normal.x > 0.0 else -1
			slash_pivot.scale.x = facing
			_wall_jump_lock = 0.14
			_jump_buffer_timer = 0.0
			_is_wall_sliding = false
			AudioManager.play_sfx("jump", 0.10)

	# Variable jump height: release Jump early for a shorter hop.
	if Input.is_action_just_released("jump") and velocity.y < -180.0:
		velocity.y *= 0.48

	# Plasma katana slash attack.
	if Input.is_action_just_pressed("attack") and _attack_cooldown <= 0.0:
		_start_attack()

	move_and_slide()
	queue_redraw()


func _update_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_wall_jump_lock = maxf(0.0, _wall_jump_lock - delta)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)

	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			slash_shape.disabled = true


func _start_attack() -> void:
	_attack_timer = 0.13
	_attack_cooldown = 0.24
	slash_shape.disabled = false
	AudioManager.play_sfx("slash", 0.08)


func _on_slash_area_entered(area: Area2D) -> void:
	if area.has_method("take_hit"):
		area.take_hit()
		slash_landed.emit()


func take_damage(amount: int, from_x: float) -> void:
	if _invuln_timer > 0.0:
		return
	health = maxi(0, health - amount)
	_invuln_timer = 1.0
	health_changed.emit(health, max_health)
	AudioManager.play_sfx("hurt")

	# Classic Ninja Gaiden knockback pop.
	var push_dir := -1.0 if from_x > global_position.x else 1.0
	velocity = Vector2(push_dir * 340.0, -340.0)
	_wall_jump_lock = 0.18

	if health <= 0:
		died.emit()


func _draw() -> void:
	# Blink during invincibility frames.
	if _invuln_timer > 0.0 and int(_invuln_timer * 18.0) % 2 == 0:
		return

	var f := float(facing)
	var run_swing := 0.0
	if is_on_floor() and absf(velocity.x) > 30.0:
		run_swing = sin(_anim_time * 16.0) * 10.0

	# Animated crimson scarf trailing behind movement.
	var wind := sin(_anim_time * 11.0) * 5.0
	var trail_x := -f * (26.0 + absf(velocity.x) * 0.04)
	var trail_y := clampf(-velocity.y * 0.025, -14.0, 14.0)
	var scarf := PackedVector2Array([
		Vector2(-f * 4.0, -14.0),
		Vector2(trail_x * 0.65, -16.0 + wind * 0.5 + trail_y * 0.5),
		Vector2(trail_x * 1.45, -8.0 - wind + trail_y),
		Vector2(trail_x * 0.75, -5.0 + wind * 0.4 + trail_y * 0.5),
		Vector2(-f * 2.0, -6.0),
	])
	draw_colored_polygon(scarf, Color(0.95, 0.15, 0.32))
	draw_polyline(scarf, Color(0.02, 0.02, 0.04), 2.5, true)

	# Legs (animated stride).
	draw_line(Vector2(-5.0, 10.0), Vector2(-6.0 - run_swing, 28.0), Color(0.08, 0.10, 0.18), 7.0)
	draw_line(Vector2(5.0, 10.0), Vector2(6.0 + run_swing, 28.0), Color(0.12, 0.15, 0.26), 7.0)

	# Armored torso with bold comic ink outline.
	var torso := Rect2(-13.0, -12.0, 26.0, 25.0)
	draw_rect(torso, Color(0.09, 0.12, 0.22))
	draw_rect(torso, Color(0.02, 0.02, 0.04), false, 3.0)
	# Neon chest accent.
	draw_line(Vector2(-7.0, -4.0), Vector2(7.0, 4.0), Color(0.16, 0.94, 1.0), 3.0)

	# Helmet / head.
	var head := Rect2(-12.0, -30.0, 24.0, 19.0)
	draw_rect(head, Color(0.12, 0.15, 0.26))
	draw_rect(head, Color(0.02, 0.02, 0.04), false, 3.0)

	# Glowing cyan visor facing look direction.
	var visor := Rect2(f * 2.0 - (0.0 if f > 0 else 12.0), -25.0, 12.0, 6.0)
	draw_rect(visor, Color(0.16, 0.96, 1.0))

	# Wall-slide friction sparks!
	if _is_wall_sliding:
		var wall_x := f * 15.0
		draw_circle(Vector2(wall_x, -6.0 + sin(_anim_time * 35.0) * 6.0), 4.0, Color(1.0, 0.85, 0.25))
		draw_circle(Vector2(wall_x, 6.0 + cos(_anim_time * 30.0) * 5.0), 3.0, Color(0.2, 0.96, 1.0))

	# Plasma katana slash crescent while attacking!
	if _attack_timer > 0.0:
		var progress := 1.0 - (_attack_timer / 0.13)
		var alpha := clampf(1.2 - progress, 0.2, 1.0)
		var arc := PackedVector2Array([
			Vector2(f * 14.0, -34.0),
			Vector2(f * 58.0, -24.0),
			Vector2(f * 76.0, 0.0),
			Vector2(f * 54.0, 24.0),
			Vector2(f * 14.0, 30.0),
			Vector2(f * 42.0, 12.0),
			Vector2(f * 50.0, 0.0),
			Vector2(f * 42.0, -14.0),
		])
		draw_colored_polygon(arc, Color(0.16, 0.96, 1.0, 0.72 * alpha))
		draw_polyline(arc, Color(1.0, 1.0, 1.0, 0.9 * alpha), 3.0, true)
