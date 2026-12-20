extends Node2D

## Stage 1: Neon Rooftops
## Side-scrolling action platformer stage with parallax megacity skyline,
## Ninja Gaiden wall-jump chimney, patrolling Helios drones, and extraction beacon.

signal stage_cleared

const LEVEL_WIDTH := 3400.0
const FALL_DEATH_Y := 860.0
const SPAWN_POS := Vector2(140.0, 540.0)

@export var drone_scene: PackedScene = preload("res://scenes/drone.tscn")

@onready var player: Player = $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var solids_root: Node2D = $WorldSolids
@onready var drones_root: Node2D = $Drones
@onready var beacon_area: Area2D = $ExtractionBeacon
@onready var health_label: Label = $HUD/TopBar/HealthLabel
@onready var drones_label: Label = $HUD/TopBar/DronesLabel
@onready var skyline_far: Node2D = $ParallaxFar/SkylineFar
@onready var skyline_mid: Node2D = $ParallaxMid/SkylineMid

# Platform geometry: [Rect2(x, y, w, h), neon_trim_color]
var _platforms: Array[Array] = [
	# Starting rooftop & warm-up crate
	[Rect2(0, 600, 760, 260), Color(0.16, 0.94, 1.0)],
	[Rect2(460, 520, 170, 80), Color(1.0, 0.22, 0.58)],
	# Mid rooftop + elevated catwalk
	[Rect2(920, 560, 940, 300), Color(0.16, 0.94, 1.0)],
	[Rect2(1150, 445, 310, 26), Color(1.0, 0.82, 0.25)],
	# Helper step + left billboard wall for the Ninja Gaiden wall-jump chimney
	[Rect2(1520, 465, 130, 24), Color(1.0, 0.22, 0.58)],
	[Rect2(1650, 220, 42, 230), Color(1.0, 0.22, 0.58)],
	# High rooftop building (left face forms the right wall of the chimney!)
	[Rect2(1860, 280, 660, 580), Color(0.16, 0.94, 1.0)],
	# Final extraction deck
	[Rect2(2700, 460, 700, 400), Color(0.22, 0.98, 0.65)],
	# Left/right invisible boundary walls (styled as edge neon pylons)
	[Rect2(-40, 0, 40, 720), Color(0.16, 0.94, 1.0)],
	[Rect2(3400, 0, 40, 720), Color(0.22, 0.98, 0.65)],
]

var _drone_spawns: Array[Array] = [
	[Vector2(1320, 505), 165.0, 125.0],
	[Vector2(2190, 225), 175.0, 145.0],
	[Vector2(2935, 405), 135.0, 155.0],
]

var _drones_destroyed: int = 0
var _total_drones: int = 0
var _shake_amount: float = 0.0
var _sparks: Array[Dictionary] = []
var _time: float = 0.0
var _cleared: bool = false


func _ready() -> void:
	_build_level_geometry()
	_spawn_drones()
	_build_parallax_art()

	player.position = SPAWN_POS
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	player.slash_landed.connect(_on_slash_landed)
	beacon_area.body_entered.connect(_on_beacon_entered)

	camera.limit_left = 0
	camera.limit_right = int(LEVEL_WIDTH)
	camera.limit_top = 0
	camera.limit_bottom = 720

	_on_player_health_changed(player.health, player.max_health)
	_update_drones_label()


func _process(delta: float) -> void:
	_time += delta

	# Fall-pit safety respawn.
	if not _cleared and player.position.y > FALL_DEATH_Y:
		_reset_stage()
		return

	# Camera hit-shake decay.
	if _shake_amount > 0.2:
		_shake_amount = lerpf(_shake_amount, 0.0, 12.0 * delta)
		camera.offset = Vector2(
			randf_range(-_shake_amount, _shake_amount),
			randf_range(-_shake_amount, _shake_amount)
		)
	else:
		camera.offset = Vector2.ZERO

	# Update spark particles.
	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp["pos"] += sp["vel"] * delta
		sp["vel"].y += 650.0 * delta
		sp["life"] -= delta
		if sp["life"] <= 0.0:
			_sparks.remove_at(i)

	queue_redraw()


