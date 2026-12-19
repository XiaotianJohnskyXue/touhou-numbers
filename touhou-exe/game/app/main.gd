extends Control
## Main owner: durable final state, public presentation, clock, routes and assets.
const VERSION := "TN-EXE-P0.30.6"
const Worker = preload("res://app/battle_worker.gd")
const BattleClock = preload("res://app/battle_clock.gd")
const Catalog = preload("res://app/asset_catalog.gd")
const Story = preload("res://app/story_flow.gd")
const RunRecords = preload("res://app/run_records.gd")
const AtomicJson = preload("res://app/atomic_json.gd")
const Audio = preload("res://audio/tn_audio.gd")
const MusicPolicy = preload("res://app/music_policy.gd")
const GameScene = preload("res://ui/game_view.tscn")
const DialogueScene = preload("res://ui/dialogue_view.tscn")
const FxScene = preload("res://vfx/tn_fx_layer.tscn")
const BackdropScene = preload("res://vfx/tn_battle_backdrop.tscn")
const ChapterView = preload("res://ui/chapter_view.gd")
const TutorialView = preload("res://ui/tutorial_view.gd")
const ScoreDisplay = preload("res://core/tn_score.gd")
const Impact = preload("res://vfx/tn_impact_layer.gd")
const Guidance = preload("res://vfx/tn_guidance_overlay.gd")
const Hazards = preload("res://vfx/tn_battle_hazards.gd")
const BoundaryOverlay = preload("res://vfx/tn_boundary_overlay.gd")
const PortalOverlay = preload("res://vfx/tn_portal_overlay.gd")
const CursorBullets = preload("res://ui/cursor_bullets.gd")
const MokouHazards = preload("res://vfx/tn_mokou_hazards.gd")
const P28Stage = preload("res://vfx/tn_p28_stage.gd")
const PausePanel = preload("res://ui/pause_panel.gd")
const DEFAULT_SETTINGS := {"Master":85.0,"Music":65.0,"SFX":85.0,"UI":75.0,"reduced_motion":false,"fullscreen":false}
var _worker: RefCounted
var _catalog: RefCounted
var _story: RefCounted
var _records:RefCounted
var _result_row:Dictionary={}
var _exited_run_id:String=""
var _exit_outcome:String=""
var _audio: Node
var _view: Control
var _dialogue: Control
var _fx: Control
var _backdrop: Control
var _impact: Control
var _guidance: Control
var _hazards: Control
var _boundary: Control
var _portals: Control
var _cursor_bullets: Control
var _p28: Control
var _mokou: Control
var _mokou_drag_path: Dictionary = {}
var _pause_panel: Control
var _settings_from_pause := false
var _settings_return_route := "title"
var _restart_request: Dictionary = {}
var _suspended_modal := ""
var _practice_intro_scene:String=""
var _entry_layout_generation: int = 0
var _entry_layout_pending: bool = false
var _scene_epoch := 0
var _agent_arrival_armed := false
var _cursor_drag_serial: int = 0
var _cursor_mouse_down := false
var _deferred_cursor_release:Dictionary={}
var _last_pointer_in_arena:=Vector2(INF,INF)
var _layout_refresh_pending := false
var _ice_dragging: bool = false
var _pending_reactor: Dictionary = {}
var _pointer_samples: Array = []
var _last_pointer_in_arena_ms:int=0
var _pointer_leave_pending := false
var _pointer_seed_needed := true
var _pointer_inside_window := true
var _pointer_on_board := false
var _interaction_layout_key := ""
var _interaction_accum_usec := 0
var _interaction_phase := ""
var _worker_kind := ""
var _interaction_layout_dirty := true
var _interaction_drain_ms := -1
var _chapter: Control
var _tutorial: Control
var _presentation_ledger: Dictionary = {}
var _snapshot: Dictionary = {}
var _save: Dictionary = {}
var _previews: Dictionary = {}
var _settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var _pause: Dictionary = {"menu":true}
var _route: String = "title"
var _battle_clock: RefCounted = BattleClock.new()
var _clock_ms: int:
	get: return _battle_clock.now_ms
	set(value): _battle_clock.now_ms = value
var _last_tick_usec: int = 0
var _render_usec: int = 0
var _pending_input: Dictionary = {}
var _pending_control: Dictionary = {}
var _loading_envelope: Dictionary = {}
var _event_seen: Dictionary = {}
var _cinematic: Array = []
var _cinematic_wait: float = 0.0
var _cinematic_reveal: Dictionary = {}
var _cinematic_reveal_wait: float = 0.0
var _micro_hitstop: float = 0.0
var _time_stop_presentation: bool = false
var _laser_phase: String = ""
var _drag_operator: String = ""
var _closing: bool = false
var _test_mode: bool = false
var _save_dir: String = "user://"
var _preserve_main_save: bool = false
var _preserve_extra_save: bool = false
var _loading_campaign: String = "main"
var _save_notice: AcceptDialog
var trace: Array = []
var metrics: Dictionary = {"workerRequests":0,"workerMaxUsec":0,"frames":0,"maxFrameUsec":0}

func _ready() -> void:
	_test_mode = "--integration-test" in OS.get_cmdline_user_args()
	if _test_mode:
		_save_dir = "user://integration-test/"
	DirAccess.make_dir_recursive_absolute(_save_dir)
	_records=RunRecords.new()
	_records.configure(_save_dir+"scores.json")
	get_tree().auto_accept_quit = false
	_load_settings()
	_apply_display_settings()
	_catalog = Catalog.new()
	var assets: Dictionary = _catalog.load_catalog()
	if not assets.get("ok", false):
		push_error("资源清单读取失败")
	_create_buses()
	_audio = Audio.new()
	add_child(_audio)
	_audio.bind_assets(_catalog.resolve_asset)
	for bus: String in ["Master", "Music", "SFX", "UI"]:
		_apply_volume(bus)
	_backdrop = BackdropScene.instantiate()
	add_child(_backdrop)
	_backdrop.bind_assets(_catalog.resolve_asset)
	_view = GameScene.instantiate()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.bind_assets(_catalog.resolve_asset)
	_view.bind_preview(_public_preview)
	_view.command_requested.connect(_on_command)
	_view.navigation_requested.connect(_on_navigation)
	_view.drag_feedback.connect(_on_drag)
	_view.drag_cleared.connect(_clear_drag_feedback)
	_view.input_rejected.connect(_on_input_rejected)
	_view.agent_arrival_finished.connect(_on_agent_arrival_finished)
	_boundary = BoundaryOverlay.new()
	add_child(_boundary) # Gameplay boundary foreground; digits are locally masked.
	_portals = PortalOverlay.new()
	_portals.z_index = 1 # Gate numbers remain readable above transient transfer rings.
	add_child(_portals)
	_fx = FxScene.instantiate()
	add_child(_fx)
	_fx.bind_assets(_catalog.resolve_asset)
	_fx.bind_path_router(func(points: PackedVector2Array, canvas: CanvasItem) -> Array:
		return _view.boundary_paths(points, canvas))
	_fx.bind_operation_router(func(action: Dictionary, canvas: CanvasItem, live: bool) -> Dictionary:
		if not live:
			var cooperation:Dictionary=_view.coop_operator_route(action,canvas)
			if cooperation.get("active",false):return cooperation
		if not _view.portal_active(): return {}
		return _view.portal_live_route(canvas) if live else _view.portal_route(action, canvas))
	_guidance = Guidance.new()
	add_child(_guidance)
	_hazards = Hazards.new()
	_hazards.z_index = 2
	add_child(_hazards)
	_cursor_bullets = CursorBullets.new()
	_cursor_bullets.z_index = 2
	add_child(_cursor_bullets)
	_mokou = MokouHazards.new()
	_mokou.z_index = 2
	add_child(_mokou)
	_p28 = P28Stage.new()
	_p28.z_index=2
	add_child(_p28)
	_p28.bind_assets(_catalog.resolve_asset)
	_p28.entry_finished.connect(_on_p28_entry_finished)
	_view.bind_battle_input(_battle_pointer_input, _guard_operation_line)
	_impact = Impact.new()
	_impact.z_index = 3
	add_child(_impact)
	_impact.set_memory_portrait(_catalog.resolve_asset("portrait_marisa_neutral"))
	_dialogue = DialogueScene.instantiate()
	_dialogue.z_index = 10
	add_child(_dialogue)
	_dialogue.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialogue.scene_finished.connect(_on_scene_finished)
	_dialogue.music_requested.connect(_on_dialogue_music_requested)
	_chapter = ChapterView.new()
	_chapter.z_index = 10
	add_child(_chapter)
	_chapter.dismissed.connect(_on_chapter_dismissed)
	_tutorial = TutorialView.new()
	_tutorial.z_index = 10
	add_child(_tutorial)
	_tutorial.completed.connect(_on_tutorial_completed)
	_tutorial.step_changed.connect(func(step: int) -> void:
		_presentation_ledger.tutorialStep = step
		_persist())
	_pause_panel = PausePanel.new()
	_pause_panel.z_index = 30
	add_child(_pause_panel)
	_pause_panel.action_requested.connect(_on_pause_action)
	_story = Story.new()
	_story.configure(_read_json("res://content/story/story.zh-CN.json"), _read_json("res://content/story/dialogue_routes.json"), _read_json("res://content/story/stage_directions.json"))
	_worker = Worker.new()
	_worker.start(_read_json("res://data/concept-v22.json"))
	_view.set_continue_available(false)
	_view.set_extra_continue_available(false)
	_view.show_route("title")
	_view.set_paused(true, "menu")
	_audio.play_music(MusicPolicy.TITLE, 0)
	get_viewport().size_changed.connect(_on_viewport_changed)
	_view._board.resized.connect(_refresh_layout)
	_view._enemy_row.sort_children.connect(_refresh_layout)
	_view._player_row.sort_children.connect(_refresh_layout)
	_view._op_row.sort_children.connect(_refresh_layout)
	get_viewport().mouse_exited.connect(func() -> void:
		_pointer_inside_window = false
		_reset_interaction_pointer(_cursor_bullets_active())
		if _cursor_bullets_active() and _clock_allowed(): _set_pause("menu",true))
	get_viewport().mouse_entered.connect(func() -> void:
		_pointer_inside_window = true
		_pointer_seed_needed = true)
	_last_tick_usec = Time.get_ticks_usec()
	_record("ready", {"version":VERSION})

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

func _create_buses() -> void:
	for bus: String in ["Music", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

func _load_settings() -> void:
	var saved := _read_json(_save_dir + "settings.json")
	_settings = DEFAULT_SETTINGS.duplicate()
	for key: String in DEFAULT_SETTINGS:
		if DEFAULT_SETTINGS[key] is bool:
			if saved.get(key) is bool:
				_settings[key] = saved[key]
		elif saved.get(key) is float or saved.get(key) is int:
			if is_finite(float(saved[key])):
				_settings[key] = clampf(float(saved[key]), 0.0, 100.0)

func _apply_display_settings() -> void:
	# Normal regressions never change the desktop; explicit same-machine display
	# acceptance can opt in while retaining the integration-test save directory.
	if DisplayServer.get_name() == "headless":
		return
	if _test_mode and not "--test-display-settings" in OS.get_cmdline_user_args():
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if _settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)

func _set_fullscreen(enabled: bool) -> void:
	_settings.fullscreen = enabled
	_apply_display_settings()
	_atomic_json(_save_dir + "settings.json", _settings)
	if is_instance_valid(_view):
		_view.set_fullscreen_setting(enabled)

func _apply_volume(bus: String) -> void:
	var linear := float(_settings.get(bus, 80.0)) / 100.0
	_audio.set_bus_volume(bus, linear_to_db(linear) if linear > 0.0 else -80.0)

