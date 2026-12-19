extends "res://tests/ui/test_main_p30.gd"

func current_music()->String:
	var audio=app._audio
	return audio._music_ids[audio._target_slot] if audio._target_slot>=0 else ""

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	screenshots=false;current_case="music-route"
	await begin_phase("rumia",1)
	check("battle/rumia-track",current_music()=="bgm_rumia")
	for i:int in 2:
		app._on_command({"kind":"bomb"});await idle();await cinema();await settle()
	check("spell/real-win",app._snapshot.run.phase=="won")
	check("spell/result-shown",app._route=="result")
	app._on_navigation("spell_practice",{});await settle()
	check("spell/result-to-selection-title-track",current_music()=="bgm_title")
	app._on_navigation("title",{});await settle()
	check("spell/selection-to-start-title-track",current_music()=="bgm_title")
	for route:String in ["title","practice","spell_practice","difficulty","score"]:
		app._audio.play_music("bgm_sakuya",0)
		app._on_navigation(route,{});await settle()
		check("menus/"+route,current_music()=="bgm_title")
	app._on_navigation("music_room",{})
	app._on_navigation("music_room",{"intent":"music_preview","assetId":"bgm_yakumo"})
	check("music-room/preview",current_music()=="bgm_yakumo")
	app._on_navigation("title",{})
	check("music-room/exit",current_music()=="bgm_title")
	app._on_navigation("music_room",{"intent":"music_preview","assetId":"bgm_yakumo"})
	check("music-room/late-preview-ignored",current_music()=="bgm_title")
	app._dialogue.music_requested.emit("bgm_flandre")
	check("dialogue/offscreen-music-ignored",current_music()=="bgm_title")
	app._on_navigation("settings",{});await settle()
	var back:Button=app._view.find_child("SettingsBack",true,false)
	check("settings/terminal-old-snapshot-title-return",back!=null and back.text=="返回标题")
	back.pressed.emit();await settle()
	check("settings/terminal-does-not-reopen-result",app._route=="title")
	await begin_phase("rumia",1)
	app._on_navigation("title",{});await idle();await settle()
	var clock_before:int=app._clock_ms
	app._on_navigation("settings",{});await settle()
	back=app._view.find_child("SettingsBack",true,false)
	check("settings/abandoned-old-snapshot-title-return",back!=null and back.text=="返回标题")
	back.pressed.emit();await settle()
	check("settings/no-revive-abandoned-battle",app._route=="title" and app._clock_ms==clock_before)
	app._on_navigation("settings",{});await settle()
	var escape:=InputEventKey.new();escape.keycode=KEY_ESCAPE;escape.pressed=true
	app._view._menu_key(escape);await settle()
	check("settings/escape-same-destination",app._route=="title")
	FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"assertions":checks},"  "))
	print("P303_ROUTES checks=",checks.size()," failures=",failures.size())
	# Audio playback is retired on the mixer thread; uncapped headless frames are not a fence.
	app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout
	app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
