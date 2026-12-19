extends "res://tests/ui/test_main_p23.gd"
const E24=preload("res://core/tn_engine.gd")

func p24_rules()->void:
	current_case="p24-rules"
	await begin_phase("sakuya",7)
	check("medicine/opening-ten",app._snapshot.spell.potions.bottles.size()==10 and app._save.state.hazards.volleyId==1)
	await capture("medicine-opening")
	var start:int=app.trace.size()
	await step_ms(12000)
	check("medicine/one-volley-only",app._save.state.hazards.volleyId==1 and not app.trace.slice(start).any(func(x:Dictionary)->bool:return x.get("kind")=="event" and x.get("data",{}).get("kind")=="potionVolley"))
	await begin_phase("sakuya",5)
	var payload:Dictionary=app._save.duplicate(true)
	payload.state.hazards.cutBlockedUntilMs=payload.state.timing.nowMs+16667
	app._submit({"kind":"import_save","payload":payload,"campaign":"main","storyLedger":app._story.export_ledger(),"presentationLedger":app._presentation_ledger});await idle();await cinema();app._set_pause("menu",false)
	var hands:Array=app._snapshot.playerUnits.duplicate(true)
	check("gentle/blocked-import",app._save.state.hazards.cutBlockedUntilMs>app._clock_ms)
	await capture("gentle-blocked")
	app._on_command({"kind":"bomb"});await idle();await cinema()
	check("gentle/bomb-clears",app._save.state.hazards.cutBlockedUntilMs<=app._clock_ms and app._snapshot.run.bombs==2)
	check("gentle/bomb-no-seal",app._snapshot.playerUnits==hands)
	await capture("gentle-bomb-cleared")

func p24_flight()->void:
	current_case="p24-flight"
	await begin_phase("flandre",1)
	var before:Dictionary=app._view.flandre_motion_state()
	check("flight/four-moving",before.active and before.positions.size()==4 and app._snapshot.spell.blockedSources.is_empty())
	var nodes:Array=[]
	for unit:Control in app._view._flandre_units:nodes.append(unit.get_instance_id())
	await capture("four-opening")
	app._clock_ms+=16667;app._tick_battle_visuals(3.0)
	var after:Dictionary=app._view.flandre_motion_state()
	check("flight/main-clock-moves",before.positions!=after.positions)
	check("flight/no-layout-rebuild",before.layoutBuilds==after.layoutBuilds)
	var same:Array=[]
	for unit:Control in app._view._flandre_units:same.append(unit.get_instance_id())
	check("flight/reuse-four-nodes",nodes==same)
	await capture("four-moving")
	var chosen:Dictionary={}
	for key:String in app._previews:
		var ids:=key.split("|")
		if ids.size()==3 and ids[0].begins_with("e-") and ids[1].begins_with("p-") and app._previews[key].get("legal",false):
			chosen={"type":"operate","source":ids[0],"target":ids[1],"op":ids[2]};break
	check("flight/moving-source-legal",not chosen.is_empty())
	if not chosen.is_empty():
		if DisplayServer.get_name()!="headless":root.grab_focus();await settle()
		check("flight/focused-before-drag",DisplayServer.get_name()=="headless" or root.has_focus())
		var operations:int=app._save.state.battle.playerOperations
		var source:Vector2=center(app._view._hand_buttons[chosen.source]);var gate:Vector2=center(app._view._op_buttons[chosen.op]);var target:Vector2=center(app._view._hand_buttons[chosen.target])
		packet(source,"down");await process_frame;packet(source+Vector2(14,0));await process_frame
		app._clock_ms+=300;app._tick_battle_visuals(.054);packet(gate);await process_frame;packet(target);packet(target,"up");await idle();await cinema()
		check("flight/real-drag-submits",app._save.state.battle.playerOperations>operations or app._snapshot.queuedOperation is Dictionary)
	await begin_phase("flandre",5)
	check("flight/exit-restores",not app._view.flandre_motion_state().active and app._view._flandre_units.is_empty())

func p24_visuals()->void:
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await settle()
		for reduced:bool in [false,true]:
			current_case="p24-"+str(resolution.x)+("-reduced" if reduced else "-full")
			app._settings.reduced_motion=reduced
			await begin_phase("flandre",1);app._clock_ms+=27778;app._tick_battle_visuals(5);await capture("four-flight")
			await begin_phase("flandre",3,"easy")
			await step_ms(13000);await capture("four-colored-formations")
			await begin_phase("flandre",5)
			await step_ms(2500);await capture("maze")
	app._settings.reduced_motion=false

func p24_clock()->void:
	current_case="p24-clock"
	await begin_phase("flandre",5)
	app._flush_interaction_input(true);await idle()
	app._clock_ms=1000
	var result_clock:int=app._snapshot.timing.nowMs
	app._submit({"kind":"interact","atMs":result_clock,"command":{"kind":"interaction_tick","phaseId":"flandre-maze"}})
	await idle()
	check("clock/quiet-reply-never-rewinds",app._clock_ms==1000)
	app._snapshot.timing.nextRuleEventAtMs=1050
	app._advance_visual_clock(180000,true)
	check("clock/light-interpolation-stops-at-rule",app._clock_ms==1050)
	await begin_phase("flandre",5)

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/main/");DirAccess.make_dir_recursive_absolute(out);screenshots=true
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	check("isolated-test-save",app._save_dir.contains("integration-test"))
	await p24_rules();await p24_flight();await p24_clock()
	await release_collision(false);await release_collision(true)
	await p24_visuals()
	FileAccess.open("res://../verification/tests/support/main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"results":checks,"observations":observations,"screenshots":shots},"  "))
	print("P24_MAIN checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