func _process(_delta: float) -> void:
	if _worker == null:
		return
	var now := Time.get_ticks_usec()
	var elapsed := maxi(0, now - _last_tick_usec)
	_last_tick_usec = now
	var micro_was_active := _micro_hitstop > 0.0
	_micro_hitstop = maxf(0.0, _micro_hitstop - float(elapsed) / 1000000.0)
	_update_feedback_offset()
	metrics.frames += 1
	metrics.maxFrameUsec = maxi(int(metrics.maxFrameUsec), elapsed)
	var was_busy: bool = _worker.is_busy()
	var reply: Dictionary = _worker.poll()
	var quiet_interaction: bool = not reply.is_empty() and reply.get("request", {}).get("kind") == "interact" and reply.get("result", {}).get("ok", false) and reply.get("result", {}).get("events", []).is_empty()
	if not reply.is_empty():
		_receive(reply)
	# Freeze input on pause, but settle already captured paths before pointer_leave.
	# Leaving the window must not erase a crossing that has already happened.
	if (_pointer_leave_pending or _interaction_drain_ms>=0 or not _pause.is_empty()) and not _pointer_samples.is_empty() and _flush_interaction_input(true,true):return
	if _pointer_leave_pending and not _worker.is_busy() and _interaction_active():
		_pointer_leave_pending = false
		_submit({"kind":"interact","atMs":int(_snapshot.timing.nowMs),"command":{"kind":"pointer_leave","phaseId":str(_snapshot.run.phaseId)}})
		return
	if not _worker.is_busy() and not _deferred_cursor_release.is_empty():
		var released:Dictionary=_deferred_cursor_release
		_deferred_cursor_release={}
		if _cursor_bullets_active() and released.phaseId==_snapshot.run.phaseId and int(released.phaseStartMs)==int(_snapshot.timing.phaseStartMs):
			var at:int=int(_snapshot.timing.nowMs)
			var endpoint:Dictionary={"atMs":at,"x":released.x,"y":released.y,"dragging":released.dragging,"dragToken":released.dragToken}
			var ended:Dictionary=endpoint.duplicate();ended.dragging=false
			_pointer_samples=[endpoint,ended]+_pointer_samples
			if _flush_interaction_input(true,true):return
	if _closing:
		# Closing is a pause barrier too. Drain every already captured packet
		# and deferred release before the final score/save checkpoint.
		if not _worker.is_busy():
			_store_run_result("abandoned")
			_persist()
			_worker.stop()
			get_tree().quit()
		return
	if not _pending_control.is_empty() and not _worker.is_busy():
		var control := _pending_control
		_pending_control = {}
		_submit(control)
		return
	if _pause.has("p28_entry"):
		if _route=="battle" and not _pause.has("menu") and not _pause.has("focus") and not _pause.has("dialogue"):
			_p28.advance_visual(float(elapsed)/1000000.0)
		return
	if _pause.has("agent_arrival"):
		if _route=="battle" and not _pause.has("menu") and not _pause.has("focus") and not _pause.has("dialogue"):
			_view.advance_agent_arrival(float(elapsed)/1000000.0)
		return
	if not reply.is_empty() and _pause.has("cinematic"):
		return # Elapsed time predates the newly presented event; never consume its hold.
	if _pause.has("cinematic"):
		if not _pause.has("focus") and not _pause.has("menu"):
			_hazards.advance_visual(float(elapsed) / 1000000.0)
			_cursor_bullets.advance_visual(float(elapsed) / 1000000.0)
			_mokou.advance_visual(float(elapsed) / 1000000.0)
			_cinematic_wait -= float(elapsed) / 1000000.0
			if not _cinematic_reveal.is_empty():
				_cinematic_reveal_wait -= float(elapsed) / 1000000.0
				if _cinematic_reveal_wait <= 0.0: _reveal_cinematic_state()
			if _cinematic_wait <= 0.0:
				_advance_cinematic()
		return
	if _worker.is_busy():
		# Pointer collision polling must not stutter every existing projectile.
		# Interpolate only up to the next authoritative rule event; heavy AI,
		# pauses, captured-path drains and release commits still freeze time.
		if _worker_kind=="interact" and _clock_allowed() and _interaction_drain_ms<0 and _pending_input.is_empty() and not micro_was_active:
			_advance_visual_clock(elapsed,true)
		return
	if (was_busy or not reply.is_empty()) and not quiet_interaction:
		return # AI calculation is never charged to either side's active clock.
	if _interaction_drain_ms >= 0 and not _pointer_samples.is_empty() and _flush_interaction_input(true): return
	if _interaction_active() and _pause.is_empty():
		_interaction_accum_usec += elapsed
		if (not _pending_input.is_empty() or not _pending_reactor.is_empty()) and not _pointer_samples.is_empty() and _flush_interaction_input(true): return
	if not _pending_reactor.is_empty() and _pause.is_empty():
		var pending_cooling := _pending_reactor
		_pending_reactor = {}
		if pending_cooling.get("stamp") == _input_stamp(pending_cooling.command):
			_submit({"kind":"step","atMs":_clock_ms,"command":pending_cooling.command})
		return
	if not _pending_input.is_empty() and (_pause.is_empty() or _pending_input.command.get("kind") == "cancel_queue"):
		var pending := _pending_input
		_pending_input = {}
		if pending.get("stamp") == _input_stamp(pending.command):
			_submit({"kind":"step","atMs":_clock_ms,"command":pending.command})
		else:
			_view.show_feedback("数字或阶段已变化，请重新选择算式。")
		return
	if micro_was_active or _micro_hitstop > 0.0:
		return # Ordinary impact pauses clocks briefly but preserves pointer/input state.
	if not _clock_allowed():
		return
	_advance_visual_clock(elapsed,false)
	var next: Variant = _snapshot.get("timing", {}).get("nextEventAtMs")
	if next != null and _clock_ms >= int(next):
		if not _pointer_samples.is_empty() and _flush_interaction_input(true): return
		# A stationary pointer still needs swept bottle collisions checked. It is
		# a light interaction poll, not a new AI action/UI rebuild every 50ms.
		var rule_next: Variant = _snapshot.timing.get("nextRuleEventAtMs", next)
		if _interaction_active() and rule_next != null and _clock_ms < int(rule_next):
			_submit({"kind":"interact","atMs":_clock_ms,"command":{"kind":"interaction_tick","phaseId":str(_snapshot.run.phaseId)}})
			return
		_submit({"kind":"step","atMs":_clock_ms})
		return
	if _interaction_active() and _flush_interaction_input(): return
	_render_usec += elapsed
	if _render_usec >= 50000:
		_render_usec = 0
		_render_countdown()

func _clock_allowed() -> bool:
	return _route == "battle" and _pause.is_empty() and not _snapshot.is_empty() and _snapshot.run.phase == "battle"

func _advance_visual_clock(elapsed:int,bounded:bool)->void:
	var boundary:Variant=_snapshot.get("timing",{}).get("nextRuleEventAtMs") if bounded else null
	_tick_battle_visuals(_battle_clock.advance(elapsed,-1 if boundary==null else int(boundary)))

func _submit(request: Dictionary) -> void:
	if not request.has("sceneEpoch"):request.sceneEpoch=_scene_epoch
	if _worker.submit(request):
		_worker_kind = str(request.get("kind", ""))
		metrics.workerRequests += 1
		if request.get("kind") != "interact":
			_view.set_busy(true)
			_last_tick_usec = Time.get_ticks_usec()

func _receive(reply: Dictionary) -> void:
	_worker_kind = ""
	metrics.workerMaxUsec = maxi(int(metrics.workerMaxUsec), int(reply.get("elapsedUsec", 0)))
	if reply.get("request", {}).get("kind") != "interact": _view.set_busy(false)
	var result: Dictionary = reply.get("result", {})
	var request: Dictionary = reply.get("request", {})
	var kind := str(request.get("kind", ""))
	var scene_current:bool=int(request.get("sceneEpoch",_scene_epoch))==_scene_epoch
	if kind == "import_save" and not result.get("ok", false):
		# A rejected legacy file must not be overwritten by the previous live run.
		if str(request.get("campaign", _loading_campaign)) == "extra":
			_preserve_extra_save = true
		else:
			_preserve_main_save = true
		_loading_envelope = {}
		_set_pause("loading", false)
		_set_pause("menu", true)
		if scene_current:_show_route("title")
		_show_save_notice(str(result.get("error", {}).get("message", "旧存档无法恢复，原文件已保留。")))
		_record("request_error", result.get("error", {}))
		return
	var next_snapshot: Dictionary = result.get("snapshot", {})
	if not next_snapshot.is_empty():
		var new_phase := str(next_snapshot.get("run", {}).get("phaseId", ""))
		# Hits may arrive after further mouse samples were captured while the
		# worker was running. Keep the displayed clock monotonic within this
		# battle, including non-quiet interaction replies; otherwise new points
		# would be timestamped before points already waiting in the input FIFO.
		var keep_input_clock:bool=kind=="interact" and result.get("ok",false) and new_phase==_interaction_phase and next_snapshot.get("run",{}).get("phase")=="battle" and next_snapshot.get("timing",{}).get("phaseStartMs")==_snapshot.get("timing",{}).get("phaseStartMs")
		if new_phase != _interaction_phase:
			_agent_arrival_armed=new_phase=="yakumo-agent" and kind!="import_save"
			_reset_interaction_pointer()
			_interaction_layout_key = ""
			_interaction_layout_dirty = true
			_interaction_phase = new_phase
		# Worker DTOs are already detached from its owned state. No second
		# deep copy of every projectile, save/log and arithmetic preview here.
		_snapshot = next_snapshot
		_save = reply.get("save", {})
		_previews = reply.get("previews", {})
		var quiet:bool=kind=="interact" and result.get("ok",false) and result.get("events",[]).is_empty()
		var drain_ms:int=_interaction_drain_ms if kind=="interact" and result.get("ok",false) else -1
		_battle_clock.reconcile(int(_snapshot.timing.nowMs),quiet or keep_input_clock,quiet,drain_ms)
		if drain_ms >= 0:
			if _pointer_samples.is_empty(): _interaction_drain_ms = -1
	if kind in ["new_run", "new_practice", "new_extra", "new_extra_practice", "import_save"]:
		_set_pause("loading", false)
		if result.get("ok", false):
			_view.cancel_agent_arrival()
			_set_pause("agent_arrival",false)
			_agent_arrival_armed=str(_snapshot.run.phaseId)=="yakumo-agent" and kind!="import_save"
			# A new run can have the same phaseId as the previous practice. Its
			# clock and pointer history are nevertheless a different session.
			_reset_interaction_pointer()
			_interaction_layout_key = ""
			_interaction_layout_dirty = true
			if kind in ["new_run", "new_extra", "import_save"]:
				if str(_snapshot.run.get("campaign", "main")) == "extra":
					_preserve_extra_save = false
				else:
					_preserve_main_save = false
			_chapter.clear()
			_tutorial.clear()
			_set_pause("chapter",false)
			_set_pause("tutorial",false)
			_event_seen.clear()
			_view.reset_session()
			_laser_phase = ""
			_pending_input = {}
			_pending_reactor = {}
			_ice_dragging = false
			_hazards.cancel_all()
			_cursor_bullets.cancel_all(); _mokou.cancel_all(); _p28.cancel_all()
			_view.set_p28_entry_active(false)
			_set_pause("p28_entry",false)
			_guidance.cancel_all()
			_fx.reset_session()
			_impact.reset_session()
			_cinematic.clear()
			_cinematic_reveal.clear()
			_cinematic_wait = 0.0
			_micro_hitstop = 0.0
			_time_stop_presentation = false
			_set_pause("cinematic", false)
			if kind == "import_save":
				var ledger:Dictionary=request.get("storyLedger",_loading_envelope.get("story",{}))
				if not _story.import_ledger(ledger):
					_reject_story_import("对白存档未通过校验，原文件已保留。");return
				_presentation_ledger = _restored_presentation(request.get("presentationLedger", _loading_envelope.get("presentation", {})))
				_loading_envelope = {}
			else:
				_story.begin("%x-%x" % [Time.get_ticks_usec(), randi()], bool(_snapshot.run.practice), str(_snapshot.run.get("campaign", "main")), _snapshot.run)
				_presentation_ledger = _new_presentation()
			_result_row={}
			_exited_run_id=""
			_exit_outcome=""
			if scene_current:
				_route = "battle"
				_view.show_route("battle")
			var message := "对局已恢复，准备好后继续。" if kind == "import_save" else ""
			if not message.is_empty(): _view.show_feedback(message)
			_set_pause("menu", kind == "import_save" or not scene_current)
			_set_pause("dialogue", false)
	if not result.get("ok", false):
		if _test_mode:_record("request_error_context",{"request":request.duplicate(true),"clockMs":_clock_ms,"snapshotMs":_snapshot.get("timing",{}).get("nowMs"),"phaseId":_snapshot.get("run",{}).get("phaseId")})
		if kind == "interact": _reset_interaction_pointer()
		_audio.play_sfx("sfx_invalid")
		_view.show_feedback(str(result.get("error", {}).get("message", "操作未能执行")))
		_record("request_error", result.get("error", {}))
	if result.get("ok",false):
		if _snapshot.get("run",{}).get("phase","") in ["won","lost","draw"]:
			_store_run_result()
		elif not _exited_run_id.is_empty() and _exited_run_id==str(_story.run_id):
			_store_run_result(_exit_outcome) # Last in-flight reply updates the same result.
	var events: Array = result.get("events", [])
	if kind == "interact" and result.get("ok", false) and events.is_empty():
		# Pointer/layout state is durable in memory; do not write the save or rebuild
		# every bead for mouse packets. Pause/next real event persists this state.
		if not _battle_board_visible():
			_hide_battle_overlays()
		elif _cursor_bullets_active():
			var display:Dictionary=_snapshot.duplicate()
			display.timing={"nowMs":_clock_ms}
			_mokou.sync_snapshot(display,_interaction_rect(display),bool(_settings.reduced_motion))
			_p28.sync_snapshot(display,_interaction_rect(display),bool(_settings.reduced_motion),_view.get_actor_visuals(_p28))
			if bool(display.get("spell",{}).get("mokouHazards",{}).get("active",false)) or bool(display.get("spell",{}).get("fateCoins",{}).get("active",false)):
				_cursor_bullets.cancel_all()
			else:
				_cursor_bullets.sync_snapshot(display,_interaction_rect(display),bool(_settings.reduced_motion))
		else:_sync_battle_overlays(_snapshot)
		return
	_story.consume_events(events)
	if _story.has_story():
		_set_pause("dialogue", true)
	# Cursor-only hits are already durable in the in-memory authority. Avoid a
	# synchronous disk replacement per broken drag; the next operation, pause,
	# navigation or orderly close checkpoints them together. Scoring, life and
	# story transitions still commit before their intermediate presentation.
	if _route!="battle" or not _pause.is_empty() or events.is_empty() or not events.all(func(e:Dictionary)->bool:return e.get("kind") in ["cursorBulletHit","fateHit","fateCoinCollected"]):_persist()
	if result.has("discardedCommand"):
		_pending_input = {}
	if _route!="battle":
		# Late worker results remain authoritative and are saved, including hits
		# captured before pause. They cannot reopen a page or spawn hidden VFX.
		for event:Dictionary in events:_record_hidden_event(event)
		_hide_battle_overlays()
		return
	if _pause.has("menu") or _pause.has("focus"):
		# Keep the frozen scene behind the pause page. Authority is already saved;
		# any operation/life-loss animation starts only after explicit resume.
		if not events.is_empty():
			_cinematic.append_array(events.duplicate(true))
			_set_pause("cinematic",true)
		_sync_pause_panel()
		return
	if events.any(func(event: Dictionary) -> bool: return _event_hold(event) > 0.0):
		_cinematic = events.duplicate(true)
		_cinematic_wait = 0.0
		_set_pause("cinematic", true)
		_advance_cinematic()
		return
	for event: Dictionary in events:
		_present_event(event)
	_render_final()
	_finish_result_flow()
	if result.has("discardedCommand"):
		_pending_input = {}
		_view.show_feedback("阶段已推进，上一式未跨阶段执行。")

