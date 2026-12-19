extends "res://tests/ui/test_input_main_p26.gd"
const FIRE=preload("res://core/tn_mokou.gd")

func mokou_input()->void:
	current_case="mokou-input"
	await begin_phase("flandre",7)
	check("mokou/two-zero-goals",app._snapshot.enemyUnits.size()==1 and app._snapshot.enemyUnits[0].character=="mokou" and app._snapshot.enemyUnits[0].hands.all(func(h:Dictionary)->bool:return h.goal==0))
	app._flush_interaction_input(true);await idle()
	await step_ms(1600)
	var fire:Dictionary=app._snapshot.spell.mokouHazards
	check("phoenix/actual-bird",not fire.birds.is_empty())
	check("phoenix/only-new-overlay",app._mokou.visible and not app._cursor_bullets.visible)
	if not fire.birds.is_empty():
		var row:Dictionary=fire.birds[0]
		var at:int=app._snapshot.timing.nowMs
		var center:Vector2=Vector2(row.origin[0],row.origin[1])+Vector2(row.velocity[0],row.velocity[1])*(at-row.startedAtMs)
		var area:Rect2=app._interaction_rect();var lives:int=app._snapshot.run.lives
		packet(area.position+center*area.size);app._flush_interaction_input(true);await idle();await cinema()
		check("phoenix/real-pointer-burn",int(app._snapshot.spell.operationBlockedUntilMs)>int(app._snapshot.timing.nowMs))
		check("phoenix/zero-not-life",app._snapshot.playerUnits[0].hands.all(func(h:Dictionary)->bool:return h.sealed or h.value==0) and app._snapshot.run.lives==lives)
		check("phoenix/input-blocked",not app._view._can_interact())
		app._on_command({"kind":"bomb"});await idle();await cinema()
		check("phoenix/bomb-clears-lock",app._view._can_interact() and app._snapshot.spell.mokouHazards.birds.is_empty())
	await begin_phase("flandre",15)
	var target:String=app._snapshot.playerUnits[0].hands[0].id
	var mokou:String="";var flandre:String=""
	for u:Dictionary in app._snapshot.enemyUnits:
		if u.character=="mokou":mokou=u.hands[0].id
		else:flandre=u.hands[0].id
	await input_formula(action_for(mokou,target),"marks/from-mokou")
	var first:Dictionary=app._snapshot.playerUnits[0].hands[0]
	check("marks/mokou99",first.illusion and first.value==99 and first.marks.mokou==1 and first.marks.flandre==0 and not first.sealed)
	await capture("marks-unbalanced-99")
	var private_value:int=app._save.state.battle.playerUnits[0].hands[0].value
	check("marks/visual-no-distance",not "差" in bead(target).status_label.text)
	app._on_command({"kind":"bomb"});await idle();await cinema()
	check("marks/bomb-cannot-seal-unbalanced",not app._snapshot.playerUnits[0].hands[0].sealed and app._snapshot.playerUnits[0].hands[0].marks==first.marks)
	await step_ms(2300)
	await input_formula(action_for(flandre,target),"marks/from-flandre")
	var balanced:Dictionary=app._snapshot.playerUnits[0].hands[0]
	check("marks/equal-reveals-real",not balanced.illusion and balanced.marks.mokou==balanced.marks.flandre and balanced.value==app._save.state.battle.playerUnits[0].hands[0].value)
	check("marks/math-keeps-real-not-display",private_value!=99)
	await capture("marks-balanced-real")
	await begin_phase("flandre",15)
	target=app._snapshot.playerUnits[0].hands[0].id
	await input_formula(action_for(flandre,target),"marks/first-flandre")
	check("marks/flandre0",app._snapshot.playerUnits[0].hands[0].illusion and app._snapshot.playerUnits[0].hands[0].value==0)
	await capture("marks-unbalanced-0")

func cooperation_input()->void:
	current_case="cooperation"
	await begin_phase("flandre",13)
	var mark:int=app.trace.size();var ready:int=0
	for timer:Dictionary in app._snapshot.timing.enemies:
		if timer.unitId=="flandre1":ready=timer.readyAtMs
	check("cooperation/flandre-own-clock",ready>0)
	await step_ms((ready-app._clock_ms)*.18+1)
	var operations:Array=events_since(mark,"enemyOperate")
	var helping:Array=operations.filter(func(e:Dictionary)->bool:return e.data.details.get("unitId")=="flandre1" and e.data.details.get("targetUnitId")=="mokou")
	check("cooperation/actual-flandre-to-mokou",not helping.is_empty())
	check("cooperation/no-requests-errors",requests_since(mark).is_empty())
	await capture("enemy-helps-enemy")

