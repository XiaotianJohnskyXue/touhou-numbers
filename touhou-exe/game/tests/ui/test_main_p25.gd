extends "res://tests/ui/test_main_p24.gd"

func p25_windows()->void:
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await settle()
		for reduced:bool in [false,true]:
			current_case="p25-"+str(resolution.x)+("-reduced" if reduced else "-full")
			app._settings.reduced_motion=reduced
			app._view.show_route("battle",app._settings)
			await begin_phase("flandre",3)
			# Real unmodified battle waves; overlapping colours are not filtered.
			await step_ms(5400);await capture("outer-patterns-contracting")
			await step_ms(4200);await capture("patterns-through-center")
			await step_ms(3000);await capture("crossbars-and-peach")
			await begin_phase("flandre",5)
			await step_ms(2500)
			check(current_case+"/dense-maze-not-truncated",app._cursor_bullets.truncated_bullets==0 and app._cursor_bullets.visible_bullets>80)
			await capture("half-speed-double-density")
			app._on_navigation("battle",{"intent":"pause"});await idle()
			await capture("pause-page")
			app._pause.clear();app._view._pause_reasons.clear()
			app._on_navigation("battle",{"intent":"new_practice","enemyId":"yakumo","spellIndex":7,"practiceMode":"spell","difficulty":"normal"})
			await idle();await cinema();await settle()
			check(current_case+"/agent-arrival-starts",app._pause.has("agent_arrival") and app._view.agent_arrival_state().get("active",false))
			var clock:int=app._clock_ms
			await capture("agent-enemy-side")
			app._view.advance_agent_arrival(.32 if reduced else .5);await settle()
			await capture("agent-changing-sides")
			app._view.advance_agent_arrival(1.0);await settle()
			check(current_case+"/agent-no-clock-charge",app._clock_ms==clock and not app._pause.has("agent_arrival"))
			await capture("agent-reimu-centered")
			app._on_navigation("battle",{"intent":"pause"});await idle()
			app._on_pause_action("title");await idle();await settle()
			check(current_case+"/title-clean",not app._cursor_bullets.visible and not app._fx.visible and not app._hazards.visible and not app._pause_panel.visible)
	app._settings.reduced_motion=false

func p25_modal_return()->void:
	current_case="p25-dialogue-pause"
	await begin_phase("rumia",1)
	app._story.pending=["spell_intro_agent"];app._story.playing="";app._story.completed.erase("spell_intro_agent")
	app._play_next_scene();await settle()
	check("modal/dialogue-active",app._dialogue.visible)
	app._on_navigation("battle",{"intent":"pause"});app._on_pause_action("settings");await settle()
	check("modal/settings-no-dialogue-overlap",app._route=="settings" and not app._dialogue.visible)
	app._on_navigation("battle",{"intent":"pause_return"});await settle()
	check("modal/pause-restores-dialogue",app._dialogue.visible and app._pause_panel.visible)
	app._on_pause_action("title");await settle()
	check("modal/title-no-story-overlay",app._route=="title" and not app._dialogue.visible and not app._chapter.visible and not app._tutorial.visible)

func p25_backup()->void:
	var bytes:="P24 pre-P25 exact original bytes\n"
	var path:String=app._save_dir+"main-save.json"
	FileAccess.open(path,FileAccess.WRITE).store_string(bytes)
	var envelope:Dictionary={"core":{"contentFingerprint":"88a1008cdee6c69e1979986fbf139aed3be97d22008c331faca00c5f46c2e65e"}}
	check("backup/p24-written",app._backup_pre_p23_save(envelope,"main"))
	var target:String=app._save_dir+"main-save.pre-p25."+FileAccess.get_sha256(path)+".json"
	check("backup/p24-exact-bytes",FileAccess.get_file_as_string(target)==bytes)
	check("backup/p24-idempotent",app._backup_pre_p23_save(envelope,"main"))

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/main/");DirAccess.make_dir_recursive_absolute(out);screenshots=true
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	check("isolated-test-save",app._save_dir.contains("integration-test"))
	await p24_rules();await p24_flight();await p24_clock()
	await release_collision(false);await release_collision(true)
	await p25_windows();await p25_modal_return();await p25_backup()
	FileAccess.open("res://../verification/tests/support/main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"results":checks,"observations":observations,"screenshots":shots},"  "))
	print("P25_MAIN checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