func _public_preview(action: Dictionary) -> Dictionary:
	var key := str(action.get("source", "")) + "|" + str(action.get("target", "")) + "|" + str(action.get("op", ""))
	return _previews.get(key, {"legal":false,"code":"waiting","reason":"请选择完整算式"}).duplicate(true)

func _input_stamp(command: Dictionary) -> String:
	var result: Dictionary = {"stage":_snapshot.get("run", {}).get("stage"),"phase":_snapshot.get("run", {}).get("spellIndex"),"phaseStartMs":_snapshot.get("timing",{}).get("phaseStartMs")}
	if command.get("kind") != "submit_operation":
		return JSON.stringify(result)
	var action: Dictionary = command.get("action", {})
	for unit: Dictionary in _snapshot.get("playerUnits", []) + _snapshot.get("enemyUnits", []):
		for hand: Dictionary in unit.hands:
			if hand.id in [action.get("source"), action.get("target")]:
				result[hand.id] = [hand.value, hand.sealed, hand.hidden]
	var stamp_spell: Dictionary = _snapshot.get("spell", {}).duplicate(true)
	stamp_spell.erase("potions"); stamp_spell.erase("eternity")
	stamp_spell.erase("cursorBullets")
	# Hazard time/flight is not a change to the borrowed arithmetic operands.
	# The core still checks collision, operation locks and moving Fuji geometry
	# after all captured pointer samples have settled.
	stamp_spell.erase("mokouHazards")
	stamp_spell.erase("fateCoins")
	result["spell"] = stamp_spell
	return JSON.stringify(result)

func _on_command(command: Dictionary) -> void:
	if _snapshot.is_empty() or _snapshot.run.phase != "battle":
		return
	if _pause.has("cinematic") and command.get("kind") == "cancel_queue":
		_pending_input = {"command":command.duplicate(true),"stamp":_input_stamp(command)}
		return # Defer cancellation until this visual sequence finishes; keep only one intent.
	if not _pause.is_empty() and command.get("kind") != "cancel_queue":
		return
	if _worker.is_busy():
		if command.get("kind") == "submit_operation":
			_pending_input = {"command":command.duplicate(true),"stamp":_input_stamp(command),"dragToken":_cursor_drag_serial}
		elif command.get("kind") == "cancel_queue":
			_pending_input = {"command":command.duplicate(true),"stamp":_input_stamp(command)}
		else:
			_view.show_feedback("请待当前动作结算后使用 BOMB。")
		return
	if not _pointer_samples.is_empty() and _flush_interaction_input(true):
		_pending_input = {"command":command.duplicate(true), "stamp":_input_stamp(command), "dragToken":_cursor_drag_serial}
		return
	_pending_input = {} # A newer idle submission replaces any held input, never queues behind it.
	_audio.play_sfx("sfx_ui_select")
	_submit({"kind":"step","atMs":_clock_ms,"command":command.duplicate(true)})

func _on_navigation(route: String, options: Dictionary) -> void:
	var intent := str(options.get("intent", ""))
	if route in ["extra", "extra_practice", "extra_spell_practice"] or intent in ["new_extra", "new_extra_practice", "continue_extra"]:
		return # P30 concentrates on the main campaign; keep old Extra data intact.
	if route in ["extra_practice","extra_spell_practice"]:route="extra"
	_audio.play_sfx("sfx_ui_select")
	if _route == "ending_prompt" and (intent in ["new_extra", "ending_results", "ending_title"] or route == "title"):
		_presentation_ledger.endingPromptDismissed = true
		_persist()
	if intent in ["ending_results", "ending_title"]:
		_set_pause("menu", true)
		_show_route("result" if intent == "ending_results" else "title")
		return
	if intent == "quit":
		_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		return
	if intent == "music_preview":
		var track := str(options.get("assetId", ""))
		if _route == "music_room" and MusicPolicy.valid_track(track):
			_audio.play_music(track, 180)
		return
	if intent in ["new_run", "new_practice", "new_extra", "new_extra_practice"]:
		if intent=="new_extra_practice":return
		_mark_run_exit("restarted")
		_practice_intro_scene=""
		_dialogue.cancel_scene()
		_entry_layout_generation += 1
		_entry_layout_pending = false
		_set_pause("entry_layout", false)
		_restart_request=options.duplicate(true)
		_restart_request.intent=intent
		_scene_epoch+=1
		_set_pause("loading", true)
		_pending_input = {}
		var request := {"kind":intent,"sceneEpoch":_scene_epoch,"options":{"difficulty":options.get("difficulty", "normal"),"seed":int(randi())}}
		if intent in ["new_practice", "new_extra_practice"]:
			request.options["enemyId"] = options.get("enemyId", "rumia")
			request.options["spellIndex"] = options.get("spellIndex", 0)
			request.options["practiceMode"] = options.get("practiceMode", "stage")
		if _worker.is_busy():
			_pending_control = request
		else:
			_submit(request)
		return
	if intent in ["continue", "continue_extra"]:
		# P26 sessions begin through Start/Extra/Practice; no public resume-from-disk route.
		return
	if intent == "volume":
		var bus := str(options.get("bus", ""))
		var percent: Variant = options.get("percent")
		if bus in ["Master", "Music", "SFX", "UI"] and (percent is float or percent is int) and is_finite(float(percent)):
			_settings[bus] = clampf(float(percent), 0.0, 100.0)
			_apply_volume(bus)
			_atomic_json(_save_dir + "settings.json", _settings)
		return
	if intent == "setting":
		if not options.get("value") is bool:
			return
		if options.get("key") == "fullscreen":
			_set_fullscreen(options.value)
		elif options.get("key") == "reduced_motion":
			_settings.reduced_motion = options.value
			_atomic_json(_save_dir + "settings.json", _settings)
			_refresh_layout()
		return
	if intent == "pause":
		_sync_before_pause()
		_set_pause("menu", true)
		return
	if intent=="pause_return":
		_settings_from_pause=false
		_show_route("battle")
		_render_final()
		_set_pause("menu",true)
		return
	if intent == "resume":
		if _snapshot.is_empty():
			_show_route("title")
			return
		if _dialogue.has_current_scene():
			_show_route("battle")
			_view.hide()
			_dialogue.show()
			_set_pause("menu",false)
			_hide_battle_overlays()
			return # Resume the same line; do not call play_scene again.
		# Preserve any queued cinematic/dialogue; a terminal save is a result,
		# never an inert battlefield reached through the Settings menu.
		if _pause.has("cinematic"):
			_show_route("battle")
			_set_pause("menu", false)
		elif _story.has_story():
			_show_route("battle")
			_set_pause("menu", false)
			_play_next_scene()
		elif _snapshot.run.phase != "battle":
			_show_route("battle")
			_set_pause("menu",false)
			_finish_result_flow()
		else:
			_show_route("battle")
			_render_final()
			_set_pause("menu", false)
			_finish_result_flow()
		return
	if route=="settings" and _route=="battle":_settings_from_pause=true
	_sync_before_pause()
	_set_pause("menu", true)
	if route == "battle" and _snapshot.is_empty():
		_show_route("title")
	elif route == "battle" and _snapshot.run.phase != "battle":
		_show_route("battle")
		_set_pause("menu",false)
		_finish_result_flow()
	else:
		_show_route(route)

func _show_route(route: String) -> void:
	if route in ["extra", "extra_practice", "extra_spell_practice", "ending_prompt"]: route = "title"
	if route == "settings" and _route != "settings":
		_settings_from_pause = _route == "battle"
		_settings_return_route = _route if _route != "battle" else "title"
	if route != "battle":
		_entry_layout_generation += 1
		_entry_layout_pending = false
		_set_pause("entry_layout", false)
	if route=="title" and _route in ["battle","settings","handbook","ending_prompt","result"]:
		_mark_run_exit("abandoned")
	_scene_epoch+=1
	_reset_interaction_pointer(_route=="battle" and _cursor_bullets_active())
	_route = route
	if route!="battle":
		if route in ["settings","handbook"]:
			if _dialogue.visible:_suspended_modal="dialogue"
			elif _chapter.visible:_suspended_modal="chapter"
			elif _tutorial.visible:_suspended_modal="tutorial"
		else:
			_suspended_modal=""
			if not _practice_intro_scene.is_empty():
				_practice_intro_scene=""
				_set_pause("dialogue",false)
		_dialogue.hide()
		_chapter.hide()
		_tutorial.hide()
	if route=="title":
		_dialogue.cancel_scene()
		_pending_control={}
		_pending_input={}
		_agent_arrival_armed=false
		_view.cancel_agent_arrival()
		_set_pause("agent_arrival",false)
		_settings_from_pause=false
		_chapter.clear()
		_tutorial.clear()
		_set_pause("chapter",false)
		_set_pause("tutorial",false)
		_set_pause("dialogue",false)
	_view.visible = true
	_view.set_continue_available(false)
	_view.set_extra_continue_available(false)
	var options:Dictionary=_settings.duplicate()
	options.pause_return=_settings_from_pause and route=="settings"
	options.settings_return_route = _settings_return_route
	if route in ["score","result"]:
		options.records=_records.recent()
		options.highScores=_records.bests()
		options.recordsError=_records.error
		options.resultRecord=_records.result(_result_row)
	_view.show_route(route, options)
	if route=="battle" and not _suspended_modal.is_empty():
		get("_"+_suspended_modal).show()
		_view.visible=false
		_suspended_modal=""
	if route in ["title","result","score","extra","difficulty","practice","extra_practice","spell_practice","extra_spell_practice","ending_prompt","music_room"]:
		_impact.cancel_all()
		_fx.cancel_all()
		_hazards.cancel_all()
		_cursor_bullets.cancel_all(); _mokou.cancel_all(); _p28.cancel_all()
		_view.set_p28_entry_active(false)
		_set_pause("p28_entry",false)
		_guidance.cancel_all()
		_pending_reactor = {}
		_cinematic.clear()
		_cinematic_reveal.clear()
		_cinematic_wait = 0.0
		_time_stop_presentation = false
		_set_pause("cinematic",false)
	_backdrop.visible = route == "battle"
	_fx.visible = route == "battle"
	if route != "battle":
		_boundary.sync(false,Rect2(),bool(_settings.reduced_motion))
		_portals.clear()
	_impact.visible = route == "battle"
	_guidance.visible = route == "battle"
	_hazards.visible = route == "battle"
	_cursor_bullets.visible = route == "battle" and _cursor_bullets_active() and not _mokou_active() and not _fate_active()
	_mokou.visible = route == "battle" and _mokou_active()
	if route!="battle":_p28.hide()
	var menu_music := MusicPolicy.menu_track(route)
	if not menu_music.is_empty():
		_audio.play_music(menu_music, 250)
	if not _battle_board_visible():_hide_battle_overlays()
	_sync_pause_panel()
	_refresh_layout()

func _battle_board_visible()->bool:
	return _route=="battle" and _view.visible and not _dialogue.visible and not _chapter.visible and not _tutorial.visible

func _on_dialogue_music_requested(id: String) -> void:
	if _route == "battle" and MusicPolicy.valid_track(id):
		_audio.play_music(id, 250)

func _hide_battle_overlays()->void:
	for layer:Control in [_fx,_impact,_boundary,_portals,_guidance,_hazards,_cursor_bullets,_mokou,_p28]:
		if is_instance_valid(layer):layer.hide()

func _sync_pause_panel()->void:
	if not is_instance_valid(_pause_panel):return
	var show_menu:bool=_route=="battle" and not _snapshot.is_empty() and (_pause.has("menu") or _pause.has("focus"))
	if show_menu:
		_pause_panel.show_pause({"subtitle":str(_snapshot.get("spell",{}).get("name","")),"difficulty":str(_snapshot.run.get("difficulty","normal")).to_upper(),"lives":int(_snapshot.run.get("lives",0)),"bombs":int(_snapshot.run.get("bombs",0)),"reduced_motion":bool(_settings.reduced_motion),"campaign":str(_snapshot.run.get("campaign","main")),"practice":bool(_snapshot.run.get("practice",false)),"practiceMode":str(_restart_request.get("practiceMode",_snapshot.run.get("practiceMode","stage")))},_catalog.resolve_asset)
	else:_pause_panel.close_pause()
	_view.set_process_input(not show_menu)
	var modal_blocked := show_menu or _route != "battle" or _pause.has("focus")
	for modal: Control in [_dialogue, _chapter, _tutorial]:
		if is_instance_valid(modal): modal.set_modal_blocked(modal_blocked)
	# Boundary/portal layers own a local animation process, unlike bullets.
	for layer:Control in [_boundary,_portals]:
		if is_instance_valid(layer):layer.set_process(layer.visible and _route=="battle" and not _pause.has("menu") and not _pause.has("focus"))

func _on_pause_action(action:String)->void:
	match action:
		"resume":_on_navigation("battle",{"intent":"resume"})
		"settings":
			_settings_from_pause=true
			_on_navigation("settings",{})
		"title":_on_navigation("title",{})
		"restart":
			if _restart_request.is_empty():return
			_mark_run_exit("restarted")
			var restart:Dictionary=_restart_request.duplicate(true)
			_show_route("title")
			_on_navigation("battle",restart)
		"practice", "spell_practice":
			if bool(_snapshot.get("run",{}).get("practice",false)):
				_show_route("title") # Cancel all old dialogue, arrival and queued effects first.
				_on_navigation(action,{})

func _record_hidden_event(event:Dictionary)->void:
	var id:String=str(event.get("id",""))
	if id.is_empty() or _event_seen.has(id):return
	_event_seen[id]=true
	_record("event",{"id":id,"kind":event.get("kind"),"atMs":event.get("atMs"),"details":event.get("details",{}),"presentation":"offscreen"})
	if event.get("kind") in ["lifeLost","spellResult","spellBreak","stageClear","draw","cursorBulletHit"]:_pending_input={}

func _mark_run_exit(outcome:String)->void:
	if _story==null or str(_story.run_id).is_empty() or _snapshot.get("run",{}).get("practice",false):return
	if _exited_run_id.is_empty():
		_exited_run_id=str(_story.run_id)
		_exit_outcome=outcome
	_store_run_result(_exit_outcome)

func _store_run_result(outcome:String="")->void:
	if _records==null or _story==null:return
	var row:Dictionary=RunRecords.make_row(_snapshot,str(_story.run_id),VERSION,outcome)
	if row.is_empty():return
	_result_row=row
	if not _records.record(row):_record("score_write_error",{"message":_records.error})

func _sync_before_pause() -> void:
	if _clock_allowed() and not _worker.is_busy():
		if not _pointer_samples.is_empty() and _flush_interaction_input(true): return
		_submit({"kind":"step","atMs":_clock_ms})

func _set_pause(reason: String, active: bool) -> void:
	if active: _reset_interaction_pointer(_cursor_bullets_active())
	if active:
		_pause[reason] = true
	else:
		_pause.erase(reason)
	if is_instance_valid(_view):
		_view.set_paused(active, reason)
	if is_instance_valid(_fx):
		_fx.set_process(not _pause.has("focus") and not _pause.has("menu"))
	if is_instance_valid(_impact):
		_impact.set_process(not _pause.has("focus") and not _pause.has("menu"))
	if active and is_instance_valid(_hazards):
		_ice_dragging = false
		_hazards.cancel_ice_drag()
	if is_instance_valid(_tutorial):
		_tutorial.set_process(not _pause.has("focus"))
	if is_instance_valid(_audio):
		_audio.set_playback_paused(_pause.has("focus") or (_pause.has("menu") and _pause.has("cinematic")))
	_sync_pause_panel()
	_last_tick_usec = Time.get_ticks_usec()

func _notification(what: int) -> void:
	if _worker == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not _test_mode:
		_sync_before_pause()
		_set_pause("focus", true)
		_set_pause("menu", true) # Returning to the window still requires explicit resume.
		_persist()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and not _test_mode:
		_set_pause("focus", false)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_sync_before_pause()
		_set_pause("menu", true)
		_closing = true

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		_set_fullscreen(not _settings.fullscreen)
		get_viewport().set_input_as_handled()
		return
	if _dialogue != null and _dialogue.visible:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo() and not _snapshot.is_empty() and _route == "battle":
		_on_navigation("battle", {"intent":"resume" if _pause.has("menu") else "pause"})
		get_viewport().set_input_as_handled()

func _present_event(event: Dictionary) -> void:
	if _route!="battle":
		_record_hidden_event(event)
		return
	var id := str(event.get("id", ""))
	if id.is_empty() or _event_seen.has(id):
		return
	_event_seen[id] = true
	var display_event := event.duplicate(true)
	var event_kind := str(event.get("kind", ""))
	var event_details: Dictionary = event.get("details", {})
	if event_kind == "enemyOperate" and _time_stop_presentation and event.get("snapshot") is Dictionary:
		_cinematic_reveal = event.snapshot.duplicate(true)
		_cinematic_reveal_wait = 0.62
		display_event.snapshot = _view._snapshot.duplicate(true)
	elif event_kind == "bombUsed" and event.get("snapshot") is Dictionary:
		_cinematic_reveal = event.snapshot.duplicate(true)
		_cinematic_reveal_wait = 0.65
		display_event.snapshot = _view._snapshot.duplicate(true)
	elif event_kind == "memoryLaser" and not event_details.get("cancelled", false) and event.get("snapshot") is Dictionary:
		_cinematic_reveal = event.snapshot.duplicate(true)
		_cinematic_reveal_wait = 0.65
		display_event.snapshot = _view._snapshot.duplicate(true)
	elif event_kind == "unconsciousTakeover" and event.get("snapshot") is Dictionary:
		_cinematic_reveal = event.snapshot.duplicate(true)
		_cinematic_reveal_wait = 1.25
		display_event.snapshot = _view._snapshot.duplicate(true)
	if event.get("kind") == "nuclearExplosion" and event.get("snapshot") is Dictionary:
		_cinematic_reveal = event.snapshot.duplicate(true)
		_cinematic_reveal_wait = 0.28
		var targets: Array = event.get("details",{}).get("targets",[])
		var before: Array = event.get("details",{}).get("before",[])
		for unit: Dictionary in display_event.snapshot.get("playerUnits",[]):
			for hand: Dictionary in unit.get("hands",[]):
				var at := targets.find(hand.id)
				if at >= 0 and at < before.size(): hand.value = before[at]
	_view.play_events([display_event])
	if event_kind=="spellResult" and str(event_details.get("phaseId",""))=="satori-dream" and _view.has_method("finish_dream_presentation"):
		_view.finish_dream_presentation()
	_sync_battle_overlays(display_event.get("snapshot", _view._snapshot))
	if display_event.get("snapshot") is Dictionary:
		_backdrop.show_snapshot(display_event.snapshot)
		_fx.show_snapshot(display_event.snapshot, _view.get_hand_rects(_fx), bool(_settings.reduced_motion), _view.get_operator_rects(_fx))
	var kind := str(event.get("kind", ""))
	var details: Dictionary = event.get("details", {})
	if kind == "phaseRestart":
		_reset_interaction_pointer()
		_interaction_layout_dirty=true
		_interaction_layout_key=""
		_pending_input={}
	if kind == "timeStopStart":
		_time_stop_presentation = true
	elif kind == "timeStopEnd":
		_time_stop_presentation = false
	if kind in ["playerOperate", "enemyOperate"] and details.get("mode") != "converge":
		_micro_hitstop = 0.10 if details.get("sealed") == true else 0.055
	if kind in ["unconsciousTakeover", "lifeLost", "spellResult", "spellBreak", "stageClear"]:
		_fx.cancel_all() # Major feedback should not retain an earlier operation/drag trail.
	if kind in ["timeStopStart", "memoryLaser"]:
		_fx.clear_transients() # Keep persistent mechanisms and extinguished-cycle history.
	if kind != "unconsciousTakeover":
		_fx.play_event(event, _view.get_hand_rects(_fx), bool(_settings.reduced_motion), _view.get_operator_rects(_fx))
	var operators: Dictionary = _view.get_event_operator_rects(event,_impact)
	_hazards.play_event(event)
	_p28.play_event(event)
	if details.get("effect","") in ["mokou-burn","burn-drag"] or bool(display_event.get("snapshot",{}).get("spell",{}).get("mokouHazards",{}).get("active",false)):
		var burn_path:PackedVector2Array=_mokou_drag_path.get("points",PackedVector2Array()) if int(_mokou_drag_path.get("token",-2))==int(details.get("dragToken",-1)) else PackedVector2Array()
		_mokou.play_event(event,burn_path)
	else:_cursor_bullets.play_event(event)
	if kind == "cursorBulletHit": _handle_cursor_bullet_hit(event)
	_impact.play_event(event, _view.get_hand_rects(_impact), operators, bool(_settings.reduced_motion), _view.get_actor_visuals(_impact))
	var sound := str({"bombUsed":"sfx_bomb","laserAim":"sfx_laser_charge","unconsciousTakeover":"sfx_unconscious", "lifeLost":"sfx_life_lost", "spellBreak":"sfx_spell_break", "stageClear":"sfx_clear", "timeStopStart":"sfx_time_stop", "potionVolley":"sfx_time_stop", "potionCollision":"sfx_invalid", "enemyLineCut":"sfx_spell_break", "fateHit":"sfx_invalid", "fateCoinCollected":"sfx_seal", "scoreExtend":"sfx_clear"}.get(kind, ""))
	if kind == "fateHit" and details.get("effect", "") == "coin-life-loss":
		sound = "" # The following lifeLost event owns this impact's death cue.
	if kind in ["playerOperate", "enemyOperate"]:
		sound = "sfx_seal" if details.get("sealed") == true else "sfx_operate_" + str(details.get("op", "add"))
	if kind == "memoryLaser" and not details.get("cancelled", false):
		sound = "sfx_master_spark_p10"
	if not sound.is_empty():
		_audio.play_sfx(sound)
	_record("event", {"id":id,"kind":kind,"atMs":event.get("atMs"),"details":details})
	if kind in ["lifeLost", "spellResult", "spellBreak", "stageClear", "draw"]:
		_pending_input = {} # Never execute a stale UI-held input after a major transition.

func _event_hold(event: Dictionary) -> float:
	# Wall-time presentation only. Both clocks and core remain frozen together.
	# Reduced motion keeps identical readable holds, so settings cannot change balance.
	match str(event.get("kind", "")):
		"unconsciousTakeover": return 1.65
		"lifeLost": return 1.15
		"spellResult": return 1.35
		"spellBreak": return 0.0
		"stageClear": return 0.90
		"timeStopStart": return 0.65
		"timeStopEnd": return 0.35
		"memoryLaser": return 0.35 if event.get("details", {}).get("cancelled", false) else 1.65
		"laevatein", "ripple", "gapSwap": return 0.40
		"bombUsed": return 1.10
		"draw": return 0.85
		"nuclearExplosion", "nuclearExtinguish": return 0.80
		"reactorQuenched": return 0.35
		"poisonApplied": return 0.55
		"playerOperate", "enemyOperate", "forecastMiss":
			return 1.0 if _time_stop_presentation else 0.0
	return 0.0

func _reveal_cinematic_state() -> void:
	if _cinematic_reveal.is_empty(): return
	_view.show_snapshot(_cinematic_reveal)
	_sync_battle_overlays(_cinematic_reveal)
	_backdrop.show_snapshot(_cinematic_reveal)
	_fx.show_snapshot(_cinematic_reveal, _view.get_hand_rects(_fx), bool(_settings.reduced_motion), _view.get_operator_rects(_fx))
	_cinematic_reveal.clear()
	_cinematic_reveal_wait = 0.0

func _advance_cinematic() -> void:
	_reveal_cinematic_state()
	while not _cinematic.is_empty():
		var event: Dictionary = _cinematic.pop_front()
		_present_event(event)
		_cinematic_wait = _event_hold(event)
		if _cinematic_wait > 0.0:
			return # The LAST event must also finish its full hold before releasing input.
	_finish_cinematic()

func _update_feedback_offset() -> void:
	if not is_instance_valid(_impact):
		return
	var offset := Vector2.ZERO
	if _route == "battle" and not _pause.has("menu") and not _pause.has("focus") and not _pause.has("dialogue"):
		offset = _impact.shake_offset()
	_view.position = offset
	_backdrop.position = offset
	_fx.position = offset
	_boundary.position = offset
	_portals.position = offset

func _finish_cinematic() -> void:
	_cinematic_wait = 0.0
	_micro_hitstop = 0.0
	_time_stop_presentation = false
	_render_final()
	_set_pause("cinematic", false)
	_last_tick_usec = Time.get_ticks_usec()
	_finish_result_flow()

func _render_final() -> void:
	if _snapshot.is_empty() or _route!="battle":
		return
	_view.show_snapshot(_snapshot)
	_sync_battle_overlays(_snapshot)
	_backdrop.show_snapshot(_snapshot)
	_refresh_layout()
	var phase_key := str(_snapshot.run.stage) + ":" + str(_snapshot.run.spellIndex)
	if phase_key != _laser_phase:
		_impact.cancel_all()
		_laser_phase = phase_key
		for mark: Dictionary in _snapshot.spell.get("mechanicMarks", []):
			if mark.get("kind") == "laser":
				_audio.play_sfx("sfx_laser_charge")
				break

func _render_countdown() -> void:
	# Countdown changes only timing and current score; avoid copying all public
	# bullet trajectories and portraits on each 50 ms refresh.
	var display: Dictionary = _snapshot.duplicate()
	display.timing = _snapshot.timing.duplicate(true)
	display.score = _snapshot.get("score", {}).duplicate(true)
	var timing: Dictionary = display.timing
	timing.nowMs = _clock_ms
	timing.elapsedMs = _clock_ms - int(timing.phaseStartMs)
	timing.remainingMs = maxi(0, int(timing.phaseLimitMs) - int(timing.elapsedMs))
	timing.player.remainingMs = maxi(0, int(timing.player.readyAtMs) - _clock_ms)
	if timing.get("publicOne") is Dictionary:
		timing.publicOne.remainingMs = maxi(0, int(timing.publicOne.readyAtMs) - _clock_ms)
		timing.publicOne.ready = int(timing.publicOne.remainingMs) == 0
	for enemy: Dictionary in timing.enemies:
		enemy.remainingMs = maxi(0, int(enemy.readyAtMs) - _clock_ms)
	if display.get("score", {}).get("spell") is Dictionary:
		display.score.spell.current = ScoreDisplay.display_bonus(display.score.spell,_clock_ms)
	_view.show_countdown(display.timing, display.get("score", {}))

func _refresh_layout() -> void:
	if not is_instance_valid(_fx) or _snapshot.is_empty() or _layout_refresh_pending:
		return
	_layout_refresh_pending = true
	call_deferred("_refresh_fx_now")

func _refresh_fx_now() -> void:
	_layout_refresh_pending = false
	_interaction_layout_dirty = true
	if is_instance_valid(_fx) and not _snapshot.is_empty() and _route=="battle":
		_sync_battle_overlays(_view._snapshot if _pause.has("cinematic") else _snapshot)
		_fx.show_snapshot(_view._snapshot if _pause.has("cinematic") else _snapshot, _view.get_hand_rects(_fx), bool(_settings.reduced_motion), _view.get_operator_rects(_fx))
		_fx.refresh_operation_geometry()

func _on_drag(source: String, pointer: Vector2, target: String) -> void:
	var global := _view.get_global_transform_with_canvas() * pointer
	if _cursor_bullets_active() and _cursor_mouse_down:
		# GameView has now crossed its eight-pixel threshold and activated drag.
		_capture_interaction_pointer(global)
	var local := _fx.get_global_transform_with_canvas().affine_inverse() * global
	var selected := str(_view.get("_op"))
	_fx.show_drag_feedback(source, local, target, _view.get_hand_rects(_fx), bool(_settings.reduced_motion), selected, _view.get_operator_rects(_fx))
	if selected != _drag_operator:
		_drag_operator = selected
		if not selected.is_empty() and _view.has_method("get_operator_rects"):
			_impact.gate_feedback(selected, _view.get_operator_rects(_impact), bool(_settings.reduced_motion))
			_audio.play_sfx("sfx_ui_select")

func _clear_drag_feedback() -> void:
	_drag_operator = ""
	_fx.clear_drag_feedback()

func _on_input_rejected(action: Dictionary, code: String, reason: String) -> void:
	# Local reproduction evidence uses public observations only: never save, RNG or future actions.
	var controls: Dictionary = {}
	for id: String in _view._hand_buttons:
		var bead: Button = _view._hand_buttons[id]
		controls[id] = {"disabled":bead.disabled,"visible":bead.is_visible_in_tree(),
			"mouseFilter":bead.mouse_filter}
	for id: String in _view._source_buttons:
		var bead: Button = _view._source_buttons[id]
		controls[id] = {"disabled":bead.disabled,"visible":bead.is_visible_in_tree(),
			"mouseFilter":bead.mouse_filter,"rect":str(bead.get_global_rect())}
	var report := {"clientVersion":VERSION,"recordedAt":Time.get_datetime_string_from_system(true),
		"code":code,"reason":reason,"action":action.duplicate(true),
		"route":_route,"pauseReasons":_pause.keys(),"viewPaused":_view.is_view_paused(),
		"viewPauseReasons":_view._pause_reasons.keys(),"numberControls":controls,
		"workerBusy":_worker.is_busy(),"clockMs":_clock_ms,
		"publicSourceInput":_view.public_source_metrics.duplicate(true),
		"publicSnapshot":_snapshot.duplicate(true),"publicPreview":_public_preview(action)}
	_atomic_json(_save_dir + "last-input-report.json", report)
	_record("input_rejected", {"code":code,"reason":reason,"action":action.duplicate(true)})

func _finish_result_flow() -> void:
	if _snapshot.is_empty() or _route!="battle" or _pause.has("menu") or _pause.has("focus"):
		return
	if _chapter.visible or _tutorial.visible:
		return
	if not _practice_intro_scene.is_empty():return
	if _presentation_ledger.get("tutorial", "disabled") == "pending" and "prologue" in _story.completed:
		_play_tutorial()
		return
	if _story.has_story():
		_play_next_scene()
	elif _snapshot.run.phase != "battle":
		_set_pause("menu", true)
		_show_route("ending_prompt" if _should_invite_extra() else "result")
	elif _route == "battle":
		if _view.has_method("resume_battle_layout"):_view.resume_battle_layout()
		_view.visible = true
		_backdrop.visible = true
		_fx.visible = true
		_impact.visible = true
		_sync_battle_overlays(_snapshot)
		_start_agent_arrival_if_ready()
		_start_p28_entry_if_ready()
		_audio.play_music(MusicPolicy.battle_track(_snapshot.run), 250)

func _start_p28_entry_if_ready()->void:
	if not _pause.is_empty() or _story.has_story() or not _practice_intro_scene.is_empty():return
	if str(_snapshot.run.phaseId) != "flandre-alone": return
	var key := str(_snapshot.run.phaseId) + ":" + str(_snapshot.timing.get("phaseStartMs", 0))
	if _entry_layout_pending or _p28._entry_key == key: return
	_entry_layout_pending = true
	_entry_layout_generation += 1
	_set_pause("entry_layout", true)
	_begin_entry_after_layout(_entry_layout_generation, str(_story.run_id), key)

func _begin_entry_after_layout(generation: int, run_id: String, key: String) -> void:
	# Hidden dialogue controls retain old container rects. Let the deferred
	# battle layout and its container sort finish before capturing the anchors.
	var previous := Rect2()
	var stable := 0
	while stable < 2:
		await get_tree().process_frame
		if generation != _entry_layout_generation or run_id != _story.run_id or _route != "battle": return
		var visuals: Dictionary = _view.get_actor_visuals(_p28)
		var current: Rect2 = visuals.get("doll", {}).get("rect", Rect2())
		# Actor visuals may expose a different rect key; the interaction area is
		# also governed by the same deferred containers and must be stable.
		if current.size == Vector2.ZERO: current = _interaction_rect()
		stable = stable + 1 if current.is_equal_approx(previous) and current.size.x > 0 else 0
		previous = current
	_entry_layout_pending = false
	_set_pause("entry_layout", false)
	if not _pause.is_empty() or _story.has_story(): return
	if key != str(_snapshot.run.phaseId) + ":" + str(_snapshot.timing.get("phaseStartMs", 0)): return
	if _p28.begin_entry(_snapshot,_interaction_rect(),bool(_settings.reduced_motion),_view.get_actor_visuals(_p28)):
		_view.set_p28_entry_active(true)
		_set_pause("p28_entry",true)

func _on_p28_entry_finished()->void:
	_view.set_p28_entry_active(false)
	_set_pause("p28_entry",false)
	_last_tick_usec=Time.get_ticks_usec()
	if _route=="battle":_refresh_layout()
	_record("p28_entry_finished",{})

func _start_agent_arrival_if_ready()->void:
	if not _agent_arrival_armed or _route!="battle" or not _pause.is_empty() or _story.has_story():return
	if str(_snapshot.get("run",{}).get("phaseId",""))!="yakumo-agent":
		_agent_arrival_armed=false
		return
	_agent_arrival_armed=false
	_presentation_ledger.agentArrivalShown=true
	_set_pause("agent_arrival",true)
	if not _view.start_agent_arrival():_set_pause("agent_arrival",false)
	_persist()

func _on_agent_arrival_finished(cancelled:bool)->void:
	_set_pause("agent_arrival",false)
	if _route=="battle":_refresh_layout()
	_record("agent_arrival",{"cancelled":cancelled})
	_last_tick_usec=Time.get_ticks_usec()

func _play_next_scene() -> void:
	if _route!="battle" or _pause.has("menu") or _pause.has("focus") or _chapter.visible or _tutorial.visible:
		return
	if _dialogue.has_current_scene(): return
	if _view.has_method("prepare_dialogue_layout"):_view.prepare_dialogue_layout()
	if _presentation_ledger.get("tutorial", "disabled") == "pending" and "prologue" in _story.completed:
		_play_tutorial()
		return
	var scene: Dictionary = _story.next_scene()
	if scene.is_empty():
		return
	var chapter_stage := _chapter_for_scene(str(scene.id))
	if chapter_stage >= 0 and not chapter_stage in _presentation_ledger.get("chaptersShown", []):
		_presentation_ledger.chaptersShown.append(chapter_stage)
		_set_pause("chapter",true)
		_set_pause("dialogue",true)
		_impact.cancel_all()
		_view.visible = false
		_fx.visible = false
		_boundary.visible = false
		_portals.visible = false
		_persist() # Shown is durable: continuing a save does not repeat this title.
		_guidance.visible = false
		_hazards.visible = false
		_cursor_bullets.visible = false; _mokou.visible = false; _p28.visible = false
		_chapter.show_chapter(chapter_stage,_catalog.resolve_asset)
		return
	_present_dialogue_scene(scene,_story.playback_actors())

func _present_dialogue_scene(scene:Dictionary,actors:Dictionary)->void:
	_set_pause("dialogue", true)
	_persist()
	_impact.cancel_all()
	_view.clear_transient_presentation()
	_guidance.visible = false
	_hazards.visible = false
	_cursor_bullets.visible = false; _mokou.visible = false; _p28.visible = false
	_view.visible = false # Keep the scene backdrop; avoid duplicate combat/dialogue portraits.
	_backdrop.visible = true
	_fx.visible = false
	_boundary.visible = false
	_portals.visible = false
	_impact.visible = false
	_dialogue.play_scene(scene, actors, _catalog.resolve_asset, {"directions":_story.directions.get(str(scene.id),{}),"reduced_motion":bool(_settings.reduced_motion)})
	_record("story_start", {"id":scene.id})

func _on_scene_finished(id: String) -> void:
	if id==_practice_intro_scene and not id.is_empty():
		_practice_intro_scene=""
		_record("practice_intro_finish",{"id":id})
		_set_pause("dialogue",false)
		_view.visible=true
		_render_final()
		_finish_result_flow()
		return
	if not _story.finish(id):
		return
	_record("story_finish", {"id":id})
	_persist()
	if _story.has_story():
		call_deferred("_play_next_scene")
	else:
		_set_pause("dialogue", false)
		_view.visible = true
		_render_final()
		_finish_result_flow()

func _persist() -> void:
	if _save.is_empty() or _snapshot.is_empty() or _story.run_id.is_empty():
		return
	var extra: bool = str(_snapshot.run.get("campaign", "main")) == "extra"
	if extra:return # Extra is a single sitting; never create or overwrite its old save.
	if _story.campaign != str(_snapshot.run.get("campaign", "main")) or _story.practice != bool(_snapshot.run.practice):
		push_error("战斗与剧情篇章不一致，取消保存以保护原文件。")
		return
	var file := ("extra-practice-save.json" if bool(_snapshot.run.practice) else "extra-save.json") if extra else ("practice-save.json" if bool(_snapshot.run.practice) else "main-save.json")
	if (file == "main-save.json" and _preserve_main_save) or (file == "extra-save.json" and _preserve_extra_save):
		return
	var envelope := {"schema":"tn-desktop-save-1","clientVersion":VERSION,"savedAt":Time.get_datetime_string_from_system(true),"core":_save,"story":_story.export_ledger(),"presentation":_presentation_ledger.duplicate(true)}
	_atomic_json(_save_dir + file, envelope)

func _atomic_json(path: String, data: Dictionary) -> void:
	var result: Dictionary = AtomicJson.new().write_json(path, data)
	if not result.ok:
		push_error("存档" + str(result.message) + " " + str(result.code))

func _load_main_save() -> void:
	_load_campaign_save("main")

func _load_campaign_save(campaign: String) -> void:
	if campaign not in ["main", "extra"]:
		return
	var filename := "extra-save.json" if campaign == "extra" else "main-save.json"
	# Protect only the requested campaign, including rejected imports.
	if FileAccess.file_exists(_save_dir + filename):
		if campaign == "extra":
			_preserve_extra_save = true
		else:
			_preserve_main_save = true
	var envelope := _read_json(_save_dir + filename)
	if envelope.get("schema") != "tn-desktop-save-1" or not envelope.get("core") is Dictionary or not envelope.get("story") is Dictionary:
		_show_save_notice("存档格式无法读取，原文件已保留；可以重新开始游戏。")
		return
	var validation = Story.new()
	validation.configure(_read_json("res://content/story/story.zh-CN.json"), _read_json("res://content/story/dialogue_routes.json"), _read_json("res://content/story/stage_directions.json"))
	if not validation.import_ledger(envelope.story):
		_show_save_notice("剧情存档未通过检查，原文件与当前对局保留。")
		return
	if not _valid_presentation(envelope.get("presentation", {}),str(envelope.story.runInstanceId)):
		_show_save_notice("章节与教学记录未通过检查，原文件保持。")
		return
	if not envelope.core.get("state") is Dictionary:
		_show_save_notice("存档字段格式无效，原文件已保留。")
		return
	var core_state: Dictionary = envelope.core.state
	if validation.campaign != campaign or str(core_state.get("campaign", "main")) != campaign or envelope.story.practice != bool(core_state.get("practice", false)) or envelope.story.practice:
		_show_save_notice("剧情、战斗与所选篇章不匹配，原文件与当前对局保留。")
		return
	_loading_campaign = campaign
	_loading_envelope = envelope
	_scene_epoch+=1
	_set_pause("loading", true)
	var request := {"kind":"import_save","sceneEpoch":_scene_epoch,"payload":envelope.core,"storyLedger":envelope.story.duplicate(true),"presentationLedger":envelope.get("presentation", {}).duplicate(true),"campaign":campaign}
	if _worker.is_busy():
		_pending_control = request
	else:
		_submit(request)

func _reject_story_import(message:String)->void:
	if _snapshot.get("run",{}).get("campaign","main")=="extra":_preserve_extra_save=true
	else:_preserve_main_save=true
	_loading_envelope={}
	_set_pause("menu",true)
	_show_route("title")
	_show_save_notice(message)

func _show_save_notice(message: String) -> void:
	if not is_instance_valid(_save_notice):
		_save_notice = AcceptDialog.new()
		_save_notice.title = "存档提示"
		_save_notice.dialog_autowrap = true
		add_child(_save_notice)
	_save_notice.dialog_text = message
	_save_notice.popup_centered(Vector2i(620, 190))

func _record(kind: String, data: Dictionary) -> void:
	trace.append({"kind":kind,"data":data.duplicate(true)})
	if trace.size() > 2000:
		trace.pop_front()

func _exit_tree() -> void:
	if _worker != null:
		_worker.stop()
	if is_instance_valid(_audio):
		_audio.stop_all()

func _new_presentation() -> Dictionary:
	var easy_main: bool = not bool(_snapshot.run.practice) and str(_snapshot.run.get("campaign","main"))=="main" and str(_snapshot.run.difficulty)=="easy"
	return {"schema":"tn-presentation-2","runInstanceId":_story.run_id,"chaptersShown":[],"tutorial":"pending" if easy_main else "disabled","tutorialStep":0,"endingPromptDismissed":false,"agentArrivalShown":false}

func _valid_presentation(value: Variant, run_id: String) -> bool:
	if not value is Dictionary: return false
	if value.is_empty(): return true # P0.8 and earlier save envelopes.
	if value.has("endingPromptDismissed") and not value.endingPromptDismissed is bool: return false
	if value.has("agentArrivalShown") and not value.agentArrivalShown is bool:return false
	if value.get("schema") not in ["tn-presentation-1", "tn-presentation-2"] or value.get("runInstanceId")!=run_id or not value.get("chaptersShown") is Array or value.get("tutorial") not in ["pending","done","skipped","disabled"]: return false
	var step: Variant = value.get("tutorialStep")
	if not (step is int or step is float) or step!=floor(float(step)) or step<0 or step>(3 if value.get("schema")=="tn-presentation-1" else 7): return false
	var seen: Array = []
	for stage: Variant in value.chaptersShown:
		if not (stage is int or stage is float) or stage!=floor(float(stage)) or stage<0 or stage>5 or int(stage) in seen: return false
		seen.append(int(stage))
	return true