func volcano_input()->void:
	current_case="volcano-input"
	await begin_phase("flandre",11)
	app._flush_interaction_input(true);await idle()
	check("volcano/four-real-controls",app._view.volcano_layout_state().nodes==4)
	var before:Vector2=app._view._op_buttons.add.global_position
	await step_ms(300);app._view.advance_volcano_motion(app._clock_ms)
	check("volcano/orbit-moves",before.distance_to(app._view._op_buttons.add.global_position)>5)
	var area:Rect2=app._interaction_rect();var target:Vector2=area.position+Vector2(.5,.55)*area.size
	var source:Vector2=center(bead("one"))
	var trace_start:int=app.trace.size();var count:int=app._save.state.battle.playerOperations
	packet(source);packet(source,"down");await process_frame
	packet(source+Vector2(12,0));await process_frame
	packet(target);packet(target,"up");app._flush_interaction_input(true);await idle();await cinema()
	check("volcano/live-burn-event",events_since(trace_start,"cursorBulletHit").any(func(e:Dictionary)->bool:return e.data.details.effect=="burn-drag"))
	check("volcano/no-formula-no-lock",app._save.state.battle.playerOperations==count and app._view._drag.is_empty() and app._view._can_interact())
	check("volcano/no-internal-error",requests_since(trace_start).is_empty())
	var safe:Dictionary={}
	var rects:Dictionary=app._view.get_hand_rects(app._mokou)
	var gates:Dictionary=app._view.get_operator_rects(app._mokou)
	for enemy:Dictionary in app._snapshot.enemyUnits:
		for source_hand:Dictionary in enemy.hands:
			for target_hand:Dictionary in app._snapshot.playerUnits[0].hands:
				for op:String in ["add","sub","mul","div"]:
					if not app._previews.get(source_hand.id+"|"+target_hand.id+"|"+op,{}).get("legal",false):continue
					var path:=PackedVector2Array([rects[source_hand.id].get_center(),gates[op].get_center(),rects[target_hand.id].get_center()])
					if app._mokou.collision_with_path(path).is_empty():safe={"type":"operate","source":source_hand.id,"target":target_hand.id,"op":op};break
				if not safe.is_empty():break
			if not safe.is_empty():break
		if not safe.is_empty():break
	await input_formula(safe,"volcano/safe-real-route")
	app._view.prepare_dialogue_layout();await settle()
	check("volcano/dialogue-restores-controls",not app._view.volcano_layout_state().active and app._view._op_row.get_child_count()==4)
	app._view.resume_battle_layout();await settle()
	check("volcano/resume-orbit",app._view.volcano_layout_state().active)
	app._on_navigation("battle",{"intent":"pause"});await settle()
	# Settle the one-time removal of the prior operation's screen shake.
	# The paused orbit itself must then remain still across natural frames.
	var paused_at:int=app._clock_ms
	app._process(0);await idle();await settle()
	check("volcano/pause-entry-no-clock-charge",app._clock_ms==paused_at)
	var now:int=app._clock_ms;var gate:Vector2=app._view._op_buttons.add.global_position
	app._last_tick_usec=Time.get_ticks_usec()-300000;app._process(.3)
	check("volcano/pause-freezes",app._clock_ms==now and app._view._op_buttons.add.global_position==gate)
	app._on_pause_action("spell_practice");await settle()
	check("volcano/exit-clean",not app._mokou.visible and not app._view.volcano_layout_state().active and app._route=="spell_practice")

func pictures()->void:
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await settle()
		for reduced:bool in [false,true]:
			app._settings.reduced_motion=reduced
			current_case="p27-"+str(resolution.x)+("-reduced" if reduced else "-full")
			for item:Array in [[7,"phoenix",1900],[9,"laser-hollow",1100],[9,"laser-hot",3600],[11,"volcano",1400],[13,"cooperation",1600],[15,"marks",0]]:
				await begin_phase("flandre",item[0]);await step_ms(item[2])
				await capture(item[1])
			app._on_navigation("title",{});await settle()
			check(current_case+"/no-fire-on-title",not app._mokou.visible and not app._cursor_bullets.visible)

func mokou_dialogue()->void:
	current_case="mokou-dialogue"
	await begin_phase("flandre",7)
	app._story.begin("p27-mokou-dialogue",true,"main")
	app._story.pending=["mokou_intro"]
	app._presentation_ledger.chaptersShown=[0,1,2,3,4,5]
	app._play_next_scene();await settle()
	check("dialogue/mokou-introduction",app._dialogue.visible and app._story.playing=="mokou_intro")
	for i:int in 4:
		if app._dialogue._slot_actors.has("mokou"):break
		app._dialogue._advance_line();await settle()
	var slot:int=app._dialogue._slot_actors.find("mokou")
	check("dialogue/mokou-real-generated-texture",slot>=0 and app._dialogue._portraits[slot].texture!=null and app._dialogue._slot_assets[slot].begins_with("portrait_mokou_"))
	check("dialogue/no-early-robot",app._dialogue._slot_assets.all(func(id:String)->bool:return not id.begins_with("portrait_robot_")))
	await capture("introduction")

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/main/");DirAccess.make_dir_recursive_absolute(out);screenshots=true
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await mokou_input();await cooperation_input();await volcano_input();await pictures();await mokou_dialogue()
	FileAccess.open("res://../verification/tests/support/main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"evidence":input_evidence,"observations":observations,"screenshots":shots},"  "))
	print("P27_MAIN checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
