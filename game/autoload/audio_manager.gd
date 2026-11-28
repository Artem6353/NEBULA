extends Node
## Two ambience beds and one-shot cues; all audio is generated for this project.

signal caption_requested(caption_key: String)

const AUDIO_DIR := "res://assets/audio/"
const CAPTION_SFX := {
	"sfx_pulse": "hud.caption_pulse",
	"sfx_door": "hud.caption_door",
	"sfx_pickup": "hud.caption_pickup",
	"sfx_solve": "hud.caption_solved",
	"sfx_error": "hud.caption_error",
}

var _ambience: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _streams: Dictionary = {}
var _current_ambience := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Ambience"
	_ambience.volume_db = -6.0
	add_child(_ambience)
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_sfx_pool.append(player)
	apply_volumes()
	GameState.settings_changed.connect(apply_volumes)


func apply_volumes() -> void:
	_set_bus_volume("Master", float(GameState.settings.get("master", 0.9)))
	_set_bus_volume("Ambience", float(GameState.settings.get("ambience", 0.65)))
	_set_bus_volume("SFX", float(GameState.settings.get("sfx", 0.8)))
	_set_bus_volume("UI", float(GameState.settings.get("sfx", 0.8)))
	_set_bus_volume("Music", float(GameState.settings.get("music", 0.6)))


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(linear, 0.0001, 1.0)))


func _stream(sound: String) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound] as AudioStream
	var path := AUDIO_DIR + sound + ".wav"
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	_streams[sound] = stream
	return stream


func play_sfx(sound: String, bus: String = "SFX", pitch: float = 1.0) -> void:
	if _sfx_pool.is_empty():
		return
	var stream := _stream(sound)
	if stream == null:
		return
	var player := _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	player.stream = stream
	player.bus = bus
	player.pitch_scale = pitch
	player.play()
	if CAPTION_SFX.has(sound):
		caption_requested.emit(str(CAPTION_SFX[sound]))


func play_ambience(sound: String) -> void:
	if _ambience == null:
		return
	if sound == _current_ambience and _ambience.playing:
		return
	var stream := _stream(sound)
	if stream == null:
		return
	_current_ambience = sound
	_ambience.stream = stream
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	_ambience.play()


func stop_ambience() -> void:
	_current_ambience = ""
	if _ambience != null:
		_ambience.stop()


## Release active playbacks and stream references before the engine shuts down.
func shutdown() -> void:
	if _ambience != null:
		_ambience.stop()
		_ambience.stream = null
		_ambience.free()
		_ambience = null
	var players := _sfx_pool.duplicate()
	_sfx_pool.clear()
	for player: AudioStreamPlayer in players:
		if player != null:
			player.stop()
			player.stream = null
			player.free()
	_streams.clear()
	_current_ambience = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		shutdown()