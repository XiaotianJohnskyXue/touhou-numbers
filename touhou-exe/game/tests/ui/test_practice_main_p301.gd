extends "res://tests/ui/test_pause_dialogue_p29.gd"

func skip_dialogues()->void:
	for i:int in 40:
		if app._dialogue.has_current_scene():app._dialogue.skip_scene()
		await idle();await cinema();await settle()
		if not app._story.has_story() and not app._dialogue.has_current_scene():break

func control_key(pressed:bool)->void:
	var key:=InputEventKey.new();key.keycode=KEY_CTRL;key.physical_keycode=KEY_CTRL;key.pressed=pressed
	Input.parse_input_event(key)
	await process_frame

func start_practice(enemy:String,index:int,mode:String="spell")->void:
	app._pause.clear();app._view._pause_reasons.clear()
	app._on_navigation("battle",{"intent":"new_practice","enemyId":enemy,"spellIndex":index,"practiceMode":mode,"difficulty":"normal"})
	await idle();await cinema();await settle()

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	root.borderless=true;root.position=Vector2i.ZERO;root.size=Vector2i(1920,1080);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	app._on_navigation("spell_practice",{});await settle()
	var selection:Control=app._view.find_child("PracticeComposition",true,false)
	check("menu/spell-rank-page",selection!=null and selection.step=="rank")
	await click_control(selection.menu_buttons[1])
	check("menu/rank-to-stages",selection.step=="stage" and selection.difficulty=="normal")
	await click_control(selection.menu_buttons[5])
	check("menu/stage-to-real-spells",selection.step=="spell" and selection.menu_buttons.size()==9)
	await click_control(selection.menu_buttons[3]);await idle();await cinema();await settle()
	check("menu/selected-actual-phiase",app._snapshot.run.phaseId=="mokou-phoenix" and app._snapshot.run.practice)
	check("spell/full-stage-intro",app._dialogue.visible and app._story.playing=="stage6_intro")
	check("spell/mokou-intro-and-instructions-pending",app._story.pending==["mokou_intro","spell_intro_mokou_phoenix"])
	await check_pause("practice-full")
	var index:int=app._dialogue._line_index
	await control_key(true);app._dialogue._process(.13);await control_key(false)
	check("ctrl/advances-one-line",app._dialogue._line_index==index+1)
	app._on_navigation("battle",{"intent":"pause"});await settle();index=app._dialogue._line_index
	await control_key(true);app._dialogue._process(.5);await control_key(false)
	check("ctrl/paused-does-not-advance",app._dialogue._line_index==index)
	app._on_pause_action("resume");await settle()
	await skip_dialogues()
	check("spell/all-dialogue-completed",app._story.completed==["stage6_intro","mokou_intro","spell_intro_mokou_phoenix"] and app._pause.is_empty())
	check("spell/no-time-spent-reading",app._clock_ms==0)
	app._on_navigation("battle",{"intent":"pause"});app._on_pause_action("restart");await idle();await cinema();await settle()
	check("restart/dialogue-replays",app._dialogue.visible and app._story.playing=="stage6_intro")
	await start_practice("rumia",0,"stage")
	check("stage/full-intro",app._dialogue.visible and app._story.playing=="stage1_intro")
	await skip_dialogues()
	app._on_command({"kind":"bomb"});await idle();await cinema();app._on_command({"kind":"bomb"});await idle();await cinema();await settle()
	check("stage/next-spell-dialogue",app._dialogue.visible and app._story.playing=="spell_intro_nightbird")
	app._on_navigation("title",{});await settle()
	check("title/no-hidden-dialogue",not app._dialogue.has_current_scene())
	for route:String in ["extra","extra_practice","extra_spell_practice"]:
		app._on_navigation(route,{});check("extra/route-disabled-"+route,app._route=="title")
	var run_id:String=app._story.run_id
	app._on_navigation("battle",{"intent":"new_extra"});await idle()
	check("extra/intent-disabled",app._route=="title" and app._story.run_id==run_id)
	check("extra/no-ending-invite",not app._should_invite_extra())
	await start_practice("flandre",3);await skip_dialogues();await settle()
	check("bear/entry-after-all-dialogue",app._pause.has("p28_entry"))
	var anchor:Rect2=app._view.get_actor_visuals(app._p28).get("doll",{}).get("rect",Rect2())
	check("bear/real-anchor",anchor.size.x>0 and anchor.size.y>0)
	var clock_at:int=app._clock_ms
	for i:int in 26:
		app._last_tick_usec=Time.get_ticks_usec()-100000;app._process(.1);await idle()
	var resting:Rect2=app._view.get_actor_visuals(app._p28).get("doll",{}).get("rect",Rect2())
	check("bear/entry-ended",not app._pause.has("p28_entry") and not app._view._p28_entry_active)
	check("bear/anchor-stays-centered",anchor.get_center().distance_to(resting.get_center())<2)
	check("bear/clock-not-advanced-during-entry",clock_at==0)
	FileAccess.open("res://../verification/tests/support/practice-main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"observations":observations},"  "))
	print("P301_PRACTICE_MAIN checks=",checks.size()," failures=",failures.size())
	# Audio playback is retired on the mixer thread; uncapped headless frames are not a fence.
	app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout
	app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