func _restored_presentation(value: Dictionary) -> Dictionary:
	if not value.is_empty():
		var restored := value.duplicate(true)
		if restored.get("schema") == "tn-presentation-1":
			restored.schema = "tn-presentation-2"
			restored.tutorialStep = 0 if restored.get("tutorial") == "pending" else [0,5,6,7][int(restored.get("tutorialStep",0))]
		if bool(_snapshot.run.practice) or str(_snapshot.run.get("campaign","main"))!="main" or str(_snapshot.run.difficulty)!="easy": restored.tutorial="disabled"
		return restored
	var result := _new_presentation()
	result.tutorial = "disabled"
	var old_prologue: bool = "prologue" in _story.pending or _story.playing=="prologue"
	if old_prologue and not _snapshot.run.practice and str(_snapshot.run.get("campaign","main"))=="main" and str(_snapshot.run.difficulty)=="easy":
		result.tutorial = "pending"
		return result # An unfinished old EASY prologue may receive the new optional lesson.
	if str(_snapshot.run.get("campaign","main"))=="main" and not _snapshot.run.practice:
		for stage: int in range(int(_snapshot.run.stage)+1): result.chaptersShown.append(stage)
	return result

func _chapter_for_scene(id: String) -> int:
	if _story.campaign!="main" or _story.practice: return -1
	for stage: int in 6:
		if id=="stage%d_intro" % (stage+1): return stage
	return -1

func _on_chapter_dismissed() -> void:
	_set_pause("chapter",false)
	_persist()
	_play_next_scene.call_deferred()

func _play_tutorial() -> void:
	_guidance.visible = false
	_hazards.visible = false
	_cursor_bullets.visible = false; _mokou.visible = false; _p28.visible = false
	if _tutorial.visible: return
	_set_pause("tutorial",true)
	_set_pause("dialogue",false)
	_view.visible = false
	_fx.visible = false
	_boundary.visible = false
	_portals.visible = false
	_impact.cancel_all()
	_tutorial.show_lesson(int(_presentation_ledger.get("tutorialStep",0)),_catalog.resolve_asset)
	_persist()

func _on_tutorial_completed(skipped: bool) -> void:
	_presentation_ledger.tutorial = "skipped" if skipped else "done"
	_set_pause("tutorial",false)
	_persist()
	_finish_result_flow.call_deferred()


func _sync_battle_overlays(display: Dictionary) -> void:
	if not is_instance_valid(_guidance) or display.is_empty(): return
	if not _battle_board_visible():
		_hide_battle_overlays()
		return
	_sync_boundary_visuals()
	var portals: Dictionary = display.get("spell", {}).get("portals", {})
	_portals.sync(portals, _view.get_hand_rects(_portals), _view.get_operator_rects(_portals), bool(_settings.reduced_motion))
	if not _pause.has("cinematic") and display.get("timing", {}).has("nowMs"):
		display = display.duplicate()
		display.timing = display.timing.duplicate()
		display.timing.nowMs = _clock_ms
	_guidance.show_snapshot(display, _view.get_hand_rects(_guidance), bool(_settings.reduced_motion))
	_guidance.set_pointer(_view.pointer_for(_guidance), _view.focused_hand_id())
	var hazard_anchors: Dictionary = _view.get_hand_rects(_hazards)
	var fire_id: String = str(display.get("spell", {}).get("nuclear", {}).get("fireHandId", ""))
	var attachments: Dictionary = _view.get_hand_attachments(_hazards)
	if attachments.has(fire_id):
		hazard_anchors[fire_id] = Rect2(attachments[fire_id] - Vector2(12, 12), Vector2(24, 24))
	_hazards.sync_snapshot(display, hazard_anchors, _interaction_rect(display), bool(_settings.reduced_motion), _view.get_actor_visuals(_hazards))
	_mokou.sync_snapshot(display,_interaction_rect(display),bool(_settings.reduced_motion))
	_p28.sync_snapshot(display,_interaction_rect(display),bool(_settings.reduced_motion),_view.get_actor_visuals(_p28))
	if bool(display.get("spell",{}).get("mokouHazards",{}).get("active",false)) or bool(display.get("spell",{}).get("fateCoins",{}).get("active",false)):
		_cursor_bullets.cancel_all()
	else:
		_cursor_bullets.sync_snapshot(display,_interaction_rect(display),bool(_settings.reduced_motion))
	_cursor_bullets.set_pointer(_view.pointer_for(_cursor_bullets),_cursor_mouse_down and not _view._drag.is_empty())
	var board_visible: bool = _route == "battle" and _view.visible and not _dialogue.visible and not _chapter.visible and not _tutorial.visible
	_guidance.visible = board_visible
	_portals.visible = board_visible and bool(portals.get("active", false))
	if not board_visible: _hazards.visible = false
	if not board_visible: _cursor_bullets.visible = false; _mokou.visible = false; _p28.visible = false
	_sync_pause_panel()

func _tick_battle_visuals(delta: float) -> void:
	# Called only after effective battle time advances. Pauses/AI/presentation freeze flight.
	# Geometry and public rules sync on snapshots/layout changes. Per-frame work
	# advances cached particles instead of rebuilding the full overlay state.
	var moved:bool=_view.advance_flandre_motion(float(_clock_ms))
	if _view.has_method("advance_dream_motion"):moved=_view.advance_dream_motion(float(_clock_ms)) or moved
	if _view.has_method("advance_volcano_motion"):moved=_view.advance_volcano_motion(float(_clock_ms)) or moved
	if moved:
		_fx.refresh_moving_anchors(_view.get_hand_rects(_fx), _view.get_operator_rects(_fx))
		if not _view._source.is_empty():
			_fx.show_drag_feedback(_view._source, _view.pointer_for(_fx), _view._target, _view.get_hand_rects(_fx), bool(_settings.reduced_motion), _view._op, _view.get_operator_rects(_fx))
	_guidance.set_pointer(_view.pointer_for(_guidance), _view.focused_hand_id())
	_guidance.advance(delta)
	if _fx.has_method("advance_timing"): _fx.advance_timing(float(_clock_ms))
	_hazards.advance_visual(delta)
	_cursor_bullets.advance_visual(delta)
	_mokou.advance_visual(delta)
	_p28.advance_visual(delta)
	_hazards.advance_battle(delta)
	if _hazards.has_method("advance_timing"): _hazards.advance_timing(_clock_ms)
	_cursor_bullets.advance_timing(_clock_ms)
	_mokou.advance_timing(_clock_ms)
	_p28.advance_timing(_clock_ms)
	_p28.set_pointer(_view.pointer_for(_p28))
	_mokou.set_pointer(_view.pointer_for(_mokou),_cursor_mouse_down and not _view._drag.is_empty())
	_cursor_bullets.set_pointer(_view.pointer_for(_cursor_bullets),_cursor_mouse_down and not _view._drag.is_empty())
	if _ice_dragging: return
	var path: PackedVector2Array = _view.pending_operation_path(_hazards)
	if path.size() < 2: return
	var collision: Dictionary = _hazards.collision_with_path(path)
	if not collision.is_empty():
		_hazards.play_line_break(path, collision.get("position", path[-1]))
		_view.interrupt_operation_line()
		_record("ice_line_break", {"iceId":collision.get("iceId", ""), "clockMs":_clock_ms})
	elif _view._drag.is_empty():
		# Clicking source/operator is a visible pending line, subject to the same ice.
		var endpoint: Vector2 = path[-1]
		var local: Vector2 = _fx.get_global_transform_with_canvas().affine_inverse() * _hazards.get_global_transform_with_canvas() * endpoint
		_fx.show_drag_feedback(_view._source, local, _view._target, _view.get_hand_rects(_fx), bool(_settings.reduced_motion), _view._op, _view.get_operator_rects(_fx))

func _battle_pointer_input(event: InputEvent) -> bool:
	if not is_instance_valid(_hazards): return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and _cursor_bullets_active():
		if event.pressed:
			_cursor_drag_serial += 1
			_cursor_mouse_down = true
			_capture_interaction_pointer(event.position)
		else:
			# The release endpoint belongs to the old drag. Flush it before an
			# operation is accepted, then end the pointer state at the same time.
			_capture_interaction_pointer(event.position,true)
			_cursor_mouse_down = false
			_capture_interaction_pointer(event.position)
	if event is InputEventMouseMotion and _boundary.visible:
		var boundary_state: Dictionary=_view.nested_boundary_state(_boundary) if _view.has_method("nested_boundary_active") and _view.nested_boundary_active() else _view.boundary_metrics
		_boundary.set_pointer(_boundary.get_global_transform_with_canvas().affine_inverse()*event.position,boundary_state)
	if event is InputEventMouseMotion and _interaction_active():
		_capture_interaction_pointer(event.position)
	if event is InputEventMouseMotion:
		var at: Vector2 = _hazards.get_global_transform_with_canvas().affine_inverse() * event.position
		_guidance.set_pointer(_guidance.get_global_transform_with_canvas().affine_inverse() * event.position)
		if _ice_dragging:
			_hazards.update_ice_drag(at)
			return true
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _ice_dragging:
		_ice_dragging = false
		_hazards.cancel_ice_drag()
		return true
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return false
	var at: Vector2 = _hazards.get_global_transform_with_canvas().affine_inverse() * event.position
	if _ice_dragging and not event.pressed:
		_ice_dragging = false
		var dropped: Dictionary = _hazards.end_ice_drag(at)
		if dropped.get("hit",false) and _clock_allowed():
			var command := {"kind":"cool_reactor", "iceId":str(dropped.get("iceId", "")), "cycle":int(dropped.get("cycle", -1))}
			if _worker.is_busy():
				_pending_reactor = {"command":command,"stamp":_input_stamp(command)}
			else:
				_submit({"kind":"step","atMs":_clock_ms,"command":command})
		return true
	if event.pressed and _clock_allowed() and _hazards.begin_ice_drag(at):
		_ice_dragging = true
		_view._clear_selection()
		return true
	return false


func _guard_operation_line() -> bool:
	# Final pointer-release/click check happens BEFORE submission, never after commit.
	if _ice_dragging: return false
	var points: PackedVector2Array = _view.pending_operation_path(_hazards)
	if _mokou_active():
		var burn_path:PackedVector2Array=_view.pending_operation_path(_mokou)
		var burnt:Dictionary=_mokou.collision_with_path(burn_path)
		if not burnt.is_empty():
			_mokou.play_line_burn(burn_path,burnt.position)
			_view.interrupt_operation_line()
			return false
	var collision: Dictionary = _hazards.collision_with_path(points)
	if collision.is_empty(): return true
	_hazards.play_line_break(points, collision.get("position", points[-1]))
	_view.interrupt_operation_line()
	_record("ice_line_break", {"iceId":collision.get("iceId", ""), "clockMs":_clock_ms})
	return false


func _should_invite_extra() -> bool:
	return false # Extra entry is intentionally closed in P30.

func _sync_boundary_visuals() -> void:
	var visible_board: bool=_route=="battle" and _view.visible
	var periodic: bool=visible_board and _view.boundary_active()
	var nested: bool=visible_board and _view.has_method("nested_boundary_active") and _view.nested_boundary_active()
	if not periodic and not nested:
		_boundary.sync(false,Rect2(),bool(_settings.reduced_motion));return
	var protected: Array=_view.get_hand_rects(_boundary).values()
	protected.append_array(_view.get_operator_rects(_boundary).values())
	# Clip foreground light only around actual information, not whole portraits.
	var information: Array[Control]=[_view._status]
	for unit: Control in _view._unit_views.values():
		information.append_array([unit.caption,unit.clock_bar,unit.clock_label])
	var inverse:=_boundary.get_global_transform_with_canvas().affine_inverse()
	for control: Control in information:
		if not control.is_visible_in_tree() or control.size.x<=0 or control.size.y<=0:continue
		var local:=Rect2(Vector2.ZERO,control.size)
		if control is Label:
			var label:=control as Label
			var text_width:=minf(label.size.x,label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x)
			local.position.x=(label.size.x-text_width)*.5;local.size.x=text_width
		protected.append(inverse*control.get_global_transform_with_canvas()*local)
	var arena: Rect2=_view.boundary_rect(_boundary)
	if nested:
		_boundary.sync_nested(true,arena,_view.nested_boundary_rects(_boundary),protected,bool(_settings.reduced_motion))
		var state: Dictionary=_view.nested_boundary_state(_boundary)
		_boundary.set_pointer(state.get("point",_view.pointer_for(_boundary)),state)
	else:
		_boundary.sync(true,arena,bool(_settings.reduced_motion),protected)

