extends "res://tests/ui/test_main_p30.gd"
func alone_hit_lock() -> void:
	current_case="alone-hit-lock"
	await begin_phase("flandre",3)
	var mark: int = app.trace.size()
	app._flush_interaction_input(true); await idle()
	var area: Rect2 = app._interaction_rect()
	var found: Dictionary = {}
	for wall: int in range(500,6500,50):
		var at := int(round(wall/.18))
		for row: Dictionary in BULLETS.trajectories(app._save.state,at,at):
			var point: Vector2 = BULLETS.position_at(row,at)
			if Rect2(.15,.15,.7,.7).has_point(point): found={"wall":wall,"point":point};break
		if not found.is_empty(): break
	check("alone/public-moving-bullet-fixture",not found.is_empty())
	if found.is_empty(): return
	await step_ms(found.wall)
	var lives: int = app._snapshot.run.lives
	packet(area.position+found.point*area.size)
	app._flush_interaction_input(true); await idle(); await cinema()
	check("alone/hit-event",not events_since(mark,"cursorBulletHit").is_empty())
	check("alone/no-life-lost-on-contact",app._snapshot.run.lives==lives)
	var until: int = app._snapshot.spell.cursorBullets.blockedUntilMs
	check("alone/1.5-second-lock",until-int(app._snapshot.timing.nowMs)>7800 and until-int(app._snapshot.timing.nowMs)<=8334)
	var source: Vector2 = center(bead(app._snapshot.enemyUnits[0].hands[0].id))
	packet(source,"down");packet(source+Vector2(16,0));await process_frame
	check("alone/new-drag-denied",app._view._drag.is_empty() and not app._view._can_interact())
	packet(source,"up")
	app._flush_interaction_input(true); await idle(); await cinema()
	# Leave through public command before advancing: lingering over a projectile
	# must not refresh the lock and obscure the expiry test.
	app._submit({"kind":"interact","atMs":app._clock_ms,"command":{"kind":"pointer_leave","phaseId":"flandre-alone"}})
	await idle()
	app._pointer_samples.clear();app._pointer_seed_needed=false;app._pointer_inside_window=false
	until=int(app._snapshot.spell.cursorBullets.blockedUntilMs)
	await step_ms(maxf(0,(until-int(app._snapshot.timing.nowMs))*.18)+80)
	check("alone/recovers-after-effective-1.5-seconds",app._view._can_interact() and app._snapshot.run.lives==lives)
	source=center(bead(app._snapshot.enemyUnits[0].hands[0].id))
	packet(source,"down");packet(source+Vector2(12,0));await process_frame
	check("alone/drag-can-start-after-recovery",bool(app._view._drag.get("active",false)))
	packet(source,"up");app._view._clear_selection()
	check("alone/no-unexplained-errors",requests_since(mark).is_empty())
	input_evidence.append({"case":current_case,"events":events_since(mark,"cursorBulletHit"),"errors":requests_since(mark)})


func ribbon_release(busy: bool, intermediate:bool=false) -> void:
	current_case=("ribbon-release-busy" if busy else "ribbon-release-idle")+("-motion" if intermediate else "")
	await begin_phase("flandre",5)
	var mark: int = app.trace.size()
	app._flush_interaction_input(true);await idle()
	var area: Rect2=app._interaction_rect()
	var aspect: float=area.size.x/area.size.y
	var source: Vector2=center(bead("one"))
	var start: Vector2=(source-area.position)/area.size
	var found: Dictionary={}
	for wall: int in range(600,8000,40):
		var at := int(round(wall/.18))
		var rows: Array=BULLETS.ribbons(app._save.state,at,at)
		for target: Dictionary in app._snapshot.playerUnits[0].hands:
			var finish: Vector2=(center(bead(target.id))-area.position)/area.size
			for op: String in app._view.OPS:
				if not app._previews.get("one|"+target.id+"|"+op,{}).get("legal",false):continue
				var gate: Vector2=(center(app._view._op_buttons[op])-area.position)/area.size
				var safe:=true;var intersects:=false
				for row: Dictionary in rows:
					var points: PackedVector2Array=BULLETS.ribbon_points(row,at,aspect)
					if path_distance(start,gate,points,aspect)<float(row.radius)+.015:safe=false;break
					if path_distance(gate,finish,points,aspect)<float(row.radius)*.5:intersects=true
				if safe and intersects:found={"wall":wall,"aspect":aspect,"gate":area.position+gate*area.size,"finish":area.position+finish*area.size,"target":target.id,"op":op};break
			if not found.is_empty():break
		if not found.is_empty():break
	check(current_case+"/safe-approach-swept-release-fixture",not found.is_empty())
	if found.is_empty():return
	await step_ms(found.wall)
	app._submit({"kind":"interact","atMs":app._clock_ms,"command":{"kind":"pointer_leave","phaseId":"flandre-maze"}});await idle()
	app._pointer_samples.clear();app._pointer_seed_needed=false;app._pointer_leave_pending=false
	var operations: int=app._save.state.battle.playerOperations
	packet(source);packet(source,"down");await process_frame
	packet(found.gate);await process_frame
	app._flush_interaction_input(true);await idle()
	check(current_case+"/approach-keeps-drag",bool(app._view._drag.get("active",false)))
	check(current_case+"/selected-op",app._view._op==found.op)
	if busy:app._submit({"kind":"step","atMs":app._clock_ms})
	if intermediate:packet(Vector2(found.gate).lerp(found.finish,.5))
	# No mouse move between gate and destination: MouseUp's swept path alone
	# must hit the continuous ribbon before the legal formula can commit.
	packet(found.finish,"up")
	check(current_case+"/release-clears-visual",app._view._drag.is_empty())
	await idle();await cinema()
	check(current_case+"/core-received-ribbon-hit",not events_since(mark,"cursorBulletHit").is_empty())
	check(current_case+"/no-operation-or-queue",int(app._save.state.battle.playerOperations)==operations and app._snapshot.queuedOperation==null and app._pending_input.is_empty())
	check(current_case+"/no-request-errors",requests_since(mark).is_empty())
	input_evidence.append({"case":current_case,"fixture":found,"events":events_since(mark,"cursorBulletHit"),"errors":requests_since(mark)})

func run() -> void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/regression/");DirAccess.make_dir_recursive_absolute(out)
	# packet() keeps the physical OS cursor aligned with viewport input. Use
	# identical physical/logical sizes so OS polling cannot inject a scaled path.
	root.borderless=true;root.position=Vector2i.ZERO
	root.size=Vector2i(1920,1080);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await alone_hit_lock();await dream_inputs();await ribbon_release(false);await ribbon_release(true);await ribbon_release(true,true)
	FileAccess.open(out+"report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"observations":observations,"evidence":input_evidence},"  "))
	print("P301_REGRESSION checks=",checks.size()," failures=",failures.size())
	# Audio playback is retired on the mixer thread; uncapped headless frames are not a fence.
	app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout
	app.queue_free();await settle();quit(0 if failures.is_empty() else 1)

