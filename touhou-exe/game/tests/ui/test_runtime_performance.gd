extends "res://tests/ui/test_main_p30.gd"
func stats(values:Array)->Dictionary:
	values.sort();return {"frames":values.size(),"p95":values[int(values.size()*.95)],"max":values[-1]}
func run()->void:
	if DisplayServer.get_name()=="headless":push_error("Performance checks require actual rendering");quit(2);return
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	root.borderless=true;root.position=Vector2i.ZERO
	root.size=Vector2i(1920,1080);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	var samples:Array=[]
	for index:int in [3,5,9,15]:
		var mark:int=app.trace.size();await begin_phase("flandre",index);await step_ms(2500)
		var initial:int=app._clock_ms;var frames:Array=[];var calls:Array=[]
		var started:int=Time.get_ticks_usec();var previous:int=started;var ticks:int=0
		while Time.get_ticks_usec()-started<3000000:
			await process_frame
			var now:int=Time.get_ticks_usec();var dt:float=(now-previous)/1000000.0;previous=now
			var elapsed:float=(now-started)/1000000.0;var area:Rect2=app._interaction_rect()
			packet(area.position+area.size*Vector2(.5+.36*sin(elapsed*2.8),.5+.28*cos(elapsed*1.9)))
			var before:int=Time.get_ticks_usec();app._process(dt)
			if ticks>20:frames.append(dt*1000);calls.append((Time.get_ticks_usec()-before)/1000.0)
			ticks+=1
		await idle()
		check("clock-progress/"+str(index),app._clock_ms-initial>10000)
		check("input-no-errors/"+str(index),requests_since(mark).is_empty())
		samples.append({"phase":app._snapshot.run.phaseId,"viewport":"1920x1080","seconds":3,"frameMs":stats(frames),"mainProcessMs":stats(calls),"clockAdvance":app._clock_ms-initial,"pause":app._pause,"errors":requests_since(mark)})
	var tag:String="before" if "--before" in OS.get_cmdline_user_args() else "after"
	FileAccess.open("res://../verification/tests/support/performance-"+tag+".json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"passed":failures.is_empty(),"samples":samples,"failures":failures,"gpu":RenderingServer.get_video_adapter_name(),"scope":"Current Windows machine; moving pointer, 3 seconds per phase, 1920x1080 full effects. Frame intervals include scheduling and GPU; not a campaign or multi-device benchmark."},"  "))
	print("RUNTIME_PERF ",JSON.stringify(samples));app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout;app.queue_free();await settle();quit(0 if failures.is_empty() else 1)

