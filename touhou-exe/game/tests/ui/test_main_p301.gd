extends "res://tests/ui/test_main_p30.gd"

func run()->void:
	if not "--integration-test" in OS.get_cmdline_user_args():quit(2);return
	out=ProjectSettings.globalize_path("res://../verification/tests/support/main/");DirAccess.make_dir_recursive_absolute(out);screenshots=true
	root.borderless=true;root.position=Vector2i.ZERO;root.size=Vector2i(1920,1080);root.content_scale_size=root.size;root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	app=MAIN.instantiate();root.add_child(app);await settle();app.set_process(false)
	await stable_drag(7);await stable_drag(9);await p29_early_mechanisms();await p28_maze()
	await p30_puppets();await volcano_input();await p30_fate();await p30_pictures()
	check("session/no-rule-request-errors",requests_since(0).is_empty())
	FileAccess.open("res://../verification/tests/support/main.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"evidence":input_evidence,"observations":observations,"screenshots":shots},"  "))
	print("P301_MAIN checks=",checks.size()," failures=",failures.size())
	# Audio playback is retired on the mixer thread; uncapped headless frames are not a fence.
	app._audio.stop_all();app._worker.stop();await create_timer(.3).timeout
	app.queue_free();await settle();quit(0 if failures.is_empty() else 1)
