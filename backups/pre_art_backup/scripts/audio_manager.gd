extends Node

const SFX_DIR := "res://assets/sfx/"
const SFX_NAMES: Array[String] = ["jump", "land", "switch", "death", "ui_click", "stage_win"]
const POOL_SIZE := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var selected_stage_index: int = 0


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	for sfx_name in SFX_NAMES:
		var path := SFX_DIR + sfx_name + ".wav"
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStream:
				_streams[sfx_name] = stream


func play_sfx(sfx_name: String, volume_db: float = 0.0) -> void:
	if not _streams.has(sfx_name):
		return
	var stream: AudioStream = _streams[sfx_name]
	if stream == null or _players.is_empty():
		return

	var player := _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(0.92, 1.08)
	player.play()
