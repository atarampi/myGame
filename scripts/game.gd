extends Node

## Top-level game director.
## Connects the Ninja Gaiden-style comic cinema sequences and playable stages:
##   Intro Cinema -> Stage 1 (Neon Rooftops) -> Outro Cinema -> Replay

@export var cutscene_scene: PackedScene = preload("res://scenes/cutscene_player.tscn")
@export var level_1_scene: PackedScene = preload("res://scenes/level_1.tscn")

@onready var stage_holder: Node = $StageHolder
@onready var ui_layer: CanvasLayer = $UILayer
@onready var fade_rect: ColorRect = $FadeLayer/FadeRect

var _current_node: Node = null


func _ready() -> void:
	_play_intro_cutscene()


func _play_intro_cutscene() -> void:
	AudioManager.play_music("cinema")
	var beats: Array[Dictionary] = [
		{
			# Multi-layer PNG parallax example! Back layer moves slowest, foreground moves fastest.
			"layers": [
				{
					"path": "res://art/parallax_demo/layer_1_sky.png",
					"from": Vector2(-18, -14),
					"to": Vector2(0, -10),
				},
				{
					"path": "res://art/parallax_demo/layer_2_city_mid.png",
					"from": Vector2(-75, -36),
					"to": Vector2(-10, -28),
				},
				{
					"path": "res://art/parallax_demo/layer_3_kai_fg.png",
					"from": Vector2(-160, -56),
					"to": Vector2(-20, -48),
				},
			],
			"pan_duration": 6.0,
			"speaker": "SECTOR 9 // 02:14 AM",
			"speaker_color": Color(1.0, 0.85, 0.25),
			"text": "Rain washes the neon skyline of Neo-Kyoto. Above the clouds, Helios Corp's orbital spire locks down the entire transit grid.",
			"flash": false,
			"shake": 0.0,
		},
		{
			"panel_id": "hero_closeup",
			"speaker": "KAI",
			"speaker_color": Color(0.18, 0.95, 1.0),
			"text": "They erased the resistance feed ten minutes ago. If I can reach the rooftop extraction beacon, I can broadcast the truth myself.",
			"pan_from": Vector2(0, -16),
			"pan_to": Vector2(-36, -6),
			"flash": true,
			"shake": 6.0,
		},
		{
			"panel_id": "drone_alert",
			"speaker": "HELIOS SECURITY AI",
			"speaker_color": Color(1.0, 0.25, 0.36),
			"text": "INTRUDER SIGNATURE DETECTED ON ROOFTOP CORRIDOR. DEPLOYING INTERCEPTOR DRONES. LETHAL FORCE AUTHORIZED.",
			"pan_from": Vector2(-24, -22),
			"pan_to": Vector2(-8, 0),
			"flash": true,
			"shake": 14.0,
		},
		{
			"panel_id": "act_title",
			"speaker": "",
			"text": "Cut through the Helios patrol, scale the neon shafts, and reach the Extraction Beacon.",
			"pan_from": Vector2(0, 0),
			"pan_to": Vector2(0, 0),
			"flash": true,
			"shake": 10.0,
		},
	]
	_run_cutscene(beats, _start_level_1)


func _play_outro_cutscene() -> void:
	AudioManager.play_music("victory")
	var beats: Array[Dictionary] = [
		{
			"panel_id": "outro_escape",
			"speaker": "KAI",
			"speaker_color": Color(0.22, 0.98, 0.65),
			"text": "Beacon unlocked. The encrypted signal is punching straight through Helios's firewall... the whole city is going to see this.",
			"pan_from": Vector2(-24, -18),
			"pan_to": Vector2(0, 0),
			"flash": true,
			"shake": 8.0,
		},
		{
			"panel_id": "act_complete",
			"speaker": "",
			"text": "End of Vertical Slice! Press SPACE or ENTER to replay from the intro cinema.",
			"pan_from": Vector2(0, 0),
			"pan_to": Vector2(0, 0),
			"flash": true,
			"shake": 6.0,
		},
	]
	_run_cutscene(beats, _play_intro_cutscene)


func _run_cutscene(beats: Array[Dictionary], on_complete: Callable) -> void:
	await _fade_to(1.0, 0.22)
	_clear_current()

	var cutscene := cutscene_scene.instantiate()
	ui_layer.add_child(cutscene)
	_current_node = cutscene
	cutscene.play_sequence(beats)
	cutscene.finished.connect(on_complete, CONNECT_ONE_SHOT)

	await _fade_to(0.0, 0.28)


func _start_level_1() -> void:
	await _fade_to(1.0, 0.22)
	_clear_current()
	AudioManager.play_music("stage_1")

	var level := level_1_scene.instantiate()
	stage_holder.add_child(level)
	_current_node = level
	level.stage_cleared.connect(_play_outro_cutscene, CONNECT_ONE_SHOT)

	await _fade_to(0.0, 0.28)


func _clear_current() -> void:
	if is_instance_valid(_current_node):
		_current_node.queue_free()
		_current_node = null


func _fade_to(target_alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", target_alpha, duration)
	await tween.finished
