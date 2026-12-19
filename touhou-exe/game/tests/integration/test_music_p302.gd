extends SceneTree
const MainScene = preload("res://app/main.tscn")
var failures: Array = []
var checks: int = 0
var tracks: Array = []

func _initialize() -> void:
	call_deferred("run")

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func run() -> void:
	var app = MainScene.instantiate()
	root.add_child(app)
	await process_frame
	var audio = app._audio
	verify(audio._target_slot >= 0 and audio._music_ids[audio._target_slot] == "bgm_title", "Main opens with title BGM")
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/assets-manifest.json"))
	for id: String in ["bgm_title", "bgm_rumia", "bgm_cirno", "bgm_satori", "bgm_sakuya", "bgm_yakumo", "bgm_flandre"]:
		var entry: Dictionary = {}
		for item: Dictionary in catalog.assets:
			if item.id == id: entry = item
		audio.set_playback_paused(false)
		audio.play_music(id, 0)
		var slot: int = audio._target_slot
		verify(slot >= 0 and audio._music_ids[slot] == id, id + " selected")
		if slot < 0: continue
		var player: AudioStreamPlayer = audio._music[slot]
		verify(player.stream is AudioStreamOggVorbis, id + " OGG decoded by Godot")
		verify(absf(player.stream.get_length() - float(entry.durationSeconds)) < 0.05, id + " new full duration")
		verify(player.stream.loop and player.stream.loop_offset == 0, id + " complete-file repeat")
		verify(player.has_stream_playback(), id + " playback active")
		player.seek(player.stream.get_length() - 0.12)
		await create_timer(0.45).timeout
		verify(player.has_stream_playback() and player.get_playback_position() < 1.0, id + " repeats after outro")
		tracks.append({"id":id,"duration":player.stream.get_length(),"file":entry.file})
	var active: AudioStreamPlayer = audio._music[audio._target_slot]
	active.seek(12)
	audio.play_music("bgm_flandre", 250)
	verify(active.get_playback_position() > 11.5, "same track request does not restart intro")
	audio.set_playback_paused(true)
	verify(active.stream_paused, "music pauses")
	audio.set_playback_paused(false)
	verify(not active.stream_paused, "music resumes")
	audio.stop_all()
	app._worker.stop()
	# Let the audio mixer retire playback references before the SceneTree exits.
	await create_timer(.3).timeout
	app.queue_free()
	await process_frame
	var dest: String = OS.get_cmdline_user_args()[0]
	var f := FileAccess.open(dest, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":"TN-EXE-P0.30.2","checks":checks,"failures":failures,"tracks":tracks,"passed":failures.is_empty()}, "  "))
	f.close()
	print("MUSIC_P302: %d checks / %d failures" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
