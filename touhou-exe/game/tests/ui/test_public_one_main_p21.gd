extends SceneTree
## Root runs sequentially; real Main/worker/core with viewport-dispatched input.
const MAIN=preload("res://app/main.tscn")
var app:Control
var checks:Array=[]
var failures:Array[String]=[]
var observations:Array=[]
var inputs:Array=[]
var out:="res://../verification/tests/support/public-one-main/"
var current_case:="startup"
var screenshots:=false
var shots:Array[String]=[]
var command_count:=0
var last_command:Dictionary={}
var unfocused_packets:=0
func _initialize()->void:call_deferred("run")
func context()->Dictionary:
	var v:Control=app._view
	return {"case":current_case,"focus":root.has_focus(),"route":app._route,"pause":app._pause.duplicate(true),"canInteract":v._can_interact(),"side":v._boundary_side,"publicDisabled":v._source_buttons.get("one").disabled if v._source_buttons.has("one") else null,"source":v._source,"op":v._op,"target":v._target,"drag":str(v._drag),"pending":app._pending_input.duplicate(true),"worker":app._worker.is_busy(),"oneTimer":app._snapshot.get("timing",{}).get("publicOne",{}),"queue":app._snapshot.get("queuedOperation"),"arena":str(v._boundary_world_rect()),"publicMetrics":v.get("public_source_metrics"),"commandCount":command_count,"unfocusedPackets":unfocused_packets}
func check(label:String,ok:bool)->void:
	checks.append({"label":label,"passed":ok})
	if not ok:
		failures.append(label);push_error(label)
		observations.append({"failure":label,"context":context(),"lastInputs":inputs.duplicate(true)})
func settle()->void:
	for i:int in 4:await process_frame
func idle()->void:
	var end:=Time.get_ticks_msec()+60000
	while app._worker.is_busy() or not app._pending_input.is_empty():
		var reply:Dictionary=app._worker.poll()
		if not reply.is_empty():app._receive(reply)
		if not app._worker.is_busy() and not app._pending_input.is_empty():
			# Exercise Main's real held-input branch without advancing battle time.
			app._last_tick_usec=Time.get_ticks_usec()+1000000;app._process(0)
		await process_frame
		if Time.get_ticks_msec()>end:check("worker/timeout",false);return
	await settle()
func cinema()->void:
	for i:int in 100:
		if not app._pause.has("cinematic"):break
		app._cinematic_wait=0;app._advance_cinematic();await process_frame
	check(current_case+"/cinema-finished",not app._pause.has("cinematic"))
	await settle()
func practice(index:int)->bool:
	app._pause.clear();app._view._pause_reasons.clear()
	app._on_navigation("battle",{"intent":"new_practice","enemyId":"yakumo","spellIndex":index,"practiceMode":"spell" if index else "stage","difficulty":"normal"})
	await idle();await cinema()
	app._set_pause("menu",false);app._sync_battle_overlays(app._snapshot)
	if app._view._record_panel.visible:app._view._toggle_records()
	await settle()
	if DisplayServer.get_name()!="headless":root.grab_focus();await settle()
	var ready:bool=(DisplayServer.get_name()=="headless" or root.has_focus()) and app._view._can_interact()
	check(current_case+"/ready",ready);return ready
func center(control:Control)->Vector2:return control.get_global_rect().get_center()
func packet(point:Vector2,kind:String="move")->void:
	if DisplayServer.get_name()!="headless" and not root.has_focus():unfocused_packets+=1
	var event:InputEvent
	if kind=="move":event=InputEventMouseMotion.new()
	else:
		event=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=kind=="down"
	event.position=app._view.get_canvas_transform()*point;event.global_position=event.position
	var before:=context();root.push_input(event,true)
	inputs.append({"kind":kind,"world":str(point),"before":before,"after":context()})
	while inputs.size()>12:inputs.pop_front()
func travel(point:Vector2)->void:
	var v:Control=app._view
	if v.boundary_active() and v._boundary_side!=0:
		var arena:Rect2=v._boundary_world_rect()
		var desired:int=v.BOUNDARY.side_of(point,arena)
		if desired!=v._boundary_side:
			# Reach the current-side edge through a horizontal safe corridor. No
			# invisible seam chord may select an intermediate operator.
			var y:float=v._boundary_last.y if v._boundary_last.is_finite() else point.y
			var x:float=arena.position.x+45 if v._boundary_side<0 else arena.end.x-45
			packet(Vector2(x,y));packet(Vector2(arena.position.x+1 if v._boundary_side<0 else arena.end.x-1,y))
	packet(point)
func select_legal_one(avoid_seal:bool=false)->Dictionary:
	for key:String in app._previews:
		var ids:=key.split("|");var preview:Dictionary=app._previews[key]
		if ids.size()!=3 or ids[0]!="one" or not ids[1].begins_with("p-") or not preview.get("legal",false):continue
		if avoid_seal and (preview.get("sealed",false) or int(preview.get("value",0))==9):continue
		return {"type":"operate","source":"one","target":ids[1],"op":ids[2]}
	return {}
