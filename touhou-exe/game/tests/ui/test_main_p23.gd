extends "res://tests/ui/test_public_one_main_p21.gd"
## Root-only, sequential real Main/worker tests. No user saves or full-clear claims.
const BULLETS=preload("res://core/tn_cursor_bullets.gd")
const GEOMETRY=preload("res://core/tn_p13_hazards.gd")
var bullet_events:Array=[]
var metrics_rows:Array=[]
var only_input:=false

func begin_phase(enemy:String,index:int,difficulty:String="normal")->void:
	app._pause.clear();app._view._pause_reasons.clear()
	app._on_navigation("battle",{"intent":"new_practice","enemyId":enemy,"spellIndex":index,"practiceMode":"spell","difficulty":difficulty})
	await idle();await cinema()
	# Combat fixtures explicitly skip the session's first-practice introduction.
	# Dedicated P28 tests exercise its visible flow, restart and session dedupe.
	if app.get("_practice_intro_scene")!=null and not str(app.get("_practice_intro_scene")).is_empty():
		app._dialogue.skip_scene();await idle();await cinema()
	if app._pause.has("p28_entry"):
		for frame:int in 40:
			if not app._pause.has("p28_entry"):break
			app._last_tick_usec=Time.get_ticks_usec()-100000;app._process(.1);await idle()
	app._set_pause("menu",false)
	app._sync_battle_overlays(app._snapshot);await settle()
	if DisplayServer.get_name()!="headless":root.grab_focus();await settle()
	check(current_case+"/phase-ready",app._snapshot.run.encounterId==enemy and app._snapshot.run.spellIndex==index and app._pause.is_empty())

func step_ms(wall_ms:float)->void:
	app._clock_ms+=int(round(wall_ms/.18))
	app._submit({"kind":"step","atMs":app._clock_ms});await idle();await cinema()

func capture(label:String)->void:
	if not screenshots or DisplayServer.get_name()=="headless":return
	await settle();RenderingServer.force_draw(false)
	var filename:=current_case.replace("/","-")+"-"+label+".png"
	check(label+"/capture",root.get_texture().get_image().save_png(out+filename)==OK);shots.append(filename)

func visuals()->void:
	await begin_phase("sakuya",5)
	check(current_case+"/eternity-moved-before-coop",app._snapshot.run.phaseId=="sakuya-s4")
	check(current_case+"/thirty-projectiles",app._snapshot.spell.potions.bottles.size()==30)
	await step_ms(700)
	await capture("eternity-blue-bullets")
	await begin_phase("sakuya",7)
	check(current_case+"/coop-is-finale",app._snapshot.run.phaseId=="sakuya-s3" and app._snapshot.spell.name.begins_with("数符"))
	await step_ms(1550);await capture("medicine-coop-finale")
	await begin_phase("yakumo",7)
	check(current_case+"/agent-six-hands",app._snapshot.playerUnits.size()==3 and app._view._hand_buttons.size()==8)
	check(current_case+"/agent-yukari-only",app._snapshot.enemyUnits.size()==1 and app._snapshot.enemyUnits[0].character=="yukari")
	await capture("agent-six-hands")
	await begin_phase("flandre",1)
	check(current_case+"/four-clones",app._snapshot.enemyUnits.size()==4)
	for unit:Dictionary in app._snapshot.enemyUnits:
		for hand:Dictionary in unit.hands:check(current_case+"/low-start-"+str(hand.id),int(hand.value)>=1 and int(hand.value)<=3 and not hand.sealed)
	await capture("four-low-origins")
	await begin_phase("flandre",3)
	check(current_case+"/alone-no-enemy",app._snapshot.enemyUnits.is_empty() and app._view._unit_views.size()==1)
	check(current_case+"/alone-public-one-visible",app._view._source_buttons.one.is_visible_in_tree() and not app._view._source_buttons.one.disabled)
	await step_ms(1900);await capture("alone-inward-pattern")
	await begin_phase("flandre",5)
	await step_ms(1650)
	check(current_case+"/maze-live-bullets",app._cursor_bullets.debug_visual_state().visibleBullets>0)
	check(current_case+"/maze-three-batches",app._cursor_bullets.debug_visual_state().batchCount==3)
	await capture("maze-rotating-pattern")

