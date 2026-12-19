extends SceneTree
const VIEW = preload("res://ui/game_view.gd")
const PANEL = preload("res://ui/pause_panel.gd")
const CATALOG = preload("res://app/asset_catalog.gd")
const B = preload("res://core/tn_battle_service.gd")
const C = preload("res://core/tn_content.gd")
const BULLETS = preload("res://ui/cursor_bullets.gd")
var out := "res://../verification/tests/support/"
var screenshots := false
var view: Control
var panel: Control
var bullets: Control
var catalog: RefCounted
var checks: Array = []
var failures: Array = []
var shots: Array = []
var actions: Array = []
var navs: Array = []
func _initialize() -> void: call_deferred("run")
func check(label: String, ok: bool) -> void:
	checks.append({"label": label, "passed": ok})
	if not ok: failures.append(label); push_error(label)
func frames(count: int = 4) -> void:
	for i: int in count: await process_frame
func service(index: int, enemy: String = "rumia"):
	var s = B.new()
	s.configure({"version": C.VERSION, "rules": C.RULES, "pacing": C.PACING, "timing": C.TIMING, "operations": C.OPERATIONS, "bomb": C.BOMB, "difficulties": C.DIFFICULTIES, "encounters": C.ENCOUNTERS})
	check(enemy + str(index) + "/public-fixture", s.new_practice({"enemyId": enemy, "spellIndex": index, "practiceMode": "stage" if index % 2 == 0 else "spell", "difficulty": "normal", "seed": 20261111}).get("ok", false))
	return s
func key(code: Key) -> void:
	var event := InputEventKey.new(); event.keycode = code; event.pressed = true
	root.push_input(event, true)
	event = InputEventKey.new(); event.keycode = code; event.pressed = false
	root.push_input(event, true)
func shot(name: String) -> void:
	if not screenshots or DisplayServer.get_name() == "headless": return
	await frames(); RenderingServer.force_draw(false)
	check(name + "/capture", root.get_texture().get_image().save_png(out + name + ".png") == OK)
	shots.append(name + ".png")
func menu_test(prefix: String, reduced: bool) -> void:
	view.show_route("title",{"reduced_motion":reduced}); await frames()
	check(prefix+"/no-continue",view.find_child("ContinueRun",true,false)==null)
	check(prefix+"/paper-fullscreen",view._menu_paper.get_global_rect()==view.get_global_rect())
	await shot(prefix+"-title")
	view.show_route("difficulty"); await frames()
	check(prefix+"/rank-art",view.find_child("RankComposition",true,false)!=null)
	check(prefix+"/rank-four+back",view._menu_buttons.size()==5)
	check(prefix+"/rank-no-card-background",view._menu_buttons[0].get_theme_stylebox("normal") is StyleBoxEmpty)
	check(prefix+"/normal-selected",root.gui_get_focus_owner().name=="Difficulty_normal")
	await shot(prefix+"-difficulty")
	key(KEY_DOWN); key(KEY_ENTER)
	check(prefix+"/rank-keyboard-start",navs[-1].options.get("difficulty")=="hard")
	view.show_route("extra"); await frames()
	check(prefix+"/extra-only-start-and-back",view._menu_buttons.size()==2)
	for b: Button in view._menu_buttons: check(prefix+"/no-extra-save-practice",not "存档" in b.text and not "练习" in b.text)
	view.show_route("practice"); await frames()
	check(prefix+"/practice-main-only",view._practice_campaign=="main")
func pause_test(prefix: String) -> void:
	view.show_route("battle"); view.show_snapshot(service(0).get_snapshot()); await frames()
	view.set_paused(true,"menu")
	for context: Dictionary in [{"campaign":"main"},{"campaign":"extra"},{"campaign":"main","practice":true,"practiceMode":"stage"},{"campaign":"main","practice":true,"practiceMode":"spell"}]:
		context.merge({"subtitle":"光明与黑暗","difficulty":"NORMAL","lives":3,"bombs":3})
		panel.show_pause(context,catalog.resolve_asset); await frames()
		var available: Array = panel.presentation_state().actions
		check(prefix+"/restart-present", "restart" in available)
		check(prefix+"/practice-return-mode",("practice" in available)==(context.get("practice",false) and context.get("practiceMode")=="stage"))
		check(prefix+"/spell-return-mode",("spell_practice" in available)==(context.get("practice",false) and context.get("practiceMode")=="spell"))
		check(prefix+"/pause-fits",panel._buttons[5].get_global_rect().end.y<view.size.y)
		key(KEY_DOWN); key(KEY_ENTER)
		check(prefix+"/restart-keyboard",actions[-1]=="restart")
		await shot(prefix+"-pause-"+str(context.get("practiceMode",context.campaign)))
		panel.close_pause()
	view.set_paused(false,"menu")
	for button: Control in view._source_buttons.values(): check(prefix+"/source-no-tooltip",button.tooltip_text.is_empty())
	for button: Control in view._hand_buttons.values(): check(prefix+"/hand-no-tooltip",button.tooltip_text.is_empty())
	for button: Control in view._op_buttons.values(): check(prefix+"/op-no-tooltip",button.tooltip_text.is_empty())
