extends "res://tests/ui/test_main_p29.gd"

func context()->Dictionary:
	var state:Dictionary=super.context()
	state.interactionArena=str(app._interaction_rect())
	return state

func begin_phase(enemy:String,index:int,difficulty:String="normal")->void:
	if DisplayServer.get_name()!="headless":
		Input.warp_mouse(Vector2(root.size)*.5);await settle()
	app._pause.clear();app._view._pause_reasons.clear()
	app._on_navigation("battle",{"intent":"new_practice","enemyId":enemy,"spellIndex":index,"practiceMode":"spell","difficulty":difficulty})
	await idle();await cinema()
	for i:int in 40:
		if app._dialogue.has_current_scene():app._dialogue.skip_scene()
		await idle();await cinema();await settle()
		if not app._story.has_story() and not app._dialogue.has_current_scene():break
	for frame:int in 40:
		if not app._pause.has("p28_entry") and not app._pause.has("entry_layout"):break
		app._last_tick_usec=Time.get_ticks_usec()-100000;app._process(.1);await idle()
	app._set_pause("menu",false);app._sync_battle_overlays(app._snapshot);await settle()
	if DisplayServer.get_name()!="headless":root.grab_focus();await settle()
	check(current_case+"/phase-ready",app._snapshot.run.encounterId==enemy and app._snapshot.run.spellIndex==index and app._pause.is_empty())

func capture(label:String)->void:
	# Production clears combat shake at the start of every Main frame; this
	# suite disables that automatic process while stepping deterministic time.
	app._update_feedback_offset()
	await super.capture(label)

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
	# Opposite orbits deliberately have moments with no straight two-leg route.
	# Advance until alignment offers a legal route, then test that actual drag.
	for attempt:int in 10:
		if not safe.is_empty():break
		await step_ms(400);app._view.advance_volcano_motion(app._clock_ms);await settle()
		rects=app._view.get_hand_rects(app._mokou);gates=app._view.get_operator_rects(app._mokou)
		for preview_key:String in app._previews:
			if not app._previews[preview_key].get("legal",false):continue
			var bits:PackedStringArray=preview_key.split("|")
			if bits.size()!=3 or not rects.has(bits[0]) or not rects.has(bits[1]):continue
			var route:=PackedVector2Array([rects[bits[0]].get_center(),gates[bits[2]].get_center(),rects[bits[1]].get_center()])
			if app._mokou.collision_with_path(route).is_empty():safe={"type":"operate","source":bits[0],"target":bits[1],"op":bits[2]};break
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

func p30_puppets()->void:
	current_case="puppets";await begin_phase("flandre",13)
	var clones:Array=app._snapshot.enemyUnits.filter(func(u:Dictionary)->bool:return u.character=="flandre")
	check("puppets/four-clones",clones.size()==4)
	var player:String=app._snapshot.playerUnits[0].hands[0].id
	for unit:Dictionary in clones:
		for h:Dictionary in unit.hands:
			check("puppets/no-borrow-"+h.id,action_for(h.id,player).is_empty())
			check("puppets/no-write-"+h.id,action_for(player,h.id).is_empty())
	check("puppets/public-one-left",center(bead("one")).x<center(bead(player)).x)
	var mokou:Dictionary=app._snapshot.enemyUnits.filter(func(u:Dictionary)->bool:return u.character=="mokou")[0]
	await input_formula(action_for(mokou.hands[0].id,player),"puppets/mokou-still-interactive")
	await cooperation_input()

func p30_fate()->void:
	current_case="fate";await begin_phase("flandre",15)
	check("fate/30seconds",absf(float(app._snapshot.score.spell.limitMs)*.18-30000)<1)
	await step_ms(1000)
	var area:Rect2=app._interaction_rect()
	var state:Dictionary=app._snapshot.spell.fateCoins
	var collected:bool=false
	for coin:Dictionary in state.coins:
		var at:Vector2=FATE.position_at(coin,app._clock_ms)
		if not Rect2(0,0,1,1).has_point(at):continue
		packet(area.position+at*area.size);app._flush_interaction_input(true);await idle();await cinema()
		if app._snapshot.spell.fateCoins.collected>0:collected=true;break
	check("fate/collect-real-coin",collected)
	# Start another phase so the hit path has no earlier collection sweep.
	var before_lives:int=app._snapshot.run.lives
	var before_score:int=app._snapshot.score.total
	var before_coins:int=app._snapshot.spell.fateCoins.collected
	var mark:int=app.trace.size()
	state=app._snapshot.spell.fateCoins
	for shot:Dictionary in state.projectiles:
		var at:Vector2=FATE.position_at(shot,app._clock_ms)
		if not Rect2(.02,.02,.96,.96).has_point(at):continue
		packet(area.position+at*area.size);app._flush_interaction_input(true);await idle();await cinema();break
	check("fate/hit-loses-one-life",app._snapshot.run.lives==before_lives-1)
	check("fate/hit-preserves-score",app._snapshot.score.total>=before_score and app._snapshot.spell.fateCoins.collected>=before_coins)
	check("fate/hit-lock",app._snapshot.spell.fateCoins.collectionBlockedUntilMs>app._clock_ms)
	check("fate/refills-bombs",app._snapshot.run.bombs==3)
	var lives:int=app._snapshot.run.lives
	packet(area.position+Vector2(.5,.5)*area.size);app._flush_interaction_input(true);await idle();await cinema()
	check("fate/protection-no-repeat-damage",app._snapshot.run.lives==lives)
	app._on_command({"kind":"bomb"});await idle();await cinema()
	check("fate/bomb-clears-danger",app._snapshot.spell.fateCoins.projectiles.is_empty())
	check("fate/no-request-error",requests_since(mark).is_empty())
	await capture("life-hit")

func p30_pictures()->void:
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await settle()
		for reduced:bool in [false,true]:
			app._settings.reduced_motion=reduced
			current_case="p30-"+str(resolution.x)+("-reduced" if reduced else "-full")
			for item:Array in [[3,"possession",0],[5,"maze",2500],[9,"multi-laser",6000],[11,"volcano",1400],[13,"puppets",1600],[15,"fate",2200]]:
				await begin_phase("flandre",item[0]);await step_ms(item[2]);await capture(item[1])
			for route:String in ["title","practice","spell_practice"]:
				app._on_navigation(route,{});await settle();await capture(route)

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/main/");DirAccess.make_dir_recursive_absolute(out);screenshots=true
	root.borderless=true;root.position=Vector2i.ZERO;root.size=Vector2i(1920,1080);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await stable_drag(7);await stable_drag(9);await p29_early_mechanisms();await p28_maze()
	await p30_puppets();await volcano_input();await p30_fate();await p30_pictures()
	check("session/no-rule-request-errors",requests_since(0).is_empty())
	FileAccess.open("res://../verification/tests/support/main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"evidence":input_evidence,"observations":observations,"screenshots":shots},"  "))
	print("P30_MAIN checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
