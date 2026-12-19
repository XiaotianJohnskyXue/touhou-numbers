class_name TnAudio
extends Node
## Presentation-only audio. Root owns resource resolution, buses and event dispatch.
## Add to the SceneTree before calling play_*(). No asset paths are guessed here.

const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"SFX"
const UI_BUS: StringName = &"UI"
const ALLOWED_BUSES: Array[StringName] = [&"Master", MUSIC_BUS, SFX_BUS, UI_BUS]
const SFX_VOICES: int = 16
const UI_VOICES: int = 4
const SILENT_DB: float = -80.0
const SFX_STREAM_CACHE_LIMIT: int = 32

var _resolver: Callable = Callable()
var _warned: Dictionary = {}
var _music: Array[AudioStreamPlayer] = []
var _music_ids: Array[String] = ["", ""]
var _levels: Array[float] = [0.0, 0.0]
var _fade_from: Array[float] = [0.0, 0.0]
var _fade_to: Array[float] = [0.0, 0.0]
var _fade_duration: float = 0.0
var _fade_elapsed: float = 0.0
var _target_slot: int = -1
var _sfx: Array[AudioStreamPlayer] = []
var _ui: Array[AudioStreamPlayer] = []
var _sfx_sequence: Array[int] = []
var _ui_sequence: Array[int] = []
var _sequence: int = 0
var _manual_paused: bool = false
var _effective_paused: bool = false
var _last_tick_usec: int = 0
var _prepared_sfx: Dictionary = {}


func _init() -> void:
	# UI remains usable in a paused settings/menu scene.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_create_players()
	_last_tick_usec = Time.get_ticks_usec()
	_sync_pause()


func _process(_delta: float) -> void:
	var now_usec: int = Time.get_ticks_usec()
	var elapsed: float = float(now_usec - _last_tick_usec) / 1_000_000.0
	_last_tick_usec = now_usec
	var was_paused: bool = _effective_paused
	_sync_pause()
	# A paused/resumed frame never contributes its elapsed wall time to the fade.
	if was_paused or _effective_paused or _fade_duration <= 0.0:
		return
	_fade_elapsed = minf(_fade_elapsed + maxf(elapsed, 0.0), _fade_duration)
	var weight: float = _fade_elapsed / _fade_duration
	for slot: int in range(2):
		_levels[slot] = lerpf(_fade_from[slot], _fade_to[slot], weight)
		_apply_level(slot)
	if weight >= 1.0:
		_finish_fade()


func bind_assets(resolver: Callable) -> void:
	_resolver = resolver
	_prepared_sfx.clear()
	# Rebinding permits a formerly missing ID to resolve on the next request.
	# Missing-ID diagnostics remain once per component lifetime.


func play_music(id: String, fade_ms: int = 500) -> void:
	if not _require_tree():
		return
	_create_players()
	_sync_pause()
	if id.is_empty():
		_begin_fade(-1, fade_ms)
		return
	if not _has_bus(MUSIC_BUS):
		_begin_fade(-1, fade_ms)
		return
	# Calling the same ID while it is active must not restart its loop/position.
	if _target_slot >= 0 and _music_ids[_target_slot] == id:
		if _music[_target_slot].has_stream_playback():
			return
	var stream: AudioStream = _resolve_audio(id)
	if stream == null:
		_begin_fade(-1, fade_ms)
		return
	var slot: int = _find_existing_music(id)
	if slot < 0:
		slot = _choose_music_slot()
		_music[slot].stop()
		_music[slot].stream = _prepare_stream(stream, true)
		_music[slot].bus = MUSIC_BUS
		_music_ids[slot] = id
		_levels[slot] = 0.0
		_apply_level(slot)
		_music[slot].play()
		_music[slot].stream_paused = _effective_paused
	_begin_fade(slot, fade_ms)


func play_sfx(id: String) -> void:
	if not _require_tree() or id.is_empty():
		return
	_create_players()
	_sync_pause()
	var is_ui: bool = id.begins_with("sfx_ui_") or id == "sfx_invalid"
	# Game sounds requested during a pause are discarded, never queued for resume.
	if _effective_paused and not is_ui:
		return
	var bus: StringName = UI_BUS if is_ui else SFX_BUS
	if not _has_bus(bus):
		return
	var stream: AudioStream = _resolve_audio(id)
	if stream == null:
		return
	var pool: Array[AudioStreamPlayer] = _ui if is_ui else _sfx
	var ages: Array[int] = _ui_sequence if is_ui else _sfx_sequence
	var slot: int = _choose_sfx_slot(pool, ages)
	_sequence += 1
	ages[slot] = _sequence
	pool[slot].stop()
	pool[slot].stream = _prepare_stream(stream, false)
	pool[slot].bus = bus
	pool[slot].volume_db = 0.0
	pool[slot].play()
	pool[slot].stream_paused = false


func set_bus_volume(bus: String, db: float) -> void:
	var bus_name: StringName = StringName(bus)
	if not ALLOWED_BUSES.has(bus_name):
		_warn_once("bus-name:" + bus, "Rejected unknown audio bus: " + bus)
		return
	if not is_finite(db):
		_warn_once("volume:" + bus, "Rejected non-finite volume for bus: " + bus)
		return
	if not _has_bus(bus_name):
		return
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus_name), clampf(db, -80.0, 6.0))


func set_playback_paused(paused: bool) -> void:
	## Optional local helper, not a rules clock or pause-reason registry.
	## Root supplies the aggregate pause decision. UI remains audible.
	_manual_paused = paused
	_last_tick_usec = Time.get_ticks_usec()
	_sync_pause()


