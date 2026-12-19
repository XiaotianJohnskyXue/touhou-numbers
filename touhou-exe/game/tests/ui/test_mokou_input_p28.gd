extends "res://tests/ui/test_main_p27.gd"
## Real elapsed frames deliberately advance pointer DTOs during a drag. P27's
## same-frame tests missed that immutable arithmetic was compared to hazard time.

func packet(point:Vector2,kind:String="move")->void:
	# Natural frames poll the OS cursor too; keep it at the same dispatched point.
	Input.warp_mouse(app._view.get_canvas_transform()*point)
	super.packet(point,kind)

func live_frames(milliseconds:int)->void:
	var deadline:int=Time.get_ticks_msec()+milliseconds
	while Time.get_ticks_msec()<deadline:
		await process_frame
		app._process(.004)
	await idle()

func stable_drag(index:int)->void:
	current_case="live-mokou-"+str(index)
	await begin_phase("flandre",index)
	await live_frames(50)
	var hand:Dictionary=app._snapshot.playerUnits[0].hands[0]
	var enemy:Dictionary=app._snapshot.enemyUnits[0].hands[0]
	var action:Dictionary=action_for(enemy.id,hand.id)
	check(current_case+"/legal-action",not action.is_empty())
	var operations:int=app._save.state.battle.playerOperations
	var at:int=app._clock_ms;var mark:int=app.trace.size()
	packet(center(bead(action.source)));packet(center(bead(action.source)),"down")
	await live_frames(90)
	packet(center(bead(action.source))+Vector2(14,0));await live_frames(90)
	packet(center(app._view._op_buttons[action.op]));await live_frames(90)
	check(current_case+"/gate",app._view._op==action.op)
	packet(center(bead(action.target)),"up")
	await live_frames(90);await cinema()
	check(current_case+"/clock-advanced",app._clock_ms>at+1000)
	check(current_case+"/unchanged-numbers-not-rejected",app._save.state.battle.playerOperations==operations+1)
	check(current_case+"/no-rule-error",requests_since(mark).is_empty())
	observations.append({"phase":app._snapshot.run.phaseId,"operationsBefore":operations,"operationsAfter":app._save.state.battle.playerOperations,"elapsedMs":app._clock_ms-at})

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	root.size=Vector2i(1920,1080);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await stable_drag(7);await stable_drag(9)
	FileAccess.open("res://../verification/tests/support/mokou-input.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"observations":observations},"  "))
	print("P28_LIVE_INPUT checks=",checks.size()," failures=",failures.size())
	app._audio.stop_all();app._worker.stop();app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