func queue_visual(label:String)->void:
	var lines:Control=app._fx._intent_lines
	var state:Dictionary=lines.debug_visual_state()
	var paths:Array=state.paths
	check(label+"/visible-layer",lines.is_visible_in_tree())
	check(label+"/one-queue-beam",paths.size()==1)
	if paths.size()!=1:return
	var path:Dictionary=paths[0];var timing:Dictionary=app._snapshot.timing
	var expected_ready:=maxi(int(timing.player.readyAtMs),int(timing.publicOne.readyAtMs))
	check(label+"/waits-for-both-timers",int(path.readyAtMs)==expected_ready)
	var hands:Dictionary=app._view.get_hand_rects(lines)
	check(label+"/starts-at-public-one",hands.has("one") and Vector2(path.points[0]).distance_to(hands.one.get_center())<.1)
	check(label+"/has-renderable-segments",not path.get("segments",[]).is_empty())
	if app._view.boundary_active():
		var arena:Rect2=app._view.boundary_rect(lines)
		var valid:=true
		for segment:PackedVector2Array in path.get("segments",[]):
			for i:int in range(1,segment.size()):valid=valid and app._view.BOUNDARY.side_of(segment[i-1],arena)==app._view.BOUNDARY.side_of(segment[i],arena)
		check(label+"/no-wall-chord",valid)
	var now:float=timing.nowMs
	var levels:Array=[]
	for at:float in [now,(now+expected_ready)*.5,float(expected_ready)]:
		app._fx.advance_timing(at);levels.append(lines.debug_visual_state().paths[0].intensity)
	check(label+"/beam-brightens-to-ready",float(levels[0])<float(levels[1]) and float(levels[1])<float(levels[2]) and is_equal_approx(float(levels[2]),1.0))
	app._fx.advance_timing(now)
	check(label+"/public-one-remains-enabled",not app._view._source_buttons.one.disabled)
	observations.append({"label":label,"path":str(path),"intensityLevels":levels,"bothReadyAtMs":expected_ready})
func queue_screenshots(label:String)->void:
	if not screenshots or DisplayServer.get_name()=="headless" or not app._view.boundary_active():return
	var paths:Array=app._fx._intent_lines.debug_visual_state().paths
	if paths.size()!=1:return
	var core_queue:Variant=app._save.state.get("queuedOperation")
	check(label+"/screenshot-core-queue-present",core_queue is Dictionary)
	if not core_queue is Dictionary:return
	core_queue=core_queue.duplicate(true)
	var core_clock:int=app._clock_ms
	var original:Dictionary=app._snapshot.duplicate(true)
	var projected:Dictionary=original.duplicate(true)
	var timing:Dictionary=projected.timing
	var middle:float=float(paths[0].readyAtMs)-float(paths[0].periodMs)*.5
	# Presentation-only half-cooldown view. Never advance the core to create a
	# screenshot: that could let an enemy alter or invalidate the stored formula.
	timing.nowMs=middle
	timing.elapsedMs=maxf(0,middle-float(timing.phaseStartMs))
	timing.remainingMs=maxf(0,float(timing.phaseLimitMs)-float(timing.elapsedMs))
	for key:String in ["player","publicOne"]:
		timing[key].remainingMs=maxf(0,float(timing[key].readyAtMs)-middle)
		timing[key].ready=timing[key].remainingMs==0
	for enemy:Dictionary in timing.get("enemies",[]):enemy.remainingMs=maxf(0,float(enemy.readyAtMs)-middle)
	var original_reduced:bool=app._settings.reduced_motion
	for reduced:bool in [false,true]:
		app._settings.reduced_motion=reduced
		app._view.show_countdown(timing,projected.get("score",{}))
		app._fx.show_snapshot(projected,app._view.get_hand_rects(app._fx),reduced,app._view.get_operator_rects(app._fx))
		app._sync_boundary_visuals();await settle()
		app._fx.advance_timing(middle)
		var rendered:Array=app._fx._intent_lines.debug_visual_state().paths
		check(label+"/half-progress-"+str(reduced),rendered.size()==1 and is_equal_approx(float(rendered[0].progress),.5))
		RenderingServer.force_draw(false)
		var filename:=label.replace("/","-")+"-queue-half-"+("reduced" if reduced else "normal")+".png"
		var error:=root.get_texture().get_image().save_png(out+filename)
		check(label+"/screenshot-"+str(reduced),error==OK)
		if error==OK:shots.append(filename)
	app._settings.reduced_motion=original_reduced
	app._view.show_countdown(original.timing,original.get("score",{}))
	app._fx.show_snapshot(original,app._view.get_hand_rects(app._fx),original_reduced,app._view.get_operator_rects(app._fx))
	app._sync_boundary_visuals();await settle()
	check(label+"/screenshots-preserve-core",app._clock_ms==core_clock and app._save.state.get("queuedOperation")==core_queue)
	observations.append({"label":label+"/screenshot-projection","presentationNowMs":middle,"coreNowMs":core_clock,"progress":.5,"intensity":.56})