func pointer_collisions()->void:
	current_case="input"
	await begin_phase("flandre",3)
	app._flush_interaction_input(true);await idle()
	var lives:int=int(app._snapshot.run.lives)
	var rows:Array=app._snapshot.spell.cursorBullets.bullets
	check("input/alone-public-bullets",not rows.is_empty())
	if rows.is_empty():return
	var normalized:Array=rows[0].position
	var area:Rect2=app._interaction_rect()
	var point:Vector2=area.position+Vector2(float(normalized[0]),float(normalized[1]))*area.size
	packet(point);await process_frame;app._flush_interaction_input(true);await idle();await cinema()
	check("input/cursor-hit-costs-one-life",int(app._snapshot.run.lives)==lives-1)
	check("input/life-hit-visible-event",app.trace.any(func(row:Dictionary)->bool:return row.get("kind")=="event" and row.get("data",{}).get("kind")=="lifeLost"))
	await begin_phase("flandre",5)
	app._flush_interaction_input(true);await idle()
	for i:int in 2:
		var action:Dictionary=select_legal_one(true)
		check("input/queue-formula-legal-"+str(i),not action.is_empty())
		if action.is_empty():return
		app._on_command({"kind":"submit_operation","action":action});await idle()
	check("input/real-core-queue-created",app._snapshot.queuedOperation is Dictionary)
	# A released formula waits on the worker. The collision token can cancel
	# that formula but must not interrupt a newer drag or an existing core queue.
	var queued:Variant=app._snapshot.queuedOperation
	app._cursor_drag_serial=51;app._cursor_mouse_down=true
	app._pending_input={"command":{"kind":"submit_operation"},"dragToken":50}
	app._view._drag={"source":"one","active":true,"start":Vector2.ZERO,"last":Vector2.ONE}
	app._handle_cursor_bullet_hit({"details":{"mode":"breakDrag","dragToken":50,"phaseId":"flandre-maze"}})
	check("input/old-hit-cancels-only-old-pending",app._pending_input.is_empty() and not app._view._drag.is_empty())
	app._handle_cursor_bullet_hit({"details":{"mode":"breakDrag","dragToken":51,"phaseId":"flandre-maze"}})
	check("input/current-hit-clears-live",app._view._drag.is_empty())
	check("input/cursor-hit-keeps-core-queue",app._snapshot.queuedOperation==queued)
	app._view._clear_selection()
	app._cursor_mouse_down=false
	await begin_phase("yakumo",1)
	if await draw(select_legal_one(true),"input/public-first"):
		var next:=select_legal_one()
		await process_frame;await process_frame
		check("input/public-cooldown-retained",app._view._public_one_remaining()>0)
		if not next.is_empty():await draw(next,"input/public-during-cooldown")


func release_collision(busy:bool)->void:
	current_case="release-busy" if busy else "release-idle"
	await begin_phase("flandre",5)
	app._flush_interaction_input(true);await idle()
	var area:Rect2=app._interaction_rect()
	var aspect:float=area.size.x/area.size.y
	var source:Vector2=center(app._view._source_buttons.one)
	var start:Vector2=(source-area.position)/area.size
	var found:Dictionary={}
	# Search deterministic public geometry for a real player bead intersecting
	# a bullet. Source->operator stays safe; only MouseUp jumps onto the bullet.
	for wall_ms:int in range(500,8500,30):
		var at:int=int(round(wall_ms/.18))
		var rows:Array=BULLETS.trajectories(app._save.state,at,at)
		for row:Dictionary in rows:
			var normalized:Vector2=BULLETS.position_at(row,at)
			var point:Vector2=area.position+normalized*area.size
			for target:String in app._view._hand_buttons:
				if not target.begins_with("p-"):continue
				var control:Control=app._view._hand_buttons[target]
				if point.distance_to(center(control))>control.size.y*.25:continue
				for op:String in app._view._op_buttons:
					if not app._previews.get("one|"+target+"|"+op,{}).get("legal",false):continue
					var gate:Vector2=center(app._view._op_buttons[op])
					var end:Vector2=(gate-area.position)/area.size
					var safe:bool=true
					for obstacle:Dictionary in rows:
						var p:Vector2=GEOMETRY.scaled(BULLETS.position_at(obstacle,at),aspect)
						if GEOMETRY.segment_distance(p,GEOMETRY.scaled(start,aspect),GEOMETRY.scaled(end,aspect))<=float(obstacle.radius)+.008:safe=false;break
					if safe:found={"wall":wall_ms,"point":point,"gate":gate,"target":target,"op":op};break
				if not found.is_empty():break
			if not found.is_empty():break
		if not found.is_empty():break
	check(current_case+"/real-endpoint-fixture",not found.is_empty())
	if found.is_empty():return
	await step_ms(found.wall)
	app._submit({"kind":"interact","atMs":app._clock_ms,"command":{"kind":"pointer_leave","phaseId":"flandre-maze"}});await idle()
	app._pointer_samples.clear();app._pointer_leave_pending=false;app._pointer_seed_needed=false
	var operations:int=app._save.state.battle.playerOperations
	var before:int=app.trace.size()
	packet(source);packet(source,"down");await process_frame
	packet(found.gate);await process_frame
	check(current_case+"/drag-active",app._view._drag.get("active",false))
	if busy:app._submit({"kind":"step","atMs":app._clock_ms})
	packet(found.point,"up")
	check(current_case+"/release-clears-visual",app._view._drag.is_empty())
	await idle();await cinema()
	check(current_case+"/endpoint-hit-reached-core",app.trace.slice(before).any(func(row:Dictionary)->bool:return row.get("kind")=="event" and row.get("data",{}).get("kind")=="cursorBulletHit"))
	check(current_case+"/formula-not-committed",app._save.state.battle.playerOperations==operations and app._snapshot.queuedOperation==null and app._pending_input.is_empty())

