extends "res://tests/ui/test_main_p25.gd"

func step_ms(wall_ms:float)->void:
	# The production loop drains captured geometry before advancing authority.
	# Synthetic time jumps must preserve that ordering as well.
	await idle()
	for i:int in 100:
		if not app._interaction_active():break
		if app._pointer_samples.is_empty():break
		# Flush captured packets without sampling an unrelated OS cursor during
		# a synthetic clock jump; normal packet() supplies the next real point.
		app._flush_interaction_input(true,true)
		await idle()
	app._clock_ms+=int(round(wall_ms/.18))
	app._submit({"kind":"step","atMs":app._clock_ms});await idle();await cinema()

func idle()->void:
	var deadline:int=Time.get_ticks_msec()+60000
	while app._worker.is_busy() or not app._pending_control.is_empty() or not app._pending_input.is_empty():
		var reply:Dictionary=app._worker.poll()
		if not reply.is_empty():app._receive(reply)
		if not app._worker.is_busy():
			app._last_tick_usec=Time.get_ticks_usec()+1000000;app._process(0)
		await process_frame
		if Time.get_ticks_msec()>deadline:check("worker/timeout",false);return
	await settle()

func no_tooltips(node:Node)->bool:
	if node is Control and not node.tooltip_text.is_empty():return false
	for child:Node in node.get_children():
		if not no_tooltips(child):return false
	return true

func navigation_p26()->void:
	current_case="navigation"
	for mode:String in ["stage","spell"]:
		app._on_navigation("battle",{"intent":"new_practice","enemyId":"rumia","spellIndex":1 if mode=="spell" else 0,"practiceMode":mode,"difficulty":"hard"})
		await idle();await cinema();await settle()
		var start:String=app._snapshot.run.phaseId
		app._on_navigation("battle",{"intent":"pause"});await settle()
		app._pause_panel.emit_signal("action_requested","restart");await idle();await cinema();await settle()
		check("restart/"+mode+"-retains-stage-difficulty",app._snapshot.run.phaseId==start and app._snapshot.run.difficulty=="hard" and int(app._snapshot.run.lives)==3)
		app._on_navigation("battle",{"intent":"pause"})
		var route:String="spell_practice" if mode=="spell" else "practice"
		app._pause_panel.emit_signal("action_requested",route);await settle()
		check("return/"+mode,app._route==route and not app._pause_panel.visible and not app._cursor_bullets.visible)
	app._on_navigation("battle",{"intent":"new_run","difficulty":"normal"});await idle();await cinema();await settle()
	app._on_navigation("battle",{"intent":"pause"});app._on_pause_action("restart");await idle();await cinema();await settle()
	check("restart/main-starts-at-beginning",app._snapshot.run.encounterId=="rumia" and app._snapshot.run.spellIndex==0 and not app._snapshot.run.practice)
	app._on_navigation("title",{});await settle()
	var old_file:String=app._save_dir+"extra-save.json"
	var old_hash:String=FileAccess.get_sha256(old_file) if FileAccess.file_exists(old_file) else "missing"
	app._on_navigation("battle",{"intent":"new_extra"});await idle();await cinema();await settle()
	app._persist()
	check("extra/no-disk-save",old_hash==(FileAccess.get_sha256(old_file) if FileAccess.file_exists(old_file) else "missing"))
	app._on_navigation("battle",{"intent":"pause"});app._on_pause_action("restart");await idle();await cinema();await settle()
	check("restart/extra-from-beginning",app._snapshot.run.campaign=="extra" and app._snapshot.run.stage==0 and app._snapshot.run.spellIndex==0)
	app._on_navigation("title",{});await settle()
	app._on_navigation("battle",{"intent":"continue_extra"});await settle()
	check("extra/continue-disabled",app._route=="title")
	app._on_navigation("extra_practice",{});await settle()
	check("extra/practice-disabled",app._route=="extra")
	for terminal:String in ["won","lost"]:
		var panel:Control=preload("res://ui/result_panel.gd").new()
		var state:Dictionary=app._snapshot.duplicate(true)
		state.run.campaign="extra";state.run.phase=terminal;state.run.stage=1;state.run.spellIndex=17
		panel.configure(state,Callable());root.add_child(panel)
		check("extra/result-"+terminal+"-no-practice",panel.menu_buttons.all(func(b:Button)->bool:return not "练习" in b.text and not "符卡" in b.text))
		check("extra/result-"+terminal+"-no-practice-copy",not "练习" in panel.find_child("ResultContinuation",true,false).text)
		panel.queue_free();await process_frame