func _build_level_geometry() -> void:
	for entry in _platforms:
		var rect: Rect2 = entry[0]
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = rect.position + rect.size * 0.5

		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		body.add_child(shape)
		solids_root.add_child(body)


func _spawn_drones() -> void:
	for child in drones_root.get_children():
		child.queue_free()

	_drones_destroyed = 0
	_total_drones = _drone_spawns.size()
	for spec in _drone_spawns:
		var drone: SecurityDrone = drone_scene.instantiate()
		drone.position = spec[0]
		drone.patrol_distance = spec[1]
		drone.patrol_speed = spec[2]
		drone.destroyed.connect(_on_drone_destroyed)
		drones_root.add_child(drone)


func _build_parallax_art() -> void:
	# Far parallax skyline (soft, distant atmospheric silhouettes).
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var x := 0.0
	while x < 2400.0:
		var w := rng.randf_range(75.0, 150.0)
		var h := rng.randf_range(180.0, 430.0)
		var b := ColorRect.new()
		b.position = Vector2(x, 720.0 - h)
		b.size = Vector2(w, h)
		b.color = Color(0.08, 0.06, 0.16, 0.72)
		skyline_far.add_child(b)

		var trim := ColorRect.new()
		trim.position = Vector2(x, 720.0 - h)
		trim.size = Vector2(2.0, h)
		trim.color = Color(0.22, 0.68, 0.85, 0.18) if int(x) % 2 == 0 else Color(0.85, 0.25, 0.55, 0.18)
		skyline_far.add_child(trim)
		x += w + rng.randf_range(16.0, 45.0)

	# Mid parallax skyline (muted violet-navy spires with soft background signs).
	x = 40.0
	while x < 2800.0:
		var w := rng.randf_range(90.0, 180.0)
		var h := rng.randf_range(140.0, 320.0)
		var b := ColorRect.new()
		b.position = Vector2(x, 720.0 - h)
		b.size = Vector2(w, h)
		b.color = Color(0.10, 0.08, 0.20, 0.78)
		skyline_mid.add_child(b)

		var sign_box := ColorRect.new()
		sign_box.position = Vector2(x + 16.0, 720.0 - h + 28.0)
		sign_box.size = Vector2(w - 32.0, 12.0)
		sign_box.color = Color(0.85, 0.22, 0.52, 0.28) if rng.randf() > 0.5 else Color(0.18, 0.75, 0.88, 0.28)
		skyline_mid.add_child(sign_box)
		x += w + rng.randf_range(55.0, 130.0)


func _on_slash_landed() -> void:
	_shake_amount = maxf(_shake_amount, 9.0)


func _on_drone_destroyed(world_pos: Vector2) -> void:
	_drones_destroyed += 1
	_update_drones_label()
	_shake_amount = maxf(_shake_amount, 12.0)
	AudioManager.play_sfx("drone_explode", 0.10)

	# Burst of neon sparks at drone explosion point.
	for _i in 18:
		var angle := randf() * TAU
		var spd := randf_range(120.0, 380.0)
		_sparks.append({
			"pos": world_pos,
			"vel": Vector2.from_angle(angle) * spd,
			"life": randf_range(0.22, 0.48),
			"color": Color(1.0, 0.85, 0.25) if randf() > 0.45 else Color(1.0, 0.22, 0.42),
		})


func _on_player_health_changed(current: int, max_hp: int) -> void:
	var bars := ""
	for i in max_hp:
		bars += "■ " if i < current else "□ "
	health_label.text = "HP  " + bars.strip_edges()
	if current < max_hp:
		_shake_amount = maxf(_shake_amount, 10.0)


func _on_player_died() -> void:
	_reset_stage()


