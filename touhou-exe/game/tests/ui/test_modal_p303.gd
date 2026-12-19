extends SceneTree
## Component regression: does not instantiate Main or touch shared save data.
const Chapter = preload("res://ui/chapter_view.gd")
const Tutorial = preload("res://ui/tutorial_view.gd")
var checks: Array = []
var failures: Array = []
var chapter_done: int = 0
var tutorial_done: int = 0

func _initialize() -> void:
	call_deferred("run")

func verify(ok: bool, label: String) -> void:
	checks.append({"passed":ok,"check":label})
	if not ok: failures.append(label)

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func block(control: Control, blocked: bool) -> void:
	if control.has_method("set_modal_blocked"):control.set_modal_blocked(blocked)

func run() -> void:
	root.size = Vector2i(1280,720)
	var resolve := func(_id: String) -> Resource: return null
	var chapter = Chapter.new()
	root.add_child(chapter)
	chapter.dismissed.connect(func() -> void: chapter_done += 1)
	chapter.show_chapter(0,resolve)
	chapter.hide()
	chapter._input(key(KEY_ENTER))
	verify(chapter._active and chapter_done == 0,"hidden chapter ignores Enter without requiring caller block")
	chapter.clear()
	chapter.show_chapter(0,resolve)
	block(chapter,true)
	var click := InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true
	chapter._input(click)
	verify(chapter._active and chapter_done == 0,"visible chapter behind pause ignores mouse-down")
	block(chapter,false)
	chapter._input(key(KEY_ENTER))
	verify(not chapter._active and chapter_done == 1,"chapter resumes and dismisses once")
	chapter.queue_free()

	var tutorial = Tutorial.new()
	root.add_child(tutorial)
	tutorial.set_process(false)
	tutorial.completed.connect(func(_skipped: bool) -> void: tutorial_done += 1)
	tutorial.show_lesson(6,resolve)
	tutorial._choose_hand("player")
	tutorial._choose_op("add")
	tutorial._operate("enemy")
	# Step 6 expects enemy -> player. Wrong-direction first attempt does nothing.
	verify(not tutorial._queued,"tutorial still validates operation direction")
	tutorial._clear_input()
	tutorial._choose_hand("enemy")
	tutorial._choose_op("add")
	tutorial._operate("player")
	verify(tutorial._queued,"tutorial queues valid sixth-step example")
	var cooldown: float = tutorial._cooldown
	block(tutorial,true)
	tutorial._process(1.0)
	verify(is_equal_approx(tutorial._cooldown,cooldown) and tutorial._queued,"pause freezes queued tutorial cooldown")
	tutorial.hide()
	tutorial._input(key(KEY_CTRL))
	verify(tutorial._active and tutorial_done == 0,"hidden tutorial Ctrl does not skip or mutate lesson")
	tutorial._process(4.0)
	verify(is_equal_approx(tutorial._cooldown,cooldown) and not tutorial._solved,"settings screen freezes tutorial timing")
	tutorial.show()
	block(tutorial,false)
	tutorial._process(0.5)
	verify(tutorial._queued and is_equal_approx(tutorial._cooldown,cooldown-.5),"resume continues remaining tutorial cooldown")
	tutorial._process(3.0)
	verify(tutorial._solved and not tutorial._queued and tutorial._target_value == 5,"resumed queued arithmetic executes once")
	tutorial._advance()
	verify(tutorial._step == 7,"normal tutorial progression still works")
	block(tutorial,true)
	tutorial._use_bomb()
	verify(not tutorial._solved,"paused tutorial rejects action callback")
	block(tutorial,false)
	tutorial._use_bomb()
	verify(tutorial._solved,"BOMB example works after resume")
	tutorial._advance()
	verify(tutorial_done == 1 and not tutorial._active,"lesson completes once after resume")
	tutorial.queue_free()
	await process_frame
	var report := {"passed":failures.is_empty(),"checks":checks.size(),"assertions":checks,"failures":failures,"scope":"Chapter/tutorial component lifecycle; no Main, save files or battle clocks."}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--report="):
			var file := FileAccess.open(arg.trim_prefix("--report="),FileAccess.WRITE)
			file.store_string(JSON.stringify(report,"  "));file.close()
	print("P303_MODALS checks=%d failures=%d" % [checks.size(),failures.size()])
	quit(0 if failures.is_empty() else 1)