func _interaction_active() -> bool:
	return not _snapshot.is_empty() and _snapshot.get("run", {}).get("phase") == "battle" and (bool(_snapshot.get("spell", {}).get("potions", {}).get("active", false)) or bool(_snapshot.get("spell", {}).get("eternity", {}).get("active", false)) or _cursor_bullets_active())

func _fate_active()->bool:
	return bool(_snapshot.get("spell",{}).get("fateCoins",{}).get("active",false)) and _snapshot.get("run",{}).get("phase")=="battle"

func _mokou_active() -> bool:
	return bool(_snapshot.get("spell",{}).get("mokouHazards",{}).get("active",false)) and _snapshot.get("run",{}).get("phase")=="battle"

func _cursor_bullets_active() -> bool:
	return bool(_snapshot.get("spell",{}).get("cursorBullets",{}).get("active",false)) and _snapshot.get("run",{}).get("phase")=="battle"

func _handle_cursor_bullet_hit(event: Dictionary) -> void:
	var details: Dictionary=event.get("details",{})
	if str(details.get("mode",""))!="breakDrag":return
	var token:int=int(details.get("dragToken",-1))
	var same_phase:bool=str(details.get("phaseId",_snapshot.get("run",{}).get("phaseId","")))==str(_snapshot.get("run",{}).get("phaseId",""))
	if not same_phase:return
	var cancelled:bool=false
	if _pending_input.get("command",{}).get("kind")=="submit_operation" and int(_pending_input.get("dragToken",-2))==token:
		_pending_input={};cancelled=true
	if token==_cursor_drag_serial and _cursor_mouse_down and not _view._drag.is_empty():
		if not _view.interrupt_cursor_drag():_view._clear_selection()
		cancelled=true
	if cancelled:_audio.play_sfx("sfx_invalid")

func _interaction_rect(display:Dictionary={}) -> Rect2:
	var state:Dictionary=_snapshot if display.is_empty() else display
	if bool(state.get("spell",{}).get("fateCoins",{}).get("active",false)):return _view.fate_arena_rect(_hazards)
	if str(state.get("run",{}).get("phaseId",""))=="flandre-maze":
		return _hazards.get_global_transform_with_canvas().affine_inverse()*get_viewport().get_visible_rect()
	return _view.battlefield_rect(_hazards).grow(-30)

func _reset_interaction_pointer(preserve_samples:bool=false) -> void:
	_drop_interaction_path(preserve_samples)
	if not preserve_samples:_mokou_drag_path={}
	if not preserve_samples:_deferred_cursor_release={}
	_cursor_mouse_down = false
	_cursor_drag_serial += 1

func _drop_interaction_path(preserve_samples:bool=false,leave_at:int=-1) -> void:
	# Invalidating the geometric bridge while AI is busy must not pretend that
	# the physical mouse button was released or allocate a new drag identity.
	if not preserve_samples:
		_pointer_samples.clear()
		_interaction_drain_ms = -1
	_pointer_seed_needed = true
	_pointer_on_board = false
	_last_pointer_in_arena=Vector2(INF,INF)
	_interaction_accum_usec = 0
	if _interaction_active():
		if preserve_samples and _cursor_bullets_active():
			# An ordered delimiter prevents a same-frame exit/re-entry from
			# creating a false chord through bullets. Drain old path, leave, new path.
			if _pointer_samples.is_empty() or not _pointer_samples[-1].get("leave",false):
				_pointer_samples.append({"leave":true,"atMs":_clock_ms if leave_at<0 else leave_at})
			_interaction_drain_ms=maxi(_interaction_drain_ms,_clock_ms)
			_pointer_leave_pending=false
		else:_pointer_leave_pending = true
	if is_instance_valid(_hazards) and _hazards.has_method("reset_pointer"): _hazards.reset_pointer()
	if is_instance_valid(_cursor_bullets):_cursor_bullets.reset_pointer()

func _on_viewport_changed() -> void:
	_reset_interaction_pointer()
	_interaction_layout_key = ""
	_interaction_layout_dirty = true
	_refresh_layout()

func _capture_interaction_pointer(viewport_point: Vector2, final_endpoint:bool=false) -> void:
	if not _clock_allowed(): return
	if _worker.is_busy() and _worker_kind != "interact" and not _cursor_bullets_active():
		if _pointer_on_board: _drop_interaction_path(false)
		return
	# Cursor ribbons stay frozen at the submitted game time during AI work.
	# Retain every real spatial sample at that same time, including MouseUp,
	# then drain in 64-point packets before committing the pending formula.
	# Leaving the arena below still clips/ends the path; phase changes clear it.
	_pointer_inside_window = true
	var area := _interaction_rect()
	var local: Vector2 = _hazards.get_global_transform_with_canvas().affine_inverse() * viewport_point
	if not area.has_point(local):
		if _pointer_on_board:
			var exit_at:int=_clock_ms
			if _cursor_bullets_active() and _last_pointer_in_arena.is_finite():
				# Keep the swept segment up to its actual first exit, then end it.
				var start:Vector2=_last_pointer_in_arena
				var delta:Vector2=local-start
				var fraction:float=1.0
				if delta.x>0:fraction=minf(fraction,(area.end.x-start.x)/delta.x)
				elif delta.x<0:fraction=minf(fraction,(area.position.x-start.x)/delta.x)
				if delta.y>0:fraction=minf(fraction,(area.end.y-start.y)/delta.y)
				elif delta.y<0:fraction=minf(fraction,(area.position.y-start.y)/delta.y)
				var edge:Vector2=(start+delta*clampf(fraction,0,1)-area.position)/area.size
				# Quiet ticks already swept a stationary cursor up to authority;
				# never backdate the clipped edge before that committed time.
				var start_at:int=maxi(_last_pointer_in_arena_ms,int(_snapshot.timing.nowMs))
				if _worker.is_busy():start_at=_clock_ms
				exit_at=int(round(lerpf(float(start_at),float(_clock_ms),clampf(fraction,0,1))))
				_pointer_samples.append({"atMs":exit_at,"x":clampf(edge.x,0,1),"y":clampf(edge.y,0,1),"dragging":_cursor_mouse_down and bool(_view._drag.get("active",false)),"dragToken":_cursor_drag_serial,"dragSource":str(_view._source),"dragOp":str(_view._op)})
			_drop_interaction_path(_cursor_bullets_active(),exit_at)
			if _cursor_bullets_active():
				# A line may not leave the collision arena and re-enter immune.
				_view._clear_selection()
				_cursor_mouse_down=false
				_cursor_drag_serial+=1
		_pointer_on_board = false
		_pointer_seed_needed = false
		return
	_pointer_on_board = true
	_last_pointer_in_arena=local
	_last_pointer_in_arena_ms=_clock_ms
	if _hazards.has_method("set_pointer"): _hazards.set_pointer(local, true)
	var point := (local - area.position) / area.size
	# Retain the complete sampled path, including bends; never turn a zigzag
	# into a fabricated straight swipe. Flush in batches before ordinary work.
	var sample:Dictionary={"atMs":_clock_ms,"x":point.x,"y":point.y}
	if _cursor_bullets_active():
		sample.dragging=_cursor_mouse_down and bool(_view._drag.get("active",false))
		sample.dragToken=_cursor_drag_serial
		if _mokou_active():
			sample.dragSource=str(_view._source);sample.dragOp=str(_view._op)
			var source_rect:Rect2=_view.get_hand_rects(_mokou).get(_view._source,Rect2())
			var path:PackedVector2Array=[]
			if source_rect.size!=Vector2.ZERO:path.append(source_rect.get_center())
			if not _view._op.is_empty():path.append(_view.get_operator_rects(_mokou).get(_view._op,Rect2()).get_center())
			path.append(_mokou.get_global_transform_with_canvas().affine_inverse()*viewport_point)
			_mokou_drag_path={"token":_cursor_drag_serial,"points":path}
	_pointer_samples.append(sample)
	_pointer_seed_needed = false
	if _pointer_samples.size() >= 64: _flush_interaction_input(true)

func _flush_interaction_input(force: bool = false, allow_paused:bool=false) -> bool:
	if not _interaction_active() or (not _clock_allowed() and not allow_paused) or _worker.is_busy(): return false
	# A pause/dialogue delimiter has no geometry. Settle it before collecting
	# anchors from a hidden scene; that scene deliberately exposes no controls.
	if not _pointer_samples.is_empty() and _pointer_samples[0].get("leave",false):
		var delimiter:Dictionary=_pointer_samples.pop_front()
		_submit({"kind":"interact","atMs":maxi(int(_snapshot.timing.nowMs),int(delimiter.atMs)),"command":{"kind":"pointer_leave","phaseId":str(_snapshot.run.phaseId)}})
		return true
	var area := _interaction_rect()
	if area.size.x <= 1 or area.size.y <= 1: return false
	if _interaction_layout_dirty:
		_interaction_layout_dirty = false
		var points := {}
		var hand_rects: Dictionary = {} if _fate_active() else _view.get_interaction_hand_rects(_hazards)
		var operator_rects: Dictionary = {} if _fate_active() else _view.get_operator_rects(_hazards)
		for id: String in hand_rects:
			var point: Vector2 = (hand_rects[id].get_center() - area.position) / area.size
			points[id] = [snappedf(clampf(point.x, 0, 1), 0.00001), snappedf(clampf(point.y, 0, 1), 0.00001)]
		for op: String in operator_rects:
			var point: Vector2 = (operator_rects[op].get_center() - area.position) / area.size
			points["op-" + op] = [snappedf(clampf(point.x, 0, 1), 0.00001), snappedf(clampf(point.y, 0, 1), 0.00001)]
		var key := str(_snapshot.run.phaseId) + JSON.stringify(points)+str(area.size)
		if key != _interaction_layout_key:
			_interaction_layout_key = key
			if not _cursor_bullets_active():_pointer_samples.clear()
			_pointer_seed_needed = true
			var layout_at:int=_clock_ms
			if _cursor_bullets_active() and not _pointer_samples.is_empty():
				layout_at=int(_snapshot.timing.nowMs)
				_interaction_drain_ms=maxi(_interaction_drain_ms,_clock_ms)
			_submit({"kind":"interact", "atMs":layout_at, "command":{"kind":"interaction_layout", "phaseId":str(_snapshot.run.phaseId), "points":points, "aspect":area.size.x / area.size.y}})
			return true
	if _pointer_seed_needed and _pointer_inside_window and not allow_paused:
		_capture_interaction_pointer(get_viewport().get_mouse_position())
		force = true
	if _pointer_samples.is_empty() or (not force and _interaction_accum_usec < 50000): return false
	var count:int=mini(64,_pointer_samples.size())
	for i:int in count:
		if _pointer_samples[i].get("leave",false):count=i;break
	var samples: Array = _pointer_samples.slice(0, count)
	_pointer_samples = _pointer_samples.slice(samples.size())
	_interaction_accum_usec = 0
	var until := _clock_ms
	if not _pointer_samples.is_empty():
		# Drain bursts without advancing authority past any unprocessed point.
		# Preserve the already displayed clock, and drain before new clock/input.
		_interaction_drain_ms = maxi(_interaction_drain_ms, _clock_ms)
		until = int(samples[-1].atMs)
	elif _interaction_drain_ms>=0 and until>=_interaction_drain_ms:
		# This request owns the last captured batch. New mouse events arriving
		# during its execution must not extend that old drain indefinitely.
		# The worker still serializes authority; visual time is rule-bounded.
		_interaction_drain_ms=-1
	_submit({"kind":"interact", "atMs":until, "command":{"kind":"pointer_samples", "phaseId":str(_snapshot.run.phaseId), "samples":samples}})
	return true