func mechanics_p26()->void:
	current_case="mechanics"
	await begin_phase("flandre",3)
	check("alone/doll-present",app._snapshot.enemyUnits.size()==1 and app._snapshot.enemyUnits[0].hands.size()==1)
	check("alone/no-public-one",not app._view._source_buttons.has("one") or not app._view._source_buttons.one.is_visible_in_tree())
	check("battle/no-hover-panels",no_tooltips(app._view))
	await begin_phase("satori",5)
	check("dream/current-phase",app._snapshot.run.phaseId=="satori-dream")
	check("dream/public-data",app._snapshot.spell.has("dreamNumbers"))
	var p0:Dictionary=app._view.get_operator_rects(app._fx)
	await step_ms(650)
	app._view.advance_dream_motion(app._clock_ms)
	var p1:Dictionary=app._view.get_operator_rects(app._fx)
	check("dream/operators-move",p0!=p1)
	app._view.prepare_dialogue_layout();await settle()
	check("dream/layout-restored-before-dialogue",not app._view.dream_layout_state().active)
	app._view.resume_battle_layout();await settle()
	check("dream/layout-resumed",app._view.dream_layout_state().active)
	app._on_command({"kind":"bomb"});await idle();await cinema()
	app._on_command({"kind":"bomb"});await idle()
	for i:int in 30:
		if app._impact._last_event.get("kind")=="spellResult":break
		if not app._pause.has("cinematic"):break
		# Advance presentation children as well when skipping the wall-time hold.
		app._impact._process(2.0)
		app._cinematic_wait=0;app._advance_cinematic();await process_frame
	await settle()
	check("dream/real-clear-returns-authors-before-dialogue",app._view.dream_layout_state().returnedActors and not app._view.dream_layout_state().active)
	await capture("dream-authors-return")
	await cinema()
	app._on_navigation("title",{});await settle()
	check("dream/exit-clean",not app._cursor_bullets.visible and not app._hazards.visible)
	await begin_phase("cirno",5)
	var nuclear:Dictionary=app._snapshot.spell.nuclear
	app._submit({"kind":"interact","atMs":app._clock_ms,"command":{"kind":"cool_reactor","iceId":nuclear.iceBalls[0].id,"cycle":nuclear.cycle}})
	await idle();await cinema()
	check("reactor/ice-consumed-no-refill",app._snapshot.spell.nuclear.iceBalls.size()<nuclear.iceBalls.size())

func windows_p26()->void:
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await settle()
		for reduced:bool in [false,true]:
			current_case="p26-"+str(resolution.x)+("-reduced" if reduced else "-full")
			app._settings.reduced_motion=reduced
			app._on_navigation("title",{});await settle();await capture("title")
			app._on_navigation("difficulty",{});await settle();await capture("difficulty")
			await begin_phase("flandre",3);await step_ms(3500);await capture("doll-patterns")
			await begin_phase("flandre",5);await step_ms(2500);await capture("maze-ribbon")
			app._on_navigation("battle",{"intent":"pause"});await settle();await capture("pause-spell")
			await begin_phase("satori",5);await step_ms(650);await capture("dream")
			await begin_phase("cirno",3);await capture("fusion-flames")
			await begin_phase("satori",3)
			var event:Dictionary={"id":"visual-takeover-"+current_case,"kind":"unconsciousTakeover","snapshot":app._snapshot.duplicate(true),"details":{"action":{"source":"one","target":"p-reimu-l","op":"add"}}}
			app._impact.play_event(event,app._view.get_hand_rects(app._impact),app._view.get_operator_rects(app._impact),reduced,app._view.get_actor_visuals(app._impact))
			app._impact.set_process(false);app._impact._takeover.age=.28;app._impact.queue_redraw()
			await capture("unconscious-projectile")
			app._impact._takeover.age=.95;app._impact.queue_redraw();await capture("unconscious-operation")
			app._impact.set_process(true)

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/main/");DirAccess.make_dir_recursive_absolute(out);screenshots=true
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await navigation_p26();await mechanics_p26();await windows_p26()
	FileAccess.open("res://../verification/tests/support/main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"results":checks,"observations":observations,"screenshots":shots},"  "))
	print("P26_MAIN checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