func mechanics_test(prefix: String, reduced: bool) -> void:
	view.show_route("battle",{"reduced_motion":reduced})
	var alone = service(3,"flandre")
	var snap: Dictionary = alone.get_snapshot()
	view.show_snapshot(snap); await frames(10)
	check(prefix+"/doll-public-unit",snap.enemyUnits.size()==1 and snap.enemyUnits[0].character=="doll")
	check(prefix+"/alone-no-public1",not view._source_buttons.has("one"))
	var doll: Control = view._hand_buttons.get("e-doll-l")
	check(prefix+"/doll-no-seal-target",doll!=null and doll.target_label.text.is_empty() and doll.status_label.text=="可改写")
	await shot(prefix+"-doll")
	# Representation fixture for the core's 3-second public lock, no core mutation.
	var locked: Dictionary = snap.duplicate(true)
	locked.spell.cursorBullets.blockedUntilMs = int(snap.timing.nowMs)+16667
	view.show_snapshot(locked)
	check(prefix+"/hit-lock-no-new-drag",not view._can_interact())
	var locked_bead: Control = view._hand_buttons[locked.playerUnits[0].hands[0].id]
	var press := InputEventMouseButton.new()
	press.position = view.get_canvas_transform()*locked_bead.get_global_rect().get_center()
	press.global_position = press.position; press.button_index = MOUSE_BUTTON_LEFT; press.pressed = true
	root.push_input(press,true)
	check(prefix+"/hit-lock-not-mislabelled-sealed",view._status.text.begins_with("暂时无法连线"))
	var maze = service(5,"flandre")
	var maze_snap: Dictionary = maze.get_snapshot()
	view.show_snapshot(maze_snap); await frames()
	bullets.sync_snapshot(maze_snap,view.battlefield_rect(bullets).grow(-30),reduced)
	bullets.advance_timing(float(maze_snap.timing.nowMs)+22000)
	check(prefix+"/maze-continuous",bullets.debug_visual_state().ribbonCount==4 and bullets.debug_visual_state().rows.is_empty())
	check(prefix+"/maze-bounded-render",bullets.get_child_count()==5 and bullets._ribbon_root.get_child_count()==16)
	for pair: Dictionary in bullets._ribbon_nodes.slice(0,4):
		check(prefix+"/ribbon-core-geometry",pair.under.visible and pair.under.points.size()==25 and pair.beads.points==pair.under.points)
	await shot(prefix+"-maze")
	bullets.cancel_all()
	check(prefix+"/ribbons-clear",not bullets.visible and not bullets._ribbon_nodes[0].under.visible)
	var dream = service(5,"satori")
	var dream_snap: Dictionary = dream.get_snapshot()
	view.show_snapshot(dream_snap); view.resume_battle_layout(); await frames(10)
	check(prefix+"/dream-active",view.dream_layout_state().active)
	var ids: Dictionary = view._hand_buttons.duplicate()
	var before: Vector2 = view._op_buttons.add.global_position
	view.advance_dream_motion(float(dream_snap.timing.nowMs)+6000)
	check(prefix+"/dream-orbit",before.distance_to(view._op_buttons.add.global_position)>10)
	check(prefix+"/dream-stable-hand-nodes",ids==view._hand_buttons)
	for row: Dictionary in dream_snap.spell.dreamNumbers.numbers:
		var bead: Control = view._hand_buttons[row.handId]
		var was_visible: bool = bead.visible
		bead.hide()
		check(prefix+"/hidden-dream-no-target-"+row.handId,view._hand_at(bead.global_position+bead.size*.5)!=row.handId)
		bead.visible = was_visible
	await shot(prefix+"-dream")
	view.finish_dream_presentation(); await frames()
	check(prefix+"/dream-authors-return-without-fake-hands",view.dream_layout_state().returnedActors and view._dream_return_actors.get_child_count()==4 and not view._enemy_row.visible)
	check(prefix+"/dream-player-bottom-before-dialogue",view._player_row.get_child_count()==1 and not view.dream_layout_state().active)
	await shot(prefix+"-dream-return")
	view.prepare_dialogue_layout(); await frames()
	check(prefix+"/dream-restored-before-dialogue",not view.dream_layout_state().active and view._player_row.get_child_count()==1 and view._op_row.get_child_count()==4)
	view.resume_battle_layout(); await frames()
	check(prefix+"/dream-resume",view.dream_layout_state().active)
	view.show_snapshot(service(0).get_snapshot()); await frames()
	check(prefix+"/dream-exit-no-residue",not view.dream_layout_state().active and not view._dream_layer.visible)
func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=").trim_suffix("/") + "/"
		if arg == "--screenshots": screenshots = true
	out = ProjectSettings.globalize_path(out); DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280,720); root.content_scale_size = Vector2i(1920,1080); root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	catalog = CATALOG.new(); catalog.load_catalog()
	view = VIEW.new(); root.add_child(view); view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); view.bind_assets(catalog.resolve_asset)
	view.navigation_requested.connect(func(route: String, options: Dictionary) -> void: navs.append({"route":route,"options":options}))
	bullets = BULLETS.new(); root.add_child(bullets)
	panel = PANEL.new(); root.add_child(panel); panel.action_requested.connect(func(action: String) -> void: actions.append(action))
	await frames()
	for resolution: Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = resolution; await frames()
		for reduced: bool in [false,true]:
			var prefix := str(resolution.x)+("-reduced" if reduced else "-full")
			await menu_test(prefix,reduced); await pause_test(prefix); await mechanics_test(prefix,reduced)
	FileAccess.open(out+"report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"screenshots":shots,"scope":"Isolated real public core snapshots + UI inputs; no Main or save mutation"},"  "))
	print("P26_CLIENT checks=",checks.size()," failures=",failures.size())
	view.queue_free(); panel.queue_free(); bullets.queue_free(); await frames(2); quit(0 if failures.is_empty() else 1)