func stop_all() -> void:
	## Optional teardown helper. It does not modify bus settings or the resolver.
	_fade_duration = 0.0
	_prepared_sfx.clear()
	_target_slot = -1
	for slot: int in range(_music.size()):
		_music[slot].stop()
		_music[slot].stream = null
		_music_ids[slot] = ""
		_levels[slot] = 0.0
	for player: AudioStreamPlayer in _sfx:
		player.stop()
	for player: AudioStreamPlayer in _ui:
		player.stop()


func _create_players() -> void:
	if not _music.is_empty():
		return
	for slot: int in range(2):
		var player: AudioStreamPlayer = _new_player("Music%d" % slot, false)
		player.volume_db = SILENT_DB
		_music.append(player)
	for voice: int in range(SFX_VOICES):
		_sfx.append(_new_player("SFX%d" % voice, false))
		_sfx_sequence.append(0)
	for voice: int in range(UI_VOICES):
		_ui.append(_new_player("UI%d" % voice, true))
		_ui_sequence.append(0)


func _new_player(node_name: String, is_ui: bool) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = node_name
	player.process_mode = Node.PROCESS_MODE_ALWAYS if is_ui else Node.PROCESS_MODE_PAUSABLE
	player.max_polyphony = 1
	add_child(player)
	return player


func _resolve_audio(id: String) -> AudioStream:
	if not _resolver.is_valid():
		_warn_once("resolver", "Audio resolver is not bound; requested: " + id)
		return null
	var resource: Variant = _resolver.call(id)
	if not resource is AudioStream:
		_warn_once("asset:" + id, "Missing or non-AudioStream asset: " + id)
		return null
	return resource as AudioStream


func _prepare_stream(stream: AudioStream, is_music: bool) -> AudioStream:
	# Stream resources are immutable after binding. Share a prepared SFX resource;
	# each voice still creates its own independent playback state. Music is not cached.
	if not is_music and _prepared_sfx.has(stream):
		return _prepared_sfx[stream]
	# Duplicate before setting playback flags: Root may cache this Resource.
	var playable: AudioStream = stream.duplicate() as AudioStream
	if playable is AudioStreamOggVorbis:
		var vorbis: AudioStreamOggVorbis = playable as AudioStreamOggVorbis
		vorbis.loop = is_music
		# The delivered P0 tracks explicitly loop over the entire file, from frame 0.
		vorbis.loop_offset = 0.0
		if is_music:
			vorbis.beat_count = 0
	elif playable is AudioStreamWAV and not is_music:
		var wav: AudioStreamWAV = playable as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	if not is_music:
		if _prepared_sfx.size() >= SFX_STREAM_CACHE_LIMIT:
			_prepared_sfx.erase(_prepared_sfx.keys()[0])
		_prepared_sfx[stream] = playable
	return playable


func _find_existing_music(id: String) -> int:
	for slot: int in range(2):
		if _music_ids[slot] == id and _music[slot].has_stream_playback():
			return slot
	return -1


func _choose_music_slot() -> int:
	for slot: int in range(2):
		if not _music[slot].has_stream_playback():
			return slot
	# On an A->B->C interruption keep the louder voice and reuse the quieter one.
	return 0 if _levels[0] <= _levels[1] else 1


func _begin_fade(target_slot: int, fade_ms: int) -> void:
	_target_slot = target_slot
	_fade_elapsed = 0.0
	_fade_duration = float(maxi(fade_ms, 0)) / 1000.0
	_last_tick_usec = Time.get_ticks_usec()
	for slot: int in range(2):
		_fade_from[slot] = _levels[slot]
		_fade_to[slot] = 1.0 if slot == target_slot else 0.0
	if _fade_duration <= 0.0:
		_finish_fade()


func _finish_fade() -> void:
	_fade_duration = 0.0
	for slot: int in range(2):
		_levels[slot] = _fade_to[slot]
		_apply_level(slot)
		if _fade_to[slot] <= 0.0:
			_music[slot].stop()
			_music[slot].stream = null
			_music_ids[slot] = ""


func _apply_level(slot: int) -> void:
	_music[slot].volume_db = linear_to_db(_levels[slot]) if _levels[slot] > 0.0001 else SILENT_DB


func _choose_sfx_slot(pool: Array[AudioStreamPlayer], ages: Array[int]) -> int:
	var oldest: int = 0
	for slot: int in range(pool.size()):
		if not pool[slot].has_stream_playback():
			return slot
		if ages[slot] < ages[oldest]:
			oldest = slot
	return oldest


func _sync_pause() -> void:
	var paused := _manual_paused or (is_inside_tree() and get_tree().paused)
	if paused == _effective_paused:
		return
	_effective_paused = paused
	for player: AudioStreamPlayer in _music:
		player.stream_paused = _effective_paused
	for player: AudioStreamPlayer in _sfx:
		player.stream_paused = _effective_paused


func _has_bus(bus: StringName) -> bool:
	if AudioServer.get_bus_index(bus) >= 0:
		return true
	_warn_once("bus:" + String(bus), "Root has not registered audio bus: " + String(bus))
	return false


func _require_tree() -> bool:
	if is_inside_tree():
		return true
	_warn_once("tree", "Add TnAudio to the SceneTree before requesting playback.")
	return false


func _warn_once(key: String, message: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning("TnAudio: " + message)
