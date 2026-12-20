extends Node

## Global AudioManager Autoload.
## Plays looping 8-bit chiptune music and pooled retro SFX from any scene.
## Press M anytime to toggle mute!

const MUSIC_TRACKS := {
	"cinema": {
		"path": "res://audio/music/cinema_theme.wav",
		"loop": true,
		"volume_db": -6.0,
	},
	"stage_1": {
		"path": "res://audio/music/stage_1_action.wav",
		"loop": true,
		"volume_db": -6.0,
	},
	"victory": {
		"path": "res://audio/music/victory_fanfare.wav",
		"loop": false,
		"volume_db": -5.0,
	},
}

const SFX_CLIPS := {
	"jump": {"path": "res://audio/sfx/jump.wav", "volume_db": -8.0},
	"slash": {"path": "res://audio/sfx/slash.wav", "volume_db": -6.0},
	"drone_explode": {"path": "res://audio/sfx/drone_explode.wav", "volume_db": -5.0},
	"hurt": {"path": "res://audio/sfx/hurt.wav", "volume_db": -6.0},
	"text_blip": {"path": "res://audio/sfx/text_blip.wav", "volume_db": -13.0},
	"panel_flash": {"path": "res://audio/sfx/panel_flash.wav", "volume_db": -6.0},
}

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _current_track: String = ""
var _muted: bool = false
var _loaded_sfx: Dictionary = {}


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)

	for _i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

	for key in SFX_CLIPS.keys():
		var path: String = SFX_CLIPS[key]["path"]
		if ResourceLoader.exists(path):
			_loaded_sfx[key] = load(path)


func _exit_tree() -> void:
	if is_instance_valid(_music_player):
		_music_player.stop()
		_music_player.stream = null
	for p in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_loaded_sfx.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		_muted = not _muted
		AudioServer.set_bus_mute(0, _muted)


func play_music(track_name: String) -> void:
	if track_name == _current_track and _music_player.playing:
		return
	if not MUSIC_TRACKS.has(track_name):
		return

	var info: Dictionary = MUSIC_TRACKS[track_name]
	var path: String = info["path"]
	if not ResourceLoader.exists(path):
		return

	var stream: AudioStream = load(path)
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream.duplicate()
		if info.get("loop", true):
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		stream = wav

	_current_track = track_name
	_music_player.stream = stream
	_music_player.volume_db = info.get("volume_db", -6.0)
	_music_player.play()


func stop_music() -> void:
	_current_track = ""
	_music_player.stop()


func play_sfx(sfx_name: String, pitch_jitter: float = 0.0) -> void:
	if not _loaded_sfx.has(sfx_name):
		return
	var player := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	player.stream = _loaded_sfx[sfx_name]
	player.volume_db = SFX_CLIPS[sfx_name].get("volume_db", -6.0)
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()