func drain_paused()->void:
	for i:int in 200:
		if not app._worker.is_busy() and app._pointer_samples.is_empty() and not app._pointer_leave_pending and app._deferred_cursor_release.is_empty():break
		app._last_tick_usec=Time.get_ticks_usec();app._process(0);await process_frame
	await idle();await cinema()

func captured_paths()->void:
	current_case="captured-paths"
	await begin_phase("flandre",5)
	app._flush_interaction_input(true);await idle()
	var wait_area:Rect2=app._interaction_rect()
	packet(wait_area.position+wait_area.size*Vector2(.03,.03))
	app._flush_interaction_input(true);await idle()
	app._clock_ms=1000
	app._submit({"kind":"interact","atMs":1000,"command":{"kind":"interaction_tick","phaseId":"flandre-maze"}});await idle()
	app._clock_ms=1100
	packet(wait_area.position+wait_area.size*Vector2(-.03,.03))
	check("captured-paths/stationary-exit-not-backdated",app._pointer_samples.all(func(x:Dictionary)->bool:return int(x.atMs)>=1000))
	var stationary_before:int=app.trace.size()
	app._set_pause("menu",true);await drain_paused()
	check("captured-paths/stationary-exit-accepted",not app.trace.slice(stationary_before).any(func(x:Dictionary)->bool:return x.get("kind")=="request_error"))
	await begin_phase("flandre",3)
	app._flush_interaction_input(true);await idle()
	var area:Rect2=app._interaction_rect()
	var row:Dictionary=app._snapshot.spell.cursorBullets.bullets[0]
	var point:Vector2=area.position+Vector2(row.position[0],row.position[1])*area.size
	var lives:int=int(app._snapshot.run.lives)
	packet(point)
	packet(Vector2(area.end.x+8,point.y))
	check("captured-paths/exit-retains-captured-hit",not app._pointer_samples.is_empty())
	app._set_pause("menu",true)
	await drain_paused()
	check("captured-paths/pause-still-settles-hit",int(app._snapshot.run.lives)==lives-1)
	await begin_phase("flandre",5)
	area=app._interaction_rect()
	var before:int=app.trace.size()
	packet(area.position+area.size*Vector2(.02,.03))
	app._clock_ms+=1000
	packet(area.position+area.size*Vector2(.03,.04))
	app._set_pause("menu",true)
	await drain_paused()
	check("captured-paths/layout-preserves-sample-order",not app.trace.slice(before).any(func(x:Dictionary)->bool:return x.get("kind")=="request_error"))
	check("captured-paths/paused-catches-display-clock",app._snapshot.timing.nowMs==1000)
	await begin_phase("flandre",3)
	app._flush_interaction_input(true);await idle()
	var phase_start:int=app._snapshot.timing.phaseStartMs
	await step_ms(90000)
	check("captured-paths/retry-same-phase-new-clock",app._snapshot.run.phaseId=="flandre-alone" and app._snapshot.timing.phaseStartMs>phase_start and app._snapshot.run.lives==2)
	check("captured-paths/retry-invalidates-layout",app._interaction_layout_key.is_empty() and app._interaction_layout_dirty)
	app._flush_interaction_input(true);await idle()
	area=app._interaction_rect()
	check("captured-paths/retry-layout-restored",is_equal_approx(float(app._save.state.cursorHazards.layoutAspect),area.size.x/area.size.y))
	var fresh_lives:int=app._snapshot.run.lives
	row=app._snapshot.spell.cursorBullets.bullets[0]
	app._deferred_cursor_release={"phaseId":"flandre-alone","phaseStartMs":phase_start,"x":row.position[0],"y":row.position[1],"dragging":false,"dragToken":1}
	await drain_paused()
	check("captured-paths/reject-old-retry-release",app._deferred_cursor_release.is_empty() and app._snapshot.run.lives==fresh_lives)
	await begin_phase("flandre",3)
	app._flush_interaction_input(true);await idle();await step_ms(3000)
	area=app._interaction_rect()
	var chosen:Vector2=Vector2(INF,INF)
	var aspect:float=area.size.x/area.size.y
	var rows:Array=app._snapshot.spell.cursorBullets.bullets
	for candidate:Dictionary in rows:
		var p:Vector2=Vector2(candidate.position[0],candidate.position[1])
		if p.x<.2 or p.x>.8 or p.y<.1 or p.y>.9:continue
		var safe:=true
		for bullet:Dictionary in rows:
			var b:Vector2=GEOMETRY.scaled(Vector2(bullet.position[0],bullet.position[1]),aspect)
			if GEOMETRY.segment_distance(b,GEOMETRY.scaled(Vector2(0,p.y),aspect),GEOMETRY.scaled(Vector2(.03,p.y),aspect))<float(bullet.radius)+.02 or b.distance_to(GEOMETRY.scaled(Vector2(.97,p.y),aspect))<float(bullet.radius)+.02:safe=false;break
		if safe:chosen=p;break
	check("captured-paths/reentry-safe-endpoints-fixture",chosen.is_finite())
	if chosen.is_finite():
		fresh_lives=app._snapshot.run.lives
		packet(area.position+area.size*Vector2(.03,chosen.y))
		packet(area.position+area.size*Vector2(-.01,chosen.y))
		packet(area.position+area.size*Vector2(.97,chosen.y))
		var breaks:int=0
		for sample:Dictionary in app._pointer_samples:if sample.get("leave",false):breaks+=1
		check("captured-paths/reentry-retains-ordered-break",breaks>=1 and not app._pointer_samples[-1].get("leave",false))
		app._set_pause("menu",true);await drain_paused()
		check("captured-paths/reentry-no-false-chord-hit",app._snapshot.run.lives==fresh_lives)

