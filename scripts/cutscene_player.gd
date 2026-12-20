extends Control

## Reusable Ninja Gaiden-style comic-book cinema player.
## Pass an Array of beat dictionaries to play_sequence(beats), and listen for `finished`.
##
## Each beat supports:
##   layers: Array[Dictionary] -> multi-layer PNG parallax! Each item has:
##                                { "path": "res://...", "from": Vector2, "to": Vector2 }
##   panel_id: String          -> procedural comic illustration ID (see comic_panel_art.gd)
##   image_path: String        -> optional single "res://..." Texture2D
##   speaker: String           -> name badge (empty string hides the badge)
##   speaker_color: Color      -> accent color for the badge & border
##   text: String              -> dialogue / caption text revealed typewriter-style
##   pan_from / pan_to: Vector2 -> camera pan when using panel_id or single image_path
##   flash: bool               -> dramatic white impact flash on beat entry
##   shake: float              -> camera shake intensity on beat entry

signal finished

@onready var panel_viewport: Control = $StageFrame/PanelMask
@onready var panel_art: Control = $StageFrame/PanelMask/PanelArt
@onready var panel_texture: TextureRect = $StageFrame/PanelMask/PanelTexture
@onready var parallax_layers: Control = $StageFrame/PanelMask/ParallaxLayers
@onready var frame_border: Panel = $StageFrame/FrameBorder
@onready var speaker_badge: PanelContainer = $DialogueBox/Margin/VBox/SpeakerBadge
@onready var speaker_label: Label = $DialogueBox/Margin/VBox/SpeakerBadge/SpeakerLabel
@onready var dialogue_label: Label = $DialogueBox/Margin/VBox/DialogueLabel
@onready var prompt_label: Label = $DialogueBox/Margin/VBox/PromptLabel
@onready var flash_overlay: ColorRect = $FlashOverlay

var _beats: Array[Dictionary] = []
var _index: int = 0
var _typing: bool = false
var _type_progress: float = 0.0
var _last_visible_chars: int = 0
var _chars_per_second: float = 48.0
var _shake_amount: float = 0.0
var _base_frame_pos: Vector2 = Vector2.ZERO
var _pan_tween: Tween


func _ready() -> void:
	_base_frame_pos = $StageFrame.position


func play_sequence(beats: Array[Dictionary]) -> void:
	_beats = beats
	_index = 0
	if _beats.is_empty():
		finished.emit()
		return
	_show_beat(0)


func _process(delta: float) -> void:
	# Typewriter text reveal with subtle retro dialogue blips.
	if _typing:
		_type_progress += _chars_per_second * delta
		var total := dialogue_label.text.length()
		var new_visible := mini(int(_type_progress), total)
		if new_visible > _last_visible_chars:
			if new_visible % 3 == 0 and dialogue_label.text[new_visible - 1] != " ":
				AudioManager.play_sfx("text_blip", 0.06)
			_last_visible_chars = new_visible
		dialogue_label.visible_characters = new_visible
		if dialogue_label.visible_characters >= total:
			_typing = false
			prompt_label.visible = true

	# Dramatic screen shake decay.
	if _shake_amount > 0.2:
		_shake_amount = lerpf(_shake_amount, 0.0, 10.0 * delta)
		$StageFrame.position = _base_frame_pos + Vector2(
			randf_range(-_shake_amount, _shake_amount),
			randf_range(-_shake_amount, _shake_amount)
		)
	else:
		$StageFrame.position = _base_frame_pos


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("skip_cutscene"):
		get_viewport().set_input_as_handled()
		finished.emit()
		return

	if event.is_action_pressed("advance") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		if _typing:
			# Finish typing the current line immediately.
			_typing = false
			dialogue_label.visible_characters = -1
			prompt_label.visible = true
		else:
			_index += 1
			if _index >= _beats.size():
				finished.emit()
			else:
				_show_beat(_index)


func _show_beat(idx: int) -> void:
	var beat: Dictionary = _beats[idx]

	# Clear any running pan tween & previous parallax layers.
	if _pan_tween and _pan_tween.is_running():
		_pan_tween.kill()
	for child in parallax_layers.get_children():
		child.queue_free()

	# Mode 1: Multi-layer PNG parallax ("layers" array, back-to-front).
	var layers: Array = beat.get("layers", [])
	var image_path: String = beat.get("image_path", "")
	if not layers.is_empty():
		panel_art.visible = false
		panel_texture.visible = false
		parallax_layers.visible = true

		_pan_tween = create_tween().set_parallel(true)
		var duration: float = beat.get("pan_duration", 5.5)
		for layer_spec in layers:
			var path: String = layer_spec.get("path", "")
			if path.is_empty() or not ResourceLoader.exists(path):
				continue
			var tex_rect := TextureRect.new()
			tex_rect.texture = load(path)
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tex_rect.size = Vector2(1320.0, 520.0)
			tex_rect.position = layer_spec.get("from", Vector2.ZERO)
			parallax_layers.add_child(tex_rect)

			var to_pos: Vector2 = layer_spec.get("to", Vector2.ZERO)
			_pan_tween.tween_property(tex_rect, "position", to_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Mode 2: Single Texture2D illustration.
	elif not image_path.is_empty() and ResourceLoader.exists(image_path):
		parallax_layers.visible = false
		panel_texture.texture = load(image_path)
		panel_texture.visible = true
		panel_art.visible = false
		_start_single_pan(panel_texture, beat)
	# Mode 3: Procedural comic art fallback.
	else:
		parallax_layers.visible = false
		panel_texture.visible = false
		panel_art.visible = true
		panel_art.set_panel(beat.get("panel_id", "city_skyline"))
		_start_single_pan(panel_art, beat)

	# Speaker badge.
	var speaker: String = beat.get("speaker", "")
	var accent: Color = beat.get("speaker_color", Color(0.18, 0.92, 1.0))
	if speaker.is_empty():
		speaker_badge.visible = false
	else:
		speaker_badge.visible = true
		speaker_label.text = speaker
		speaker_label.add_theme_color_override("font_color", accent)

	# Dialogue typewriter reset.
	dialogue_label.text = beat.get("text", "")
	dialogue_label.visible_characters = 0
	_type_progress = 0.0
	_last_visible_chars = 0
	_typing = true
	prompt_label.visible = false

	# Dramatic flash & shake.
	if beat.get("flash", false):
		AudioManager.play_sfx("panel_flash")
		flash_overlay.color = Color(1, 1, 1, 0.9)
		var flash_tween := create_tween()
		flash_tween.tween_property(flash_overlay, "color:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)

	_shake_amount = beat.get("shake", 0.0)


func _start_single_pan(target_node: Control, beat: Dictionary) -> void:
	var pan_from: Vector2 = beat.get("pan_from", Vector2(-30, -15))
	var pan_to: Vector2 = beat.get("pan_to", Vector2(0, 0))
	var duration: float = beat.get("pan_duration", 4.5)
	target_node.position = pan_from
	_pan_tween = create_tween()
	_pan_tween.tween_property(target_node, "position", pan_to, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
