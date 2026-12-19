extends "res://tests/ui/test_main_p26.gd"
## Root-only sequential execution. Viewport-dispatched real inputs, live core and
## worker, no direct battle values / hit state / drag state mutation.
var input_evidence: Array = []

func requests_since(index: int) -> Array:
	return app.trace.slice(index).filter(func(row: Dictionary) -> bool: return row.get("kind") == "request_error")

func events_since(index: int, kind: String) -> Array:
	return app.trace.slice(index).filter(func(row: Dictionary) -> bool: return row.get("kind") == "event" and row.get("data",{}).get("kind") == kind)

func action_for(source: String, target: String) -> Dictionary:
	for op: String in ["add","sub","mul","div"]:
		if app._previews.get(source+"|"+target+"|"+op,{}).get("legal",false):
			return {"type":"operate","source":source,"target":target,"op":op}
	return {}

func bead(id: String) -> Control:
	return app._view._hand_buttons.get(id,app._view._source_buttons.get(id))

func input_formula(action: Dictionary, label: String, moving: bool = false) -> bool:
	check(label+"/legal-fixture",not action.is_empty())
	if action.is_empty(): return false
	var mark: int = app.trace.size()
	var before: int = app._save.state.battle.playerOperations
	var source: Vector2 = center(bead(action.source))
	packet(source); packet(source,"down"); await process_frame
	packet(source+Vector2(12,0)); await process_frame
	check(label+"/real-drag-start",bool(app._view._drag.get("active",false)) and app._view._source==action.source)
	if moving:
		var previous: Vector2 = center(app._view._op_buttons[action.op])
		await step_ms(160)
		app._view.advance_dream_motion(app._clock_ms)
		check(label+"/operator-moved-during-drag",previous.distance_to(center(app._view._op_buttons[action.op]))>1)
		check(label+"/drag-survives-motion",app._view._source==action.source and bool(app._view._drag.get("active",false)))
	packet(center(app._view._op_buttons[action.op])); await process_frame
	check(label+"/latched-actual-gate",app._view._op==action.op)
	packet(center(bead(action.target)),"up")
	check(label+"/release-clears-line",app._view._drag.is_empty())
	await idle(); await cinema()
	var accepted := int(app._save.state.battle.playerOperations)>before or app._snapshot.queuedOperation is Dictionary
	check(label+"/core-accepted",accepted)
	check(label+"/no-request-errors",requests_since(mark).is_empty())
	input_evidence.append({"case":label,"action":action,"operationsBefore":before,"operationsAfter":app._save.state.battle.playerOperations,"queued":app._snapshot.queuedOperation,"errors":requests_since(mark)})
	return accepted

func doll_inputs() -> void:
	current_case="doll-input"
	await begin_phase("flandre",3)
	var mark: int = app.trace.size()
	app._flush_interaction_input(true); await idle()
	check("doll/layout-no-missing-one",requests_since(mark).is_empty())
	var doll_id: String = app._snapshot.enemyUnits[0].hands[0].id
	var player_id: String = app._snapshot.playerUnits[0].hands[0].id
	await input_formula(action_for(doll_id,player_id),"doll/to-player")
	await step_ms(2300)
	var old: int = app._snapshot.enemyUnits[0].hands[0].value
	await input_formula(action_for(player_id,doll_id),"doll/from-player")
	if app._snapshot.queuedOperation is Dictionary: await step_ms(2300)
	check("doll/reverse-changed-real-doll",app._snapshot.enemyUnits[0].hands[0].value!=old)
	check("doll/never-seals",not app._snapshot.enemyUnits[0].hands[0].sealed and int(app._snapshot.enemyUnits[0].hands[0].goal)<0)
	check("doll/all-input-no-request-errors",requests_since(mark).is_empty())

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
	check("alone/three-second-lock",until-int(app._snapshot.timing.nowMs)>16000 and until-int(app._snapshot.timing.nowMs)<=16667)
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
	check("alone/recovers-after-effective-three-seconds",app._view._can_interact() and app._snapshot.run.lives==lives)
	source=center(bead(app._snapshot.enemyUnits[0].hands[0].id))
	packet(source,"down");packet(source+Vector2(12,0));await process_frame
	check("alone/drag-can-start-after-recovery",bool(app._view._drag.get("active",false)))
	packet(source,"up");app._view._clear_selection()
	check("alone/no-unexplained-errors",requests_since(mark).is_empty())
	input_evidence.append({"case":current_case,"events":events_since(mark,"cursorBulletHit"),"errors":requests_since(mark)})

func dream_inputs() -> void:
	current_case="dream-input"
	await begin_phase("satori",5)
	var mark: int = app.trace.size()
	# Stop exactly at a scheduled turnover using the actual engine clock. This
	# produces a real fade-out/new-spawn public state, not a fabricated snapshot.
	var next: int = app._snapshot.timing.enemies[0].readyAtMs
	app._clock_ms=next
	app._submit({"kind":"step","atMs":next});await idle();await cinema();await settle()
	app._view.advance_dream_motion(app._clock_ms,true)
	var hidden_id := ""
	for row: Dictionary in app._snapshot.spell.dreamNumbers.numbers:
		if not bead(row.handId).is_visible_in_tree():hidden_id=row.handId;break
	check("dream/real-faded-hand-fixture",not hidden_id.is_empty())
	if not hidden_id.is_empty():
		var point: Vector2 = center(bead(hidden_id))
		packet(point,"down");packet(point+Vector2(10,0));packet(point,"up");await process_frame
		check("dream/invisible-source-not-clickable",app._view._source!=hidden_id and app._view._drag.get("source","")!=hidden_id)
	await step_ms(800);app._view.advance_dream_motion(app._clock_ms,true)
	var action: Dictionary = {}
	for unit: Dictionary in app._snapshot.enemyUnits:
		var id: String = unit.hands[0].id
		if not bead(id).is_visible_in_tree(): continue
		for player: Dictionary in app._snapshot.playerUnits[0].hands:
			if player.sealed:continue
			action=action_for(id,player.id)
			if not action.is_empty():break
		if not action.is_empty():break
	await input_formula(action,"dream/moving-formula",true)
	app._view.prepare_dialogue_layout();await settle()
	check("dream/restored-before-dialogue",not app._view.dream_layout_state().active and app._view._player_row.get_child_count()==1 and app._view._op_row.get_child_count()==4)
	check("dream/no-unexplained-errors",requests_since(mark).is_empty())

func path_distance(a: Vector2,b: Vector2,points: PackedVector2Array,aspect: float) -> float:
	var distance := INF
	for index: int in range(1,points.size()):
		distance=minf(distance,BULLETS._segment_distance(GEOMETRY.scaled(a,aspect),GEOMETRY.scaled(b,aspect),GEOMETRY.scaled(points[index-1],aspect),GEOMETRY.scaled(points[index],aspect)))
	return distance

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
				if safe and intersects:found={"wall":wall,"gate":area.position+gate*area.size,"finish":area.position+finish*area.size,"target":target.id,"op":op};break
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
	out=ProjectSettings.globalize_path("res://../verification/tests/support/input/");DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await doll_inputs();await alone_hit_lock();await dream_inputs();await ribbon_release(false);await ribbon_release(true);await ribbon_release(true,true)
	FileAccess.open(out+"report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"observations":observations,"evidence":input_evidence},"  "))
	print("P26_INPUT checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
