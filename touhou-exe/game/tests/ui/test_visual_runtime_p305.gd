extends "res://tests/ui/test_main_p30.gd"
## Real renderer, both accepted viewport sizes and both reduced-motion modes.
func capture(label: String) -> void:
	await settle()
	RenderingServer.force_draw(false)
	# Wait for presentation, then read pixels at the actual window resolution.
	# Texture metadata can describe design coordinates; Image dimensions cannot.
	await create_timer(.15).timeout
	var native: Image = root.get_texture().get_image()
	var filename: String = current_case + "-" + label + ".png"
	check(current_case + "/native-pixel-size", native.get_size() == root.size)
	check(label + "/capture", native.save_png(out + filename) == OK)
	shots.append(filename)

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Visual runtime acceptance requires --gpu")
		quit(2)
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=") + "/"
	screenshots = true
	root.borderless = true
	root.position = Vector2i.ZERO
	app = MAIN.instantiate()
	root.add_child(app)
	await settle()
	app.set_process(false)
	for dimensions: Vector2i in [Vector2i(1280,720), Vector2i(1920,1080)]:
		root.size = dimensions
		# Match project.godot: 1920x1080 design coordinates in both window sizes.
		# Shrinking the design canvas itself tests an unsupported layout instead.
		root.content_scale_size = Vector2i(1920,1080)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		await settle()
		for reduced: bool in [false, true]:
			current_case = "%dx%d-%s" % [dimensions.x, dimensions.y, "reduced" if reduced else "full"]
			app._settings.reduced_motion = reduced
			await begin_phase("flandre",15)
			await step_ms(750)
			app._sync_battle_overlays(app._snapshot)
			check(current_case + "/actual-window-size", root.size == dimensions and root.content_scale_size == Vector2i(1920,1080))
			await capture("bonus-geometry")
			var status: Dictionary = app._p28.debug_state()
			check(current_case + "/three-live-projectile-types", status.projectiles >= 3)
			check(current_case + "/cached-feathers-and-wings", status.cachedProjectileGeometry >= 2 and status.cachedProjectileGeometry <= 32)
			var builds: int = status.projectileGeometryBuilds
			for frame: int in 6:
				app._p28.queue_redraw()
				await process_frame
			check(current_case + "/steady-redraw-reuses-geometry", app._p28.debug_state().projectileGeometryBuilds == builds)
			app._on_navigation("title",{})
			await settle()
			check(current_case + "/menu-clears-projectiles", not app._p28.visible and app._p28.debug_state().cachedProjectileGeometry == 0)
			await capture("returned-menu")
	var report := {"passed":failures.is_empty(),"checks":checks.size(),"failures":failures,"assertions":checks,"screenshots":shots,"captureMethod":"GPU readback; Image dimensions checked against Window.size at 1:1 pixels; no screenshot resizing"}
	FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("P305_VISUAL ",JSON.stringify(report))
	app._audio.stop_all()
	app._worker.stop()
	await create_timer(.3).timeout
	app.queue_free()
	await settle()
	quit(0 if failures.is_empty() else 1)
