extends "res://tests/ui/test_main_p30.gd"
## Root-only sequential Main test, including the real final save/stop/quit.

func poll_close_reply() -> void:
	# The inherited idle() runs Main again as soon as the worker finishes.
	# During shutdown that would quit before inspecting the close barrier.
	# Poll only; each subsequent _process is an explicit, observed close step.
	var deadline: int = Time.get_ticks_msec() + 15000
	while app._worker.is_busy():
		var reply: Dictionary = app._worker.poll()
		if not reply.is_empty(): app._receive(reply)
		if not app._worker.is_busy(): return
		if Time.get_ticks_msec() > deadline:
			check("close/worker-timeout", false); return
		await process_frame

func run() -> void:
	if not "--integration-test" in OS.get_cmdline_user_args(): quit(2); return
	var report_path: String = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app = MAIN.instantiate(); root.add_child(app); await settle(); app.set_process(false)
	app._save_dir = report_path.get_base_dir().path_join("user") + "/"
	DirAccess.make_dir_recursive_absolute(app._save_dir)
	app._records.configure(app._save_dir + "scores.json")
	screenshots = false; current_case = "close-drain"
	await begin_phase("flandre", 15)
	app._flush_interaction_input(true); await idle()
	app._interaction_layout_dirty = false
	var at: int = int(app._snapshot.timing.nowMs)
	var phase: String = str(app._snapshot.run.phaseId)
	app._submit({"kind":"interact", "atMs":at, "command":{"kind":"interaction_tick", "phaseId":phase}})
	# Closing arrives while authority is working, with more than one packet
	# already physically captured. No new input is accepted after the pause.
	app._pointer_samples.clear()
	for i: int in 130:
		app._pointer_samples.append({"atMs":at, "x":.01, "y":.01, "dragging":false, "dragToken":0})
	app._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check("close/real-notification-arms-pause-and-close", app._closing and app._pause.has("menu"))
	await poll_close_reply()
	app._last_tick_usec = Time.get_ticks_usec()
	app._process(0)
	check("close/captured-first-packet-submitted-before-stop", app._worker.is_busy())
	check("close/remaining-captured-points-retained", app._pointer_samples.size() == 67)
	await poll_close_reply()
	var packets: int = 1
	while not app._pointer_samples.is_empty() and packets < 6:
		app._last_tick_usec = Time.get_ticks_usec()
		app._process(0); packets += 1
		await poll_close_reply()
	check("close/all-captured-packets-and-leave-settled", packets == 4 and app._pointer_samples.is_empty() and not app._worker.is_busy())
	check("close/last-delimiter-clears-authoritative-pointer", app._save.state.cursorHazards.pointer == null)
	check("close/frozen-clock-not-charged-for-draining", int(app._snapshot.timing.nowMs) == at)
	check("close/no-rule-request-errors", requests_since(0).is_empty())
	# Retire test playback before the closing tree can cancel pending awaits.
	app._audio.stop_all(); await create_timer(.3).timeout
	# Execute the production final checkpoint and quit. Everything afterward
	# stays synchronous so the queued SceneTree quit cannot cancel assertions.
	app._last_tick_usec = Time.get_ticks_usec()
	app._process(0)
	check("close/worker-stopped-by-production-shutdown", app._worker._thread == null)
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(app._save_dir + "practice-save.json"))
	check("close/final-checkpoint-keeps-frozen-time-and-cleared-pointer", saved.get("core", {}).get("state", {}).get("timing", {}).get("nowMs") == at and saved.get("core", {}).get("state", {}).get("cursorHazards", {}).get("pointer", "missing") == null)
	var report: Dictionary = {"passed":failures.is_empty(), "checks":checks.size(), "failures":failures, "assertions":checks}
	FileAccess.open(report_path, FileAccess.WRITE).store_string(JSON.stringify(report, "  "))
	print("P305_SHUTDOWN ", JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
