extends "res://tests/ui/test_pause_dialogue_p29.gd"
## Sequential Main regression. Uses integration-test only, restoring its settings.
const SETTINGS_PATH := "user://integration-test/settings.json"
var _previous_settings: PackedByteArray
var _had_settings := false
var _real_window_modes := false

func write_settings(value: Variant) -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()

func saved_settings() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))

func send_f11(pressed: bool = true, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F11
	event.physical_keycode = KEY_F11
	event.pressed = pressed
	event.echo = echo
	root.push_input(event, true)
	await settle()

func check_window(label: String, fullscreen: bool) -> void:
	if not _real_window_modes:
		return
	# Window-manager transitions need wall time, not uncapped headless frames.
	await create_timer(.25).timeout
	var expected := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	check(label, DisplayServer.window_get_mode() == expected)

func start_app() -> void:
	app = MAIN.instantiate()
	root.add_child(app)
	await settle()
	app.set_process(false)

func stop_app() -> void:
	app._audio.stop_all()
	app._worker.stop()
	await create_timer(.3).timeout
	app.queue_free()
	await settle()

func settings_layout() -> void:
	for dimensions: Vector2i in [Vector2i(1280,720), Vector2i(1920,1080)]:
		root.size = dimensions
		for reduced: bool in [false, true]:
			app._settings.reduced_motion = reduced
			app._show_route("settings")
			await settle()
			var label := "%dx%d-%s" % [dimensions.x, dimensions.y, "reduced" if reduced else "full"]
			var toggle: CheckButton = app._view.find_child("Fullscreen", true, false)
			var back: Button = app._view.find_child("SettingsBack", true, false)
			var canvas := Rect2(Vector2.ZERO, app._view.size)
			check("layout/" + label + "/display-and-return-fit", canvas.encloses(toggle.get_global_rect()) and canvas.encloses(back.get_global_rect()))
			if DisplayServer.get_name() != "headless" and "--screenshots" in OS.get_cmdline_user_args():
				RenderingServer.force_draw(false)
				await create_timer(.15).timeout
				var pixels: Image = root.get_texture().get_image()
				var filename: String = OS.get_cmdline_user_args()[0].get_base_dir().path_join("settings-" + label + ".png")
				check("layout/" + label + "/native-pixels", pixels.get_size() == dimensions)
				check("layout/" + label + "/capture", pixels.save_png(filename) == OK)
				shots.append(filename)
	app._settings.reduced_motion = false
	app._show_route("settings")
	root.size = Vector2i(1280,720)
	await settle()

func run() -> void:
	if not "--integration-test" in OS.get_cmdline_user_args():
		quit(2)
		return
	_real_window_modes = DisplayServer.get_name() != "headless" and "--test-display-settings" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("user://integration-test/")
	_had_settings = FileAccess.file_exists(SETTINGS_PATH)
	if _had_settings:
		_previous_settings = FileAccess.get_file_as_bytes(SETTINGS_PATH)
	root.size = Vector2i(1280,720)
	root.borderless = true
	root.position = Vector2i.ZERO
	root.content_scale_size = Vector2i(1920,1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	write_settings({"Master":42.0,"Music":64.0,"reduced_motion":true})
	await start_app()
	check("old-settings/default-windowed", not app._settings.fullscreen)
	check("old-settings/retain-audio-and-motion", app._settings.Master == 42.0 and app._settings.Music == 64.0 and app._settings.reduced_motion)
	await check_window("startup/windowed-mode", false)
	for invalid: Variant in [1, 0, "true", "false", null, [], {}]:
		write_settings({"fullscreen":invalid,"reduced_motion":invalid,"Master":true,"Music":"65","SFX":-10,"UI":120})
		app._load_settings()
		check("invalid/%s/boolean-types" % str(invalid), app._settings.fullscreen is bool and not app._settings.fullscreen and app._settings.reduced_motion is bool and not app._settings.reduced_motion)
		check("invalid/%s/volume-types-and-clamping" % str(invalid), app._settings.Master == 85.0 and app._settings.Music == 65.0 and app._settings.SFX == 0.0 and app._settings.UI == 100.0)
	write_settings([])
	app._load_settings()
	check("invalid/root-shape-defaults", app._settings == app.DEFAULT_SETTINGS)
	app._on_navigation("settings", {})
	await settle()
	await settings_layout()
	# The layout fixture itself resizes a borderless window to monitor size;
	# Windows may classify that as fullscreen. Measure test isolation after
	# those fixture transitions, immediately before the display commands.
	await create_timer(.2).timeout
	var initial_mode := DisplayServer.window_get_mode()
	var toggle: CheckButton = app._view.find_child("Fullscreen", true, false)
	check("ui/fullscreen-visible-with-shortcut", toggle != null and toggle.is_visible_in_tree() and "F11" in toggle.text)
	check("ui/fullscreen-fits-design-canvas", Rect2(Vector2.ZERO, app._view.size).encloses(toggle.get_global_rect()))
	var focus: Control = toggle
	focus.grab_focus()
	toggle.button_pressed = true
	await settle()
	check("ui/toggle-updates-state-and-disk", app._settings.fullscreen and saved_settings().fullscreen)
	await check_window("ui/fullscreen-mode", true)
	await send_f11()
	await send_f11(false)
	check("f11/updates-toggle-state-and-disk", not toggle.button_pressed and not app._settings.fullscreen and not saved_settings().fullscreen)
	check("f11/preserves-page-focus", toggle == app._view.find_child("Fullscreen",true,false) and root.gui_get_focus_owner() == focus)
	await check_window("f11/windowed-mode", false)
	await send_f11(true, true)
	await send_f11(false)
	check("f11/echo-and-release-ignored", not app._settings.fullscreen)
	app._on_navigation("settings", {"intent":"setting","key":"fullscreen","value":"true"})
	app._on_navigation("settings", {"intent":"setting","key":"reduced_motion","value":1})
	app._on_navigation("settings", {"intent":"volume","bus":"Master","percent":true})
	check("invalid/navigation-rejected", not app._settings.fullscreen and not app._settings.reduced_motion and app._settings.Master == 85.0)
	toggle.button_pressed = true
	await settle()
	await stop_app()
	await start_app()
	check("restart/restores-fullscreen-setting", app._settings.fullscreen)
	await check_window("restart/restores-native-fullscreen", true)
	app._on_navigation("settings", {})
	await settle()
	toggle = app._view.find_child("Fullscreen", true, false)
	check("restart/restores-checkbox", toggle.button_pressed)
	toggle.button_pressed = false
	await settle()
	await check_window("restart/windowed-toggle", false)
	if not _real_window_modes:
		check("test-mode/desktop-window-unchanged", DisplayServer.window_get_mode() == initial_mode)
	app._on_navigation("title", {})
	app._pause.clear()
	app._view._pause_reasons.clear()
	app._on_navigation("battle", {"intent":"new_practice","enemyId":"flandre","spellIndex":7,"practiceMode":"spell","difficulty":"normal"})
	await idle()
	await cinema()
	await settle()
	check("dialogue/started", app._dialogue.visible and app._dialogue.has_current_scene())
	var line: int = app._dialogue._line_index
	var line_text: String = app._dialogue._text.text
	var revealed: int = app._dialogue._text.visible_characters
	var clock_before: int = app._clock_ms
	await send_f11()
	await send_f11(false)
	check("dialogue/f11-works-without-advance", app._settings.fullscreen and app._dialogue._line_index == line and app._dialogue._text.text == line_text)
	app._on_navigation("battle", {"intent":"pause"})
	await settle()
	await send_f11()
	await send_f11(false)
	check("pause/f11-works-with-menu-still-open", not app._settings.fullscreen and app._pause_panel.visible and app._pause.has("menu"))
	app._on_pause_action("settings")
	await settle()
	toggle = app._view.find_child("Fullscreen", true, false)
	toggle.button_pressed = true
	await settle()
	await send_f11()
	await send_f11(false)
	check("pause/settings-and-f11-sync", not toggle.button_pressed and not app._settings.fullscreen and app._route == "settings")
	var ctrl := InputEventKey.new()
	ctrl.keycode = KEY_CTRL
	ctrl.pressed = true
	Input.parse_input_event(ctrl)
	app._dialogue._process(.2)
	ctrl = InputEventKey.new()
	ctrl.keycode = KEY_CTRL
	Input.parse_input_event(ctrl)
	app._view.find_child("SettingsBack", true, false).pressed.emit()
	await settle()
	check("pause/settings-return-stays-paused", app._route == "battle" and app._pause_panel.visible and app._pause.has("menu"))
	check("pause/preserves-line-text-reveal-clock", app._dialogue._line_index == line and app._dialogue._text.text == line_text and app._dialogue._text.visible_characters == revealed and app._clock_ms == clock_before)
	app._on_pause_action("resume")
	await settle()
	check("pause/resume-same-line", app._dialogue.visible and not app._pause_panel.visible and app._dialogue._line_index == line)
	await stop_app()
	await start_app()
	check("restart/restores-windowed-setting", not app._settings.fullscreen)
	await check_window("restart/restores-native-windowed", false)
	await stop_app()
	if _had_settings:
		var previous := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		previous.store_buffer(_previous_settings)
		previous.close()
	else:
		DirAccess.remove_absolute(SETTINGS_PATH)
	var report := {"checks":checks.size(),"failures":failures,"assertions":checks,"nativeWindowModes":_real_window_modes,"screenshots":shots,"passed":failures.is_empty()}
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(report, "  "))
	print("P306_DISPLAY_SETTINGS checks=",checks.size()," failures=",failures.size()," nativeWindowModes=",_real_window_modes)
	quit(0 if failures.is_empty() else 1)
