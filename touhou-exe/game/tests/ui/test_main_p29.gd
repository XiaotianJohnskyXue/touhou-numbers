extends "res://tests/ui/test_mokou_input_p28.gd"
const FATE=preload("res://core/tn_fate_coins.gd")

func idle()->void:
	var deadline:int=Time.get_ticks_msec()+15000
	while app._worker.is_busy() or not app._pending_control.is_empty() or not app._pending_input.is_empty():
		var reply:Dictionary=app._worker.poll()
		if not reply.is_empty():app._receive(reply)
		if not app._worker.is_busy():
			app._last_tick_usec=Time.get_ticks_usec()+1000000;app._process(0)
		await process_frame
		if Time.get_ticks_msec()>deadline:
			var info:Dictionary={"pause":app._pause,"pending":app._pending_input,"workerBusy":app._worker.is_busy(),"pointerCount":app._pointer_samples.size(),"layoutKey":app._interaction_layout_key,"layoutDirty":app._interaction_layout_dirty,"snapshot":app._snapshot,"route":app._route,"trace":app.trace.slice(-20)}
			FileAccess.open("res://../verification/tests/support/timeout.json",FileAccess.WRITE).store_string(JSON.stringify(info,"  "))
			print("TIMEOUT_STATE ",JSON.stringify(info));check("worker/timeout",false);return
	await settle()


func p29_early_mechanisms()->void:
	current_case="p29-mechanisms"
	await begin_phase("cirno",3)
	check("fusion/three-hot-one-safe",app._snapshot.spell.nuclear.fireOps.size()==3 and app._snapshot.spell.nuclear.safeOp not in app._snapshot.spell.nuclear.fireOps)
	await capture("fusion-three-hot")
	await begin_phase("satori",3)
	check("unconscious/only-satori-hands",app._snapshot.enemyUnits.size()==1 and app._snapshot.enemyUnits[0].character=="satori" and app._snapshot.enemyUnits[0].hands.size()==3)
	check("unconscious/charge-actor",app._snapshot.spell.unconsciousTimer.actor=="koishi" and app._snapshot.spell.unconsciousTimer.presentationOnly)
	var mark:int=app.trace.size();await step_ms(6200)
	check("unconscious/takes-over-in-six-seconds",not events_since(mark,"unconsciousTakeover").is_empty())
	await capture("koishi-charge-only")
	await begin_phase("sakuya",5)
	check("eternity/16second-duration",int(app._snapshot.score.spell.limitMs)==88889)
	# Core tests defend through the whole16 seconds; a hands-off Main jump can
	# legitimately lose all lives before timeout. Here verify the visible clock.
	check("eternity/public16second-duration",int(app._snapshot.spell.eternity.durationMs)==88889)
	await capture("eternity-clock")
	await begin_phase("flandre",9)
	await step_ms(6000)
	check("honest/concurrent-lasers",app._snapshot.spell.mokouHazards.lasers.size()>1)
	await capture("concurrent-lasers")

func p28_entry()->void:
	current_case="possession"
	var trace_start:int=app.trace.size()
	app._pause.clear();app._view._pause_reasons.clear()
	app._on_navigation("battle",{"intent":"new_practice","enemyId":"flandre","spellIndex":3,"practiceMode":"spell","difficulty":"normal"})
	await idle();await cinema();await settle()
	check("possession/intro-before-entry",app._dialogue.visible and not app._pause.has("p28_entry"))
	app._dialogue.skip_scene();await idle();await settle()
	check("possession/entry-after-dialogue",app._pause.has("p28_entry") and app._p28.debug_state().entry>=0)
	var clock:int=app._clock_ms
	await live_frames(700)
	check("possession/entry-freezes-battle",app._clock_ms==clock)
	await capture("arrival")
	app._on_navigation("battle",{"intent":"pause"});await settle()
	var age:float=app._p28.debug_state().entry
	app._last_tick_usec=Time.get_ticks_usec()-1000000;app._process(1)
	check("possession/menu-freezes-entry",app._p28.debug_state().entry==age)
	app._on_pause_action("resume");await settle()
	await live_frames(2700);await idle();await settle()
	check("possession/entry-finishes",not app._pause.has("p28_entry") and not app._view._p28_entry_active)
	check("possession/two-goal-four",app._snapshot.playerUnits[0].hands.all(func(h:Dictionary)->bool:return h.goal==4))
	var doll:String=app._snapshot.enemyUnits[0].hands[0].id
	var hand:String=app._snapshot.playerUnits[0].hands[0].id
	await input_formula(action_for(doll,hand),"possession/doll-borrow")
	check("possession/doll-damage-recorded",app._snapshot.spell.dollDamage.uses==1 and app._snapshot.spell.dollDamage.level==1)
	check("possession/no-hidden-layout-error",requests_since(trace_start).is_empty())
	await capture("possessed-and-damaged")
	app._on_navigation("title",{});await settle()
	check("possession/exit-clean",not app._p28.visible and not app._pause.has("p28_entry"))

