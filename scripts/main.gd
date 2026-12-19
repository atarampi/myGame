extends Node2D

## PackedScene lets you instantiate reusable scenes (like coins or enemies) from code.
@export var coin_scene: PackedScene = preload("res://scenes/coin.tscn")

@onready var player: CharacterBody2D = $Player
@onready var score_label: Label = $HUD/ScoreLabel

var score: int = 0
const SPAWN_MARGIN := 60.0
const MIN_DISTANCE_FROM_PLAYER := 100.0


func _ready() -> void:
	_update_score_label()
	_spawn_coin()


func _spawn_coin() -> void:
	var coin := coin_scene.instantiate()
	coin.position = _pick_spawn_position()
	coin.collected.connect(_on_coin_collected)
	# call_deferred safely adds physics nodes after the current physics step finishes.
	add_child.call_deferred(coin)


func _pick_spawn_position() -> Vector2:
	var viewport_size := get_viewport_rect().size
	var pos := Vector2.ZERO
	for _attempt in 10:
		pos = Vector2(
			randf_range(SPAWN_MARGIN, viewport_size.x - SPAWN_MARGIN),
			randf_range(SPAWN_MARGIN + 20.0, viewport_size.y - SPAWN_MARGIN)
		)
		if pos.distance_to(player.position) >= MIN_DISTANCE_FROM_PLAYER:
			break
	return pos


func _on_coin_collected() -> void:
	score += 1
	_update_score_label()
	_spawn_coin()


func _update_score_label() -> void:
	score_label.text = "Score: %d" % score