func _reset_stage() -> void:
	player.position = SPAWN_POS
	player.velocity = Vector2.ZERO
	player.health = player.max_health
	_on_player_health_changed(player.health, player.max_health)
	_spawn_drones()
	_update_drones_label()


func _update_drones_label() -> void:
	drones_label.text = "DRONES  %d / %d" % [_drones_destroyed, _total_drones]


func _on_beacon_entered(body: Node2D) -> void:
	if _cleared:
		return
	if body is Player:
		_cleared = true
		stage_cleared.emit()


func _draw() -> void:
	# Draw bold comic-inked playable rooftops & high-contrast neon top edges.
	for entry in _platforms:
		var rect: Rect2 = entry[0]
		var trim: Color = entry[1]
		if rect.position.x < 0.0 or rect.position.x >= LEVEL_WIDTH:
			continue
		# Solid dark foreground silhouette + lighter top deck cap so jumpable ledges pop.
		draw_rect(rect, Color(0.04, 0.05, 0.10))
		var deck_h := minf(12.0, rect.size.y)
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, deck_h), trim * Color(0.28, 0.28, 0.28, 1.0))
		# Subtle comic structural grid lines on buildings.
		if rect.size.y > 60.0:
			var gx := rect.position.x + 40.0
			while gx < rect.end.x - 20.0:
				draw_line(Vector2(gx, rect.position.y + 16.0), Vector2(gx, rect.end.y), Color(0.14, 0.18, 0.30, 0.65), 2.0)
				gx += 64.0
		# Crisp black ink border + bright glowing neon top ledge & climbable side rails.
		draw_rect(rect, Color(0.01, 0.01, 0.03), false, 4.0)
		draw_line(rect.position, Vector2(rect.end.x, rect.position.y), trim, 5.0)
		draw_line(Vector2(rect.position.x, rect.position.y + 2.0), Vector2(rect.end.x, rect.position.y + 2.0), Color(1, 1, 1, 0.55), 1.5)
		if rect.size.y >= 180.0:
			# Highlight vertical faces on tall wall-jumpable structures.
			draw_line(rect.position, Vector2(rect.position.x, rect.end.y), trim * Color(1, 1, 1, 0.75), 3.0)
			draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.end.y), trim * Color(1, 1, 1, 0.75), 3.0)

	# Visual hint chevron inside the wall-jump chimney!
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	var arrow_color := Color(1.0, 0.85, 0.25, 0.45 + pulse * 0.35)
	for step in 3:
		var ay := 440.0 - step * 68.0
		draw_polyline(PackedVector2Array([
			Vector2(1755.0, ay + 14.0),
			Vector2(1775.0, ay),
			Vector2(1795.0, ay + 14.0),
		]), arrow_color, 3.5)

	# Glowing Extraction Beacon beam at the end of Stage 1.
	var bx := beacon_area.position.x
	var by := beacon_area.position.y
	var beam_w := 20.0 + sin(_time * 7.0) * 6.0
	draw_rect(Rect2(bx - beam_w * 1.8, 0.0, beam_w * 3.6, by + 60.0), Color(0.18, 0.98, 0.72, 0.14))
	draw_rect(Rect2(bx - beam_w * 0.6, 0.0, beam_w * 1.2, by + 60.0), Color(0.35, 1.0, 0.82, 0.52))
	draw_rect(Rect2(bx - 4.0, 0.0, 8.0, by + 60.0), Color(1.0, 1.0, 1.0, 0.85))
	draw_rect(Rect2(bx - 28.0, by + 44.0, 56.0, 16.0), Color(0.1, 0.14, 0.22))
	draw_rect(Rect2(bx - 28.0, by + 44.0, 56.0, 16.0), Color(0.22, 0.98, 0.65), false, 3.0)

	# Draw hit & explosion sparks.
	for sp in _sparks:
		draw_circle(sp["pos"], 4.5 * clampf(sp["life"] * 2.5, 0.2, 1.0), sp["color"])