func draw(action:Dictionary,label:String,clicks:bool=false,busy_release:bool=false)->bool:
	# Screenshot/file waits may allow another desktop window to receive focus.
	# Establish the precondition before each sequence; never reacquire halfway
	# through a held drag or silently retry a failed sequence.
	if DisplayServer.get_name()!="headless":
		root.grab_focus();await process_frame;await process_frame
	var focused:bool=DisplayServer.get_name()=="headless" or root.has_focus()
	check(label+"/focused-before-input",focused)
	if not focused:return false
	check(label+"/legal-action",not action.is_empty())
	if action.is_empty():return false
	var commands_before:=command_count
	var unfocused_before:=unfocused_packets
	var v:Control=app._view;v._clear_selection();v._suppress_click_until=0
	var source:=center(v._source_buttons.one);var op:=center(v._op_buttons[action.op]);var target:=center(v._hand_buttons[action.target])
	travel(source);packet(source,"down")
	if clicks:packet(source,"up")
	else:check(label+"/source-drag",not v._drag.is_empty())
	travel(op)
	if clicks:packet(op,"down");packet(op,"up")
	check(label+"/operator",v._source=="one" and v._op==action.op)
	travel(target)
	if clicks:packet(target,"down")
	if busy_release:
		app._submit({"kind":"step","atMs":app._clock_ms})
		check(label+"/worker-busy-before-release",app._worker.is_busy())
	packet(target,"up")
	if busy_release:check(label+"/held-in-main",not app._pending_input.is_empty())
	check(label+"/live-cleared",v._drag.is_empty() and v._source.is_empty())
	check(label+"/focused-through-input",unfocused_packets==unfocused_before)
	var emitted:bool=command_count==commands_before+1 and last_command.get("action")==action
	check(label+"/fresh-ui-submission",emitted)
	await idle();await cinema()
	return emitted and unfocused_packets==unfocused_before
func case(index:int,label:String)->void:
	current_case=label
	if not await practice(index):return
	var initial:int=app._save.state.battle.playerOperations
	if not await draw(select_legal_one(true),label+"/first"):return
	check(label+"/first-executed",app._save.state.battle.playerOperations==initial+1)
	check(label+"/one-on-cooldown",app._view._public_one_remaining()>0)
	var second:=select_legal_one()
	if not await draw(second,label+"/cooldown"):return
	var queue:Variant=app._snapshot.get("queuedOperation")
	check(label+"/core-queue",queue is Dictionary and queue.get("action")==second)
	check(label+"/not-executed-early",app._save.state.battle.playerOperations==initial+1)
	queue_visual(label+"/queue-fx")
	await queue_screenshots(label)
	if not await draw(second,label+"/click-replace",true):return
	check(label+"/click-core-queue",app._snapshot.get("queuedOperation") is Dictionary and app._snapshot.queuedOperation.action==second)
	if not await draw(second,label+"/busy-release",false,true):return
	check(label+"/busy-core-queue",app._snapshot.get("queuedOperation") is Dictionary and app._snapshot.queuedOperation.action==second)
	var saved:Variant=app._save.state.get("queuedOperation")
	app._set_pause("menu",true);app._set_pause("menu",false)
	check(label+"/pause-preserves-queue",app._save.state.get("queuedOperation")==saved)
	app._view._toggle_records();await settle()
	check(label+"/record-resize-preserves-queue",app._save.state.get("queuedOperation")==saved)
	queue_visual(label+"/records-queue-fx")
	app._view._toggle_records();await settle()
	observations.append({"label":label,"final":context()})
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if not "--integration-test" in args:push_error("Requires root's exclusive Main slot and --integration-test");quit(2);return
	for arg:String in args:
		if arg.begins_with("--p21-main-out="):out=arg.trim_prefix("--p21-main-out=").trim_suffix("/")+"/"
		if arg=="--p21-main-screenshots":screenshots=true
	out=ProjectSettings.globalize_path(out);DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	app._view.command_requested.connect(func(command:Dictionary)->void:
		if command.get("kind")=="submit_operation":command_count+=1;last_command=command.duplicate(true))
	check("save/integration-isolation",app._save_dir.contains("integration-test"))
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await settle()
		await case(0,str(resolution.x)+"/ordinary");await case(1,str(resolution.x)+"/periodic")
	var report:Dictionary={"passed":failures.is_empty(),"checks":checks.size(),"failures":failures,"results":checks,"observations":observations,"screenshots":shots,"display":DisplayServer.get_name(),"scope":"real Main/worker/core, synthetic viewport packets, no OS/human sampling"}
	FileAccess.open(out+("headless.json" if DisplayServer.get_name()=="headless" else "gpu.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("P21_PUBLIC_ONE_MAIN ",JSON.stringify(report))
	app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout
	app.queue_free();await process_frame;await process_frame;quit(0 if failures.is_empty() else 1)
