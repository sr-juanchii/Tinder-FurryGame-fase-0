# ============================================================
# audio_manager.gd
# Gestión centralizada de música, SFX y voces.
# Responsabilidad ÚNICA: Reproducir audio con fades y pools.
# NO decide qué audio reproducir. Solo lo ejecuta.
# Se implementa en: FASE 11
# ============================================================
extends Node

var _music_player: AudioStreamPlayer


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)

	EventBus.music_play_requested.connect(_on_music_play_requested)
	EventBus.music_stop_requested.connect(_on_music_stop_requested)


func _on_music_play_requested(track_id: String) -> void:
	var track_path := Constants.AUDIO_MUSIC_PATH + track_id
	if not ResourceLoader.exists(track_path):
		push_warning("[AudioManager] Music track not found: %s" % track_path)
		return

	var stream := load(track_path) as AudioStream
	if stream == null:
		push_warning("[AudioManager] Failed loading music track: %s" % track_path)
		return

	if _music_player.playing and _music_player.stream == stream:
		return

	_music_player.stop()
	_music_player.stream = stream
	_music_player.volume_db = linear_to_db(clampf(Constants.DEFAULT_MUSIC_VOLUME, 0.001, 1.0))
	_music_player.play()


func _on_music_stop_requested() -> void:
	if _music_player.playing:
		_music_player.stop()