func authored_dialogue()->void:
	app._story.begin("p23-dialogue-"+current_case,bool(app._snapshot.run.practice),str(app._snapshot.run.get("campaign","main")))
	app._story.pending=["stage6_clear"]
	app._presentation_ledger.chaptersShown=[0,1,2,3,4,5]
	app._play_next_scene();await settle()
	check(current_case+"/dialogue-route",app._dialogue.visible and app._story.playing=="stage6_clear")
	app._dialogue._advance_line();await settle()
	var speaker:int=app._dialogue._slot_actors.find("reimu")
	var listener:int=app._dialogue._slot_actors.find("flandre")
	check(current_case+"/two-visible-with-depth",speaker>=0 and listener>=0 and app._dialogue._portraits[speaker].visible and app._dialogue._portraits[listener].visible and app._dialogue._portraits[speaker].z_index>app._dialogue._portraits[listener].z_index and app._dialogue._portraits[speaker].modulate.r>app._dialogue._portraits[listener].modulate.r)
	check(current_case+"/before-reveal-human",app._dialogue._slot_assets[speaker].begins_with("portrait_reimu_"))
	await capture("dialogue-bright-speaker-dim-reaction")
	app._dialogue._advance_line();await settle()
	check(current_case+"/reveal-exact-line",app._dialogue._slot_assets[speaker]=="portrait_robot_reimu_neutral")
	app._dialogue._advance_line();await settle()
	check(current_case+"/next-line-new-expression",app._dialogue._slot_assets[speaker]=="portrait_robot_reimu_surprised" and app._dialogue._portraits[speaker].texture==app._catalog.resolve_asset("portrait_robot_reimu_surprised"))
	await capture("dialogue-robot-surprised")
	app._dialogue._active=false;app._dialogue.visible=false
	app._set_pause("dialogue",false)

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out="res://../verification/tests/support/main/"
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--p23-main-out="):out=arg.trim_prefix("--p23-main-out=").trim_suffix("/")+"/"
		if arg=="--p23-screenshots":screenshots=true
		if arg=="--p23-input-only":only_input=true
	out=ProjectSettings.globalize_path(out);DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	app._view.command_requested.connect(func(command:Dictionary)->void:command_count+=1;last_command=command.duplicate(true))
	check("save/isolated",app._save_dir.contains("integration-test"))
	for resolution:Vector2i in ([] if only_input else [Vector2i(1280,720),Vector2i(1920,1080)]):
		root.size=resolution;await settle()
		for reduced:bool in [false,true]:
			current_case=str(resolution.x)+("/reduced" if reduced else "/full")
			app._settings.reduced_motion=reduced;app._view._reduced_motion=reduced
			await visuals();await authored_dialogue()
	await pointer_collisions();await release_collision(false);await release_collision(true);await captured_paths()
	FileAccess.open(out+"report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"results":checks,"observations":observations,"screenshots":shots,"scope":"Real Main/worker practice and synthetic cursor input; not full campaign or hardware acceptance"},"  "))
	print("P23_MAIN checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
