extends "res://tests/ui/test_mokou_input_p28.gd"

func click_control(control:Control)->void:
	var point:Vector2=control.get_global_rect().get_center()
	packet(point);packet(point,"down");await process_frame;packet(point,"up");await settle()

func check_pause(label:String)->void:
	app._dialogue._advance_line();await settle()
	var index:int=app._dialogue._line_index
	var text:String=app._dialogue._text.text
	app._on_navigation("battle",{"intent":"pause"});await settle()
	check(label+"/pause-visible",app._pause_panel.visible)
	await click_control(app._pause_panel._buttons[0])
	check(label+"/mouse-resume-closes-menu",not app._pause_panel.visible and not app._pause.has("menu"))
	check(label+"/same-line",app._dialogue._line_index==index and app._dialogue._text.text==text)
	check(label+"/dialogue-still-visible",app._dialogue.visible and not app._view.visible and app._pause.has("dialogue"))
	if app._pause.has("menu"):app._on_pause_action("resume");await settle()
	app._on_navigation("battle",{"intent":"pause"});await settle()
	app._on_pause_action("settings");await settle()
	var hidden_line:int=app._dialogue._line_index
	packet(Vector2(1000,500),"down");packet(Vector2(1000,500),"up");await settle()
	check(label+"/hidden-dialogue-ignores-settings-click",app._dialogue._line_index==hidden_line)
	app._on_navigation("battle",{"intent":"pause_return"});await settle()
	index=app._dialogue._line_index;text=app._dialogue._text.text
	var key:=InputEventKey.new();key.keycode=KEY_ENTER;key.pressed=true;root.push_input(key,true);await settle()
	key=InputEventKey.new();key.keycode=KEY_ENTER;key.pressed=false;root.push_input(key,true);await settle()
	check(label+"/keyboard-resume-same-line",not app._pause_panel.visible and app._dialogue._line_index==index and app._dialogue._text.text==text)
	check(label+"/resume-no-clock-charge",app._clock_ms==0)

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	root.borderless=true;root.position=Vector2i.ZERO
	root.size=Vector2i(1920,1080);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	app._pause.clear();app._view._pause_reasons.clear()
	app._on_navigation("battle",{"intent":"new_practice","enemyId":"flandre","spellIndex":7,"practiceMode":"spell","difficulty":"normal"})
	await idle();await cinema();await settle()
	check("practice/first-intro",app._dialogue.visible)
	await check_pause("practice")
	app._dialogue.skip_scene();await settle()
	app._on_navigation("battle",{"intent":"new_run","difficulty":"normal"})
	await idle();await cinema();await settle()
	await check_pause("main")
	var report={"checks":checks.size(),"failures":failures,"observations":observations}
	FileAccess.open("res://../verification/tests/support/pause-dialogue.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("P29_PAUSE checks=",checks.size()," failures=",failures.size())
	# Audio playback is retired on the mixer thread; uncapped headless frames are not a fence.
	app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout
	app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