func p29_fate()->void:
	current_case="fate"
	await begin_phase("flandre",15)
	app._flush_interaction_input(true);await idle()
	check("fate/no-arithmetic-anchors",app._save.state.cursorHazards.layout.is_empty())
	check("fate/pure-bonus",not app._snapshot.spell.fateCoins.has("target") and app._snapshot.spell.fateCoins.bonus and app._snapshot.enemyUnits.is_empty())
	check("fate/stage-visible",app._p28.visible and not app._cursor_bullets.visible and not app._mokou.visible)
	await step_ms(800)
	var state:Dictionary=app._snapshot.spell.fateCoins
	check("fate/three-projectile-kinds",state.projectiles.size()==3 and state.projectiles.map(func(r:Dictionary)->String:return r.kind).has("butterfly"))
	var area:Rect2=app._interaction_rect();var lives:int=app._snapshot.run.lives
	var errors:int=app.trace.size()
	for coin:Dictionary in state.coins:
		var position:Vector2=FATE.position_at(coin,app._clock_ms)
		packet(area.position+position*area.size);app._flush_interaction_input(true);await idle();await cinema()
	check("fate/real-pointer-collects",app._snapshot.spell.fateCoins.collected>0)
	check("fate/immediate-score",app._snapshot.score.total==app._snapshot.spell.fateCoins.collected*10000)
	await capture("coins-and-actors")
	state=app._snapshot.spell.fateCoins
	if not state.projectiles.is_empty():
		var projectile:Dictionary=state.projectiles[0]
		var before:int=state.collected
		packet(area.position+FATE.position_at(projectile,app._clock_ms)*area.size);app._flush_interaction_input(true);await idle();await cinema()
		check("fate/hit-keeps-lives",app._snapshot.run.lives==lives)
		check("fate/hit-subtracts-five",app._snapshot.spell.fateCoins.collected==maxi(0,before-5))
		check("fate/hit-blocks-collection",app._snapshot.spell.fateCoins.collectionBlockedUntilMs>app._clock_ms)
		await capture("hit-collection-blocked")
	var count:int=app._snapshot.spell.fateCoins.collected
	var coins:int=app._snapshot.spell.fateCoins.coins.size()
	app._on_command({"kind":"bomb"});await idle();await cinema()
	check("fate/bomb-only-clears-threat",app._snapshot.spell.fateCoins.collected==count and app._snapshot.spell.fateCoins.coins.size()==coins and app._snapshot.spell.fateCoins.projectiles.is_empty())
	check("fate/no-request-errors",requests_since(errors).is_empty())
	app._on_navigation("title",{});await settle()
	check("fate/exit-clean",not app._p28.visible and app._p28.debug_state().coins==0)

func p28_maze()->void:
	current_case="maze"
	for d:String in ["easy","normal","hard","lunatic"]:
		await begin_phase("flandre",5,d)
		var full:Rect2=app._hazards.get_global_transform_with_canvas().affine_inverse()*root.get_visible_rect()
		check("maze/full-window-"+d,app._interaction_rect().is_equal_approx(full))
		await step_ms(200)
		await capture(d+"-warning")
		await step_ms(1900)
		await capture(d+"-solid")

func p29_pictures()->void:
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await settle()
		for reduced:bool in [false,true]:
			app._settings.reduced_motion=reduced
			current_case="p29-"+str(resolution.x)+("-reduced" if reduced else "-full")
			for item:Array in [[3,"possession",0],[5,"maze",2500],[9,"multi-laser",6000],[11,"volcano",1400],[13,"puppets",1600],[15,"fate",4200]]:
				await begin_phase("flandre",item[0]);await step_ms(item[2]);await capture(item[1])
			app._on_navigation("title",{});await settle()
			check(current_case+"/title-clean",not app._mokou.visible and not app._cursor_bullets.visible and not app._p28.visible)

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/main/");DirAccess.make_dir_recursive_absolute(out);screenshots=true
	# This host is1920x1080. A decorated, centered1920px window extends offscreen
	# and OS warp_mouse clamps there, legitimately triggering mouse-exit pause.
	root.borderless=true;root.position=Vector2i.ZERO
	root.size=Vector2i(1920,1080);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await stable_drag(7);await stable_drag(9);await p29_early_mechanisms()
	await p28_entry();await p29_fate();await p28_maze();await cooperation_input();await volcano_input();await p29_pictures()
	check("session/no-rule-request-errors",requests_since(0).is_empty())
	for i:int in 5:check("assets/doll-texture-"+str(i),app._catalog.resolve_asset("prop_doll_"+str(i)) is Texture2D)
	FileAccess.open("res://../verification/tests/support/main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"evidence":input_evidence,"observations":observations,"screenshots":shots},"  "))
	print("P29_MAIN checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
