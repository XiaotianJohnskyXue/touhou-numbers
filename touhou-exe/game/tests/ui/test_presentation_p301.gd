extends "res://tests/ui/test_main_p30.gd"

func queue_feedback()->void:
	current_case="presentation-queue"
	await begin_phase("rumia",3)
	var formula:Dictionary=select_legal_one(true)
	check("queue/first-legal-formula",not formula.is_empty())
	if formula.is_empty():return
	app._on_command({"kind":"submit_operation","action":formula});await idle();await cinema()
	formula=select_legal_one(true)
	check("queue/second-legal-formula",not formula.is_empty())
	if formula.is_empty():return
	app._on_command({"kind":"submit_operation","action":formula});await idle();await cinema()
	var lines:Control=app._fx._intent_lines
	check("queue/real-core-queued",app._snapshot.queuedOperation is Dictionary)
	check("queue/queued-beam-visible",lines.debug_visual_state().paths.size()==1)
	var mark:int=app.trace.size()
	app._on_command({"kind":"cancel_queue"});await idle();await cinema()
	check("queue/real-cancel-event",not events_since(mark,"queueCancelled").is_empty())
	check("queue/core-empty",app._snapshot.queuedOperation==null)
	check("queue/old-path-dissolves-after-null",lines.debug_visual_state().cancelPaths==1)
	check("hud/no-instruction-strip",app._view._notice.text.is_empty() and app._view._notice.modulate.a==0)
	check("hud/no-normal-event-toast",app._view._status.text.is_empty())
	check("history/retains-public-events",not app._view.battle_log_text().is_empty())
	app._on_navigation("battle",{"intent":"pause"});await settle()
	var age:float=lines.debug_visual_state().cancelAge
	await create_timer(.15).timeout
	check("queue/pause-freezes-dissolve",is_equal_approx(lines.debug_visual_state().cancelAge,age))
	app._on_pause_action("resume");await settle()
	var box:Rect2=app._view._board.get_global_rect()
	app._view.show_feedback("不能整除");await settle()
	check("error/visible-reason",app._view._status.text.contains("不能整除"))
	check("error/stable-board",app._view._board.get_global_rect()==box)
	app._on_navigation("title",{});await settle()
	check("queue/title-clears-fragments",lines.debug_visual_state().cancelPaths==0)
	check("session/no-request-errors",requests_since(mark).is_empty())

func audio_contract()->void:
	var sound:Variant=app._catalog.resolve_asset("sfx_life_lost")
	check("audio/new-short-cue-loaded",sound is AudioStream and sound.get_length()>=.47 and sound.get_length()<=.50)
	# The actual event dispatcher, not a duplicated sound lookup table.
	await begin_phase("rumia",3)
	var serial:int=app._audio._sequence
	app._present_event({"id":"p301-sound-fate","kind":"fateHit","atMs":0,"details":{"effect":"coin-life-loss"},"snapshot":app._snapshot})
	check("audio/no-double-impact-on-fate-hit",app._audio._sequence==serial)
	app._present_event({"id":"p301-sound-life","kind":"lifeLost","atMs":0,"details":{"unitId":"cursor"},"snapshot":app._snapshot})
	check("audio/life-lost-plays-once",app._audio._sequence==serial+1)
	app._on_navigation("title",{});await settle()

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	root.borderless=true;root.position=Vector2i.ZERO;root.size=Vector2i(1920,1080);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await queue_feedback();await audio_contract()
	FileAccess.open("res://../verification/tests/support/presentation.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"observations":observations},"  "))
	print("P301_PRESENTATION checks=",checks.size()," failures=",failures.size())
	# Audio playback is retired on the mixer thread; uncapped headless frames are not a fence.
	app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout
	app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
