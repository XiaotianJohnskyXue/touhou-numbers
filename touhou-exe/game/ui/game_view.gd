class_name TnGameView
extends Control
## tn-exe-port-1 presentation only. Root owns routes, clocks, saves and all rules.

signal command_requested(command: Dictionary)
signal navigation_requested(route: String, options: Dictionary)
signal cinematic_started(id: String)
signal cinematic_finished(id: String)
## pointer is local to this GameView. Root converts it into the FX canvas.
signal drag_feedback(source_id: String, pointer: Vector2, target_id: String)
signal drag_cleared
signal input_rejected(action: Dictionary, code: String, reason: String)
signal agent_arrival_finished(cancelled: bool)

const P28_GEOMETRY = preload("res://core/tn_p28_geometry.gd")
const MOKOU_MOTION = preload("res://core/tn_mokou.gd")
const DREAM_MOTION = preload("res://core/tn_dream.gd")
const TITLE_BACKDROP = preload("res://ui/title_backdrop.gd")
const TITLE_ITEM = preload("res://ui/title_menu_item.gd")
const PRACTICE_MENU = preload("res://ui/practice_menu.gd")
const CHARACTER_NUMBERS = preload("res://ui/character_numbers.gd")
const PORTRAIT_STATES = preload("res://ui/portrait_states.gd")
const HAND_ORB = preload("res://ui/hand_orb.gd")
const RESULT_PANEL = preload("res://ui/result_panel.gd")
const SCORE_RECORDS=preload("res://ui/score_records.gd")
const PRACTICE_CONTENT = preload("res://core/tn_p23_content.gd")
const AGENT_ARRIVAL = preload("res://ui/agent_arrival.gd")
const FLANDRE_MOTION=preload("res://ui/flandre_motion.gd")
const PORTAL_ROUTER = preload("res://ui/tn_portal_router.gd")
const BOUNDARY = preload("res://ui/tn_boundary_geometry.gd")
const NESTED_BOUNDARY = preload("res://ui/tn_nested_boundary_geometry.gd")
const NESTED_POINTER = preload("res://ui/tn_nested_pointer.gd")
const ENDING_PROMPT = preload("res://ui/ending_prompt.gd")
const OPS: Dictionary = {"add": "＋", "sub": "−", "mul": "×", "div": "÷"}
const INK := Color("e7e9df")
const MUTED := Color("9ab1bd")
const GOLD := Color("ddc18b")
const CYAN := Color("9cd4df")
const RED := Color("e0a091")
var _snapshot: Dictionary = {}
var _preview: Callable
var _resolver: Callable
var _route: String = "title"
var _settings_pause_return := false
var _settings_return_route := "title"
var _p28_layer: Control
var _p28_side_gates: Dictionary = {}
var _p28_saved: Array[Dictionary] = []
var _p30_coop_controls:Array[Dictionary]=[]
var _p30_coop_key:=Rect2()
var _p28_entry_active := false
var _p28_suspended:=false
var _p28_fate_saved:Dictionary={}
var _volcano_base_hands: Dictionary = {}
var _volcano_bead_sizes:Dictionary={}
var _volcano_clock_states:Array[Dictionary]=[]
var _volcano_bomb_state:Dictionary={}
var _volcano_layout_key: Array = []
var _volcano_layer: Control
var _volcano_saved: Array[Dictionary] = []
var _volcano_group_states:Array=[]
var _volcano_suspended := false
var _volcano_now := -1.0
var _volcano_hand_area := Rect2()
var _volcano_source_state: Dictionary = {}
var _volcano_hands_positioned := false
var _dream_layer: Control
var _dream_return_actors: Control
var _dream_saved: Array[Dictionary] = []
var _dream_suspended := false
var _dream_now := -1.0
var _arrival_layer: Control
var _arrival_pending := false
var _arrival_generation := 0
var _arrival_origins: Dictionary = {}
var _pause_reasons: Dictionary = {}
var _source: String = ""
var _portals := PORTAL_ROUTER.new()
var _portal_press := ""
var _op: String = ""
var _target: String = ""
var _drag: Dictionary = {}
var _suppress_click_until: int = 0
var _difficulty: String = "normal"
var _practice_campaign := "main"
var _practice_stage := 0
var _reduced_motion: bool = false
var _body: VBoxContainer
var _battle: HBoxContainer
var _page: VBoxContainer
var _board: VBoxContainer
var _enemy_row: HBoxContainer
var _player_row: HBoxContainer
var _sources_row: VBoxContainer
var _op_row: HBoxContainer
var _op_frame_space: MarginContainer
var _heading: Label
var _formation: Label
var _meta: Label
var _notice: Label
var _status: Label
var _status_slot: Control
var _queue: Label
var _event_text: Label
var _pause_label: Label
var _score: Label
var _phase_clock: Label
var _phase_time: ProgressBar
var _spell_score: Label
var _lives: Label
var _bomb: Button
var _cancel_queue: Button
var _log: TextEdit
var _hand_buttons: Dictionary = {}
var _op_buttons: Dictionary = {}
var _source_buttons: Dictionary = {}
var _timers: Dictionary = {}
var _roster_signature: String = ""
var _source_signature: String = ""
var _seen_events: Dictionary = {}
var _built: bool = false
var _missing_assets: Dictionary = {}
var _number_font: Font
var _menu_paper: Control
var _backdrop: ColorRect
var _heart_icons: Array[TextureRect] = []
var _hand_labels: Dictionary = {}
var _player_portraits: VBoxContainer
var _enemy_portraits: HBoxContainer
var _memory_frame: Control
var _memory_cutin: TextureRect
var _memory_caption: Label
var _memory_timer: Timer
var _portrait_signature: String = ""
var _continue_available: bool = false
var _extra_continue_available: bool = false
var _continue_button: Button
var _busy: bool = false
var _feedback_before_busy: String = ""
var _unit_views: Dictionary = {}
var _flandre_motion=FLANDRE_MOTION.new()
var _flandre_layer:Control
var _flandre_units:Array[Control]=[]
var _flandre_epoch:=-1
var _flandre_now:=-1.0
var _flandre_revision:=0
var flight_metrics:={"transitions":0,"positionUpdates":0,"reparents":0}
var _header: HBoxContainer
var _header_rule: HSeparator
var _menu_art: TextureRect
var _menu_buttons: Array[Button] = []
var _input_feedback: PackedStringArray = []
var _record_panel: VBoxContainer
var _records_toggle: Button
var _enemy_band: Control
var _feedback_until: int = 0
var _feedback_message: String = ""
var _feedback_is_error: bool = false
var _pointer_world := Vector2(-10000,-10000)
var _keyboard_reveal := false
var _battle_input: Callable
var _operation_guard: Callable
var _meta_base := ""
var _fog_refresh_pending := false
var _fog_reveal_cache: Dictionary = {}
var _boundary_side := 0
var _boundary_edge_armed := true
var _boundary_warp_echo := Vector2(INF, INF)
var _boundary_last := Vector2(INF, INF)
var _nested_state: Dictionary = {}
var _nested_pointer := NESTED_POINTER.new()
var _nested_transition_until := 0
var _nested_layout_key: Array=[]
var _nested_layout: Array[Rect2]=[]
var nested_metrics := {"motions":0, "warps":0, "echoes":0}
var boundary_metrics := {"warps":0, "clamps":0, "motions":0}
var public_source_metrics := {"presses":0,"eligiblePresses":0,"dragStarts":0,"rejections":0,"lastRejection":{}}
var ui_metrics := {"fullControlRefreshes":0, "fogHandRefreshes":0, "previewRefreshes":0, "previewCalls":0, "countdownRefreshes":0}

func _process(_delta: float) -> void:
	if _fog_refresh_pending:
		_fog_refresh_pending = false
		_refresh_fog_visibility()


func _ready() -> void:
	_build()
	resized.connect(_boundary_resized)
	_board.resized.connect(_boundary_resized)
	get_viewport().size_changed.connect(_boundary_resized)
	if not _snapshot.is_empty():
		show_snapshot(_snapshot)
	show_route(_route)
	if get_viewport().has_signal("mouse_exited"):
		get_viewport().connect("mouse_exited", _pointer_left_window)
	_pause_label.visible = false # Dedicated PausePanel owns the pause presentation.
	_pause_label.text = "已暂停 · 点击“暂停 / 继续”恢复"

func _style(bg: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _build() -> void:
	if _built:
		return
	_built = true
	var ui_theme := Theme.new()
	var fallback := SystemFont.new()
	fallback.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "SimHei"])
	ui_theme.default_font = fallback
	ui_theme.default_font_size = 24
	ui_theme.set_color("font_color", "Label", INK)
	ui_theme.set_color("font_color", "Button", INK)
	ui_theme.set_color("font_disabled_color", "Button", Color("657581"))
	ui_theme.set_stylebox("normal", "Button", _style(Color("1c303c"), Color("40545d")))
	ui_theme.set_stylebox("hover", "Button", _style(Color("29444e"), CYAN))
	ui_theme.set_stylebox("pressed", "Button", _style(Color("4b453a"), GOLD))
	ui_theme.set_stylebox("focus", "Button", _style(Color(0, 0, 0, 0), GOLD))
	ui_theme.set_stylebox("disabled", "Button", _style(Color("18252e"), Color("2b3a43")))
	theme = ui_theme
	_menu_art = TextureRect.new()
	_menu_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_menu_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_menu_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_art)
	_menu_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = ColorRect.new()
	_backdrop.color = Color("101c26")
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.show_behind_parent = false
	add_child(_backdrop)
	_menu_paper = TITLE_BACKDROP.new()
	add_child(_menu_paper)
	_menu_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_paper.hide()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	margin.add_child(_body)
	_header = HBoxContainer.new()
	_header.add_theme_constant_override("separation",20)
	var header := _header
	_body.add_child(header)
	var brand := _label("东方凑十录", 22, MUTED)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score = _label("SCORE  000000000", 25, GOLD)
	_score.name = "ScoreTotal"
	header.add_child(_score)
	header.add_child(brand)
	header.add_child(_button("暂停 / 继续", func() -> void: _nav("battle", {"intent": "resume" if _pause_reasons.has("menu") else "pause", "reason": "menu"})))
	_records_toggle = _button("对局记录", _toggle_records)
	_records_toggle.name = "RecordsToggle"
	header.add_child(_records_toggle)
	header.add_child(_button("规则手册", func() -> void: _nav("handbook", {})))
	header.add_child(_button("设置", func() -> void: _nav("settings", {})))
	header.add_child(_button("标题", func() -> void: _nav("title", {})))
	_header_rule = HSeparator.new()
	_body.add_child(_header_rule)
	_pause_label = _label("", 22, RED)
	_pause_label.visible = false
	header.add_child(_pause_label)
	header.move_child(_pause_label, 1)
	_page = VBoxContainer.new()
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 14)
	_body.add_child(_page)
	_battle = HBoxContainer.new()
	_battle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle.add_theme_constant_override("separation", 16)
	_body.add_child(_battle)
	_board = VBoxContainer.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.add_theme_constant_override("separation", 2)
	_battle.add_child(_board)
	_board.resized.connect(func() -> void: _fit_roster.call_deferred())
	var info := HBoxContainer.new()
	_board.add_child(info)
	_meta = _label("", 20, MUTED)
	_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_meta)
	_lives = _label("生命", 22, RED)
	info.add_child(_lives)
	for index: int in 3:
		var heart := TextureRect.new()
		heart.name = "LifeHeart" + str(index)
		heart.custom_minimum_size = Vector2(30, 30)
		heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(heart)
		_heart_icons.append(heart)
	_bomb = _button("BOMB", func() -> void: command_requested.emit({"kind": "bomb"}))
	_bomb.name = "Bomb"
	_bomb.custom_minimum_size = Vector2(300, 38)
	_bomb.add_theme_font_size_override("font_size", 20)
	_heading = _label("", 32, GOLD)
	_heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var phase_heading := HBoxContainer.new()
	phase_heading.add_theme_constant_override("separation", 20)
	_board.add_child(phase_heading)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phase_heading.add_child(_heading)
	_formation = _label("", 19, CYAN)
	_formation.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_phase_clock = _label("", 30, INK)
	_phase_clock.name = "PhaseClock"
	_phase_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_phase_clock.custom_minimum_size.x = 230
	phase_heading.add_child(_phase_clock)
	_notice = _label("", 22, CYAN)
	_notice.name = "CurrentResponse"
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.modulate.a=0 # Keep the historic fixed footprint: no drag-time reflow.
	var cue_style := StyleBoxFlat.new()
	cue_style.bg_color = Color(0.035, 0.065, 0.10, 0.68)
	cue_style.border_color = CYAN
	cue_style.border_width_left = 3
	cue_style.content_margin_left = 14
	cue_style.content_margin_right = 12
	cue_style.content_margin_top = 4
	cue_style.content_margin_bottom = 4
	_notice.add_theme_stylebox_override("normal", cue_style)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.custom_minimum_size.y = 42
	_notice.max_lines_visible = 2
	_board.add_child(_notice)
	_spell_score = _label("", 20, GOLD)
	_spell_score.name = "SpellBonusStatus"
	var reward_row := HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", 20)
	_spell_score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spell_score.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_board.add_child(reward_row)
	reward_row.add_child(_spell_score)
	reward_row.add_child(_formation)
	_phase_time = ProgressBar.new()
	_phase_time.name = "PhaseTimeRemaining"
	_phase_time.show_percentage = false
	_phase_time.custom_minimum_size.y = 3
	_phase_time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: String in ["background", "fill"]:
		var time_style := StyleBoxFlat.new()
		time_style.bg_color = Color(0.3, 0.4, 0.45, 0.18) if key == "background" else Color(0.61, 0.83, 0.87, 0.5)
		_phase_time.add_theme_stylebox_override(key, time_style)
	_board.add_child(_phase_time)
	var enemy_band := Control.new()
	_enemy_band = enemy_band
	enemy_band.custom_minimum_size.y = 306
	enemy_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(enemy_band)
	_sources_row = VBoxContainer.new()
	_sources_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sources_row.add_theme_constant_override("separation", 12)
	enemy_band.add_child(_sources_row)
	_sources_row.position = Vector2(8, 0)
	_sources_row.size = Vector2(116, 306)
	_enemy_row = HBoxContainer.new()
	# This full-width layout container overlays the borrowing beads. Its empty
	# space must not consume mouse hits; individual character beads still do.
	_enemy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_row.add_theme_constant_override("separation", 18)
	enemy_band.add_child(_enemy_row)
	_enemy_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_enemy_row.offset_left = 124
	_enemy_row.offset_right = -124
	_enemy_row.sort_children.connect(func() -> void: _layout_sources.call_deferred())
	_op_row = HBoxContainer.new()
	_op_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_op_row.add_theme_constant_override("separation", 18)
	_op_frame_space=MarginContainer.new()
	_op_frame_space.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_board.add_child(_op_frame_space)
	_op_frame_space.add_child(_op_row)
	for op: String in OPS:
		var gate := _button(str(OPS[op]), _choose_op.bind(op))
		gate.name = "Op_" + op
		gate.custom_minimum_size = Vector2(126, 62)
		gate.add_theme_font_size_override("font_size", 36)
		gate.tooltip_text = ""
		_op_buttons[op] = gate
		_op_row.add_child(gate)
	_status = _label("取数 → 经过算符 → 落到对侧", 23, INK)
	_status.name = "OperationFeedback"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.custom_minimum_size.y = 42
	_status.max_lines_visible = 2
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Feedback must never resize the battlefield while a pointer is held.
	# A direct Label child propagated its second cooldown line into VBox's
	# minimum height, triggering the boundary's legitimate resize cancellation.
	_status_slot = Control.new()
	_status_slot.name = "OperationFeedbackSlot"
	_status_slot.custom_minimum_size.y = 72
	_status_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_slot.clip_contents = true
	_board.add_child(_status_slot)
	_status_slot.add_child(_status)
	_status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player_row = HBoxContainer.new()
	_player_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_player_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_player_row)
	var bomb_row := HBoxContainer.new()
	bomb_row.name = "BombBelowPlayerCooldown"
	bomb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_board.add_child(bomb_row)
	bomb_row.add_child(_bomb)
	var queue_row := HBoxContainer.new()
	queue_row.add_theme_constant_override("separation", 12)
	_board.add_child(queue_row)
	_queue = _label("暂存 0 / 1", 18, MUTED)
	_queue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_queue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_queue.clip_text = true
	queue_row.add_child(_queue)
	_cancel_queue = _button("清空暂存", func() -> void: command_requested.emit({"kind": "cancel_queue"}))
	_cancel_queue.name = "CancelQueue"
	_cancel_queue.custom_minimum_size.y = 36
	_cancel_queue.add_theme_font_size_override("font_size", 18)
	queue_row.add_child(_cancel_queue)
	var clear := _button("取消选择", _clear_selection)
	clear.custom_minimum_size.y = 36
	clear.add_theme_font_size_override("font_size", 18)
	queue_row.add_child(clear)
	var side := VBoxContainer.new()
	_record_panel = side
	side.visible = false
	side.custom_minimum_size.x = 350
	side.add_theme_constant_override("separation", 12)
	_battle.add_child(side)
	side.add_child(_label("对局记录", 27, GOLD))
	_event_text = _label("", 18, GOLD)
	_event_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_event_text.max_lines_visible = 2
	_event_text.custom_minimum_size.y = 50
	side.add_child(_event_text)
	_log = TextEdit.new()
	_log.name = "PublicLog"
	_log.editable = false
	_log.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("font_size", 19)
	_log.add_theme_color_override("font_color", INK)
	_log.add_theme_color_override("font_readonly_color", INK)
	_log.add_theme_stylebox_override("normal", _style(Color("101c2a"), Color("40545d")))
	_log.add_theme_stylebox_override("read_only", _style(Color("101c2a"), Color("40545d")))
	side.add_child(_log)
	side.add_child(_button("复制战斗记录", copy_battle_log))
	_player_portraits = VBoxContainer.new()
	add_child(_player_portraits)
	_player_portraits.visible = false
	_enemy_portraits = HBoxContainer.new()
	_enemy_portraits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_portraits.add_theme_constant_override("separation", 8)
	var portrait_frame := Control.new()
	_memory_frame = portrait_frame
	portrait_frame.name = "MemoryCutinFrame"
	portrait_frame.size = Vector2(300, 160)
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# This warning belongs to the battlefield, independent of the record drawer.
	add_child(portrait_frame)
	portrait_frame.add_child(_enemy_portraits)
	_enemy_portraits.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_memory_cutin = TextureRect.new()
	_memory_cutin.name = "MemoryMarisaCutin"
	_memory_cutin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_memory_cutin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_memory_cutin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memory_cutin.visible = false
	portrait_frame.add_child(_memory_cutin)
	_memory_cutin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_memory_cutin.offset_bottom = -32
	_memory_caption = _label("记忆中的魔炮", 20, GOLD)
	_memory_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memory_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memory_caption.visible = false
	portrait_frame.add_child(_memory_caption)
	_memory_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_memory_caption.offset_top = -30
	_memory_timer = Timer.new()
	_memory_timer.one_shot = true
	_memory_timer.wait_time = 0.8
	_memory_timer.timeout.connect(func() -> void:
		_memory_cutin.visible = false
		_memory_caption.visible = false
		_enemy_portraits.visible = true)
	add_child(_memory_timer)
	var footer := _label(str(ProjectSettings.get_setting("application/config/version", "TN-EXE-P0.30.1")) + "  ·  拖拽 / 点击 / Tab + Enter", 17, MUTED)
	_body.add_child(footer)
	_apply_assets()

func _toggle_records() -> void:
	_record_panel.visible = not _record_panel.visible
	_records_toggle.text = "收起记录" if _record_panel.visible else "对局记录"
	_fit_roster.call_deferred()

func _fit_roster() -> void:
	if coop_side_active() and not _p28_saved.is_empty():
		_sync_p28_layout.call_deferred();return
	if not _built or _unit_views.is_empty():
		return
	var enemies: Array = _display_units("enemyUnits")
	var count: int = maxi(1, enemies.size())
	var available := maxf(1.0, _board.size.x - 248.0 - float(count - 1) * 18.0)
	var width := minf(510.0 if count <= 2 else 400.0, available / float(count))
	for unit: Dictionary in enemies:
		var group: Control = _unit_views.get(str(unit.id))
		if group != null and group not in _flandre_units:
			group.custom_minimum_size.x = width
	var players: Array = _snapshot.get("playerUnits", [])
	if players.size() > 1:
		var player_width := minf(480.0, maxf(1.0, _board.size.x - 56.0) / float(players.size()))
		for unit: Dictionary in players:
			var group: Control = _unit_views.get(str(unit.id))
			if group != null:
				group.custom_minimum_size.x = player_width
	if _memory_frame != null:
		var origin := get_global_transform().affine_inverse() * _player_row.global_position
		_memory_frame.position = origin + Vector2(maxf(12.0, (_player_row.size.x - 610.0) * 0.5 - 330.0), 40.0)
	_layout_sources.call_deferred()
	_layout_nested_status.call_deferred()
	_configure_flandre_geometry.call_deferred()

func _hold_feedback(message: String, error: bool = false) -> void:
	_feedback_message = message
	_feedback_is_error = error
	_feedback_until = Time.get_ticks_msec() + (5200 if error else 2800)
	_status.text = message
	_status.tooltip_text = ""
	_status.add_theme_color_override("font_color", RED if error else GOLD)


func _label(text: String, font_size: int = 24, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", 21)
	button.pressed.connect(callback)
	return button

func set_extra_continue_available(available: bool) -> void:
	_extra_continue_available = available

func _nav(route: String, options: Dictionary) -> void:
	navigation_requested.emit(route, options)

func show_route(route: String, options: Dictionary = {}) -> void:
	if route not in ["battle", "settings"]: prepare_dialogue_layout()
	if route not in ["battle", "settings"]:
		_clear_dream_return_actors()
		_restore_volcano_layout()
	if is_instance_valid(_volcano_layer): _volcano_layer.visible = route == "battle" and not _volcano_saved.is_empty()
	if is_instance_valid(_p28_layer): _p28_layer.visible = route == "battle" and coop_side_active()
	if is_instance_valid(_dream_layer): _dream_layer.visible = route == "battle" and not _dream_saved.is_empty()
	if route not in ["battle", "settings"]: cancel_agent_arrival()
	if is_instance_valid(_arrival_layer): _arrival_layer.visible = route == "battle" and bool(_arrival_layer.state().active)
	if route in ["extra", "extra_practice", "extra_spell_practice"]: route = "title"
	_settings_pause_return = route == "settings" and bool(options.get("pause_return", false))
	_settings_return_route = str(options.get("settings_return_route", "title"))
	_boundary_reset()
	_route = route
	if is_instance_valid(_flandre_layer):_flandre_layer.visible=route=="battle" and not _flandre_units.is_empty()
	if options.has("reduced_motion"):
		_reduced_motion = options["reduced_motion"] == true
	if not _built:
		return
	_clear_selection()
	_battle.visible = route == "battle"
	_memory_frame.visible = route == "battle"
	if route != "battle":
		clear_transient_presentation()
	_backdrop.color = Color(0.035, 0.065, 0.10, 0.38) if route == "battle" else Color("101c26")
	_page.visible = route != "battle"
	_header.visible = route == "battle"
	_header_rule.visible = route == "battle"
	_menu_art.visible = route != "battle"
	_menu_paper.visible = route in ["title", "difficulty", "practice", "spell_practice"]
	_menu_buttons.clear()
	if route != "battle":
		_backdrop.color = Color(0.025, 0.045, 0.075, 0.78)
	for child: Node in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	var footer: Label = _body.get_child(-1)
	_nested_spacing()
	footer.add_theme_color_override("font_color", Color("76554a") if route == "title" else MUTED)
	if route == "battle":
		return
	match route:
		"title":
			_build_title()
		"extra":
			_page.add_child(_label("EXTRA  /  造物与造物主", 58, GOLD))
			_page.add_child(_label("魔理沙与荷取先挑战真正的灵梦，再由三人一同降伏机器人。", 27, MUTED))
			_page.add_child(_label("道中两人四手 → Boss三人六手；全队共享冷却、生命与BOMB。", 25, MUTED))
			_page.add_child(_label("EXTRA · 独立难度　/　挑战强度略高于 HARD", 28, GOLD))
			_menu_add(_page,"开始 EXTRA",func() -> void: _nav("battle",{"intent":"new_extra"}))
			_page.add_child(_label("一场完整的额外挑战。",23,MUTED))
		"ending_prompt":
			var ending = ENDING_PROMPT.new()
			ending.configure(_snapshot, _resolver)
			ending.navigation_requested.connect(_nav)
			_page.add_child(ending)
			_menu_buttons.append_array(ending.menu_buttons)
			if _resolver.is_valid(): _menu_art.texture = _resolver.call("bg_ending") as Texture2D
			_backdrop.color = Color(0.035,0.025,0.045,0.68)
		"difficulty":
			_build_difficulty()
		"music_room":
			_page.add_child(_label("Music Room  /  音乐室", 58, GOLD))
			_page.add_child(_label("东方凑十录 · 配乐选集", 26, MUTED))
			for track: Dictionary in [{"id":"bgm_title", "name":"序 · 主菜单"}, {"id":"bgm_rumia", "name":"一 · 光明与黑暗"}, {"id":"bgm_cirno", "name":"二 · 冰冻与烈火"}, {"id":"bgm_satori", "name":"三 · 记忆与意识"}, {"id":"bgm_sakuya", "name":"四 · 刹那与永恒"}, {"id":"bgm_yakumo", "name":"五 · 境界与式神"}, {"id":"bgm_flandre", "name":"六 · 生存与毁灭"}]:
				var available: bool = _resolver.is_valid() and _resolver.call(str(track.id)) is AudioStream
				var entry := _menu_add(_page, str(track.name) + ("" if available else " · 音频不可用"), func() -> void: _nav("music_room", {"intent":"music_preview", "assetId": str(track.id)}))
				entry.disabled = not available
			_menu_add(_page, "Esc  /  返回标题", func() -> void: _nav("title", {}))
		"practice", "extra_practice", "spell_practice", "extra_spell_practice":
			_build_practice(route)
		"settings":
			_page.add_child(_label("Options  /  设置", 48, GOLD))
			_page.add_child(_label("调整显示、声音与动态效果；更改自动保存。", 25, MUTED))
			var fullscreen := CheckButton.new()
			fullscreen.name = "Fullscreen"
			fullscreen.button_pressed = options.get("fullscreen", false) == true
			fullscreen.text = "全屏显示：%s（F11）" % ("开" if fullscreen.button_pressed else "关")
			fullscreen.toggled.connect(func(value: bool) -> void:
				_nav("settings", {"intent": "setting", "key": "fullscreen", "value": value}))
			_page.add_child(fullscreen)
			var motion := CheckButton.new()
			motion.name = "ReducedMotion"
			motion.text = "减少动态效果：%s" % ("开" if _reduced_motion else "关")
			motion.button_pressed = _reduced_motion
			motion.toggled.connect(func(value: bool) -> void:
				_reduced_motion = value
				_nav("settings", {"intent": "setting", "key": "reduced_motion", "value": value}))
			_page.add_child(motion)
			for bus: String in ["Master", "Music", "SFX", "UI"]:
				var bus_name: String = {"Master": "总音量", "Music": "音乐", "SFX": "音效", "UI": "界面声音"}[bus]
				var level := _label("%s · %d%%" % [bus_name, int(options.get(bus, 80))], 24, MUTED)
				_page.add_child(level)
				var volume := HSlider.new()
				volume.min_value = 0
				volume.max_value = 100
				volume.value = float(options.get(bus, 80))
				volume.custom_minimum_size.y = 45
				volume.value_changed.connect(func(value: float) -> void:
					level.text = "%s · %d%%" % [bus_name, int(value)]
					_nav("settings", {"intent": "volume", "bus": bus, "percent": value}))
				_page.add_child(volume)
			var resume_text: String = "返回暂停菜单" if _settings_pause_return else {"title":"返回标题","result":"返回结果"}.get(_settings_return_route,"返回上一页")
			var settings_back := _menu_add(_page, resume_text, _settings_back)
			settings_back.name = "SettingsBack"
		"handbook":
			_page.add_child(_label("规则手册", 43, GOLD))
			var rules := RichTextLabel.new()
			rules.size_flags_vertical = Control.SIZE_EXPAND_FILL
			rules.bbcode_enabled = false
			rules.text = "操作：来源 → 算符 → 对侧落点。来源保持；公共1只写自机队伍。可拖过算符，也可依次点击或 Tab / Enter。\n\n四则：减法取绝对差，除法大数除小数且整除，两数非0；结果为0～99整数且须改变落点；算术结果达到或超过100时取模100（例如99+1=0）。18÷2=9 两种方向均可。\n\n目标：灵梦两手10即封存过段；普通阶段坚持到时限也通过。数符「式神=Agent」需灵梦10、蓝8、橙8共六手封存；「之后就一个人都没有了吗？」芙兰附身灵梦，双手目标改4；借用玩具熊的数字，可双向改写，每次借数使熊更破损，五档饱和后仍可借。Agent按E/N/H/L限时150/120/90/90秒，无人符90秒；Agent超时过段不扣命，无人符未完成则扣1命后过段（残机耗尽则失败）。两者超时都不获取符卡奖励。任一敌人个人全部位置完成就扣1条生命，该角色在自身冷却后恢复本阶段这次抽到的起点。双方每阶段从预设范围随机起点，目标数字不变。正篇六关50阶段。\n\n冷却：灵梦2.16秒，各敌独立计时；正篇阶段时限按难度平衡配置，耐久符16秒。冷却中最多暂存一式，新提交替换旧槽，清空不消耗普通操作。到点重新检查资格。公共1成功借用后独立冷却2.16秒；冷却中仍可暂存，等灵梦与公共1都就绪后执行。其他来源不受该冷却影响。\n\n计分：完成阶段取得过段分；普通符卡奖励开场有效5秒不减，随后随计时线性下降至满额的10%，向下取整到10分。符卡内无掉残、无有效BOMB且在时限内完成目标，才算符卡获取。超时存活仍可过段，但普通符卡获取失败。正式正篇每累计1000万分奖一命，跨多个阈值分别计奖；每局重新计算，练习不奖命。成绩保存在本机，记录难度、总分及完成百分比。暂停和结算/BOMB演出不减少奖励；药瓶符场内时停仍计阶段时间。\n\nBOMB：初始3，上限3。将所有敌手（含封存与未封存）恢复到本阶段这次抽到的起点，不重新抽数；再从自机全队未封存手中随机完成一手，已有封存保持。冷却中也可使用，不消耗或重置自机冷却；演出时双方时间暂停。掉命且存活才补到3。自机仍有未封手时，即使敌方全在起点也能使用；双方均无可改变数字且没有待取消耐久线、BOMB用完、暂停或结束时不能用。永恒的温柔例外：BOMB清除禁切与待到达压力线，不封自机手，仍须坚持16秒。\n\n操作线：暂存线随自机冷却由淡变实；敌方不提前画出拟定操作，正式执行时保留运算光束。觉激光两式后只清被瞄准且未封存的一手，封存则空放。无意识本符中恋只保留立绘与蓄力条，不设置数学手；E/N/H/L每7.5/6/5/4秒接管。恋以子弹命中灵梦为提示，再随机执行一个合法操作；不再按第三式计数。\n\n符卡：萤光现象双方各一亮源，公共1始终发亮可借用，只能从发亮来源出发。完美冻结每次随机冻结两个算符，连续抽到同一对也可能发生。黑雾遮住未封存数字，鼠标光团可照亮；起手后离开照明不会断线。已封存显示“封”，不被雾盖住，也不能继续借用。核热每次有三个算符着火，只有一个安全；运算后随机换位，带火算符额外＋1。切尔诺贝利：直接拖飞冰到空右手火球，不经算符、不耗普通操作；她到行动时刻若火球未灭，我方未封存手归0。每轮场上冰块数量为2/2/3/4，灭火消耗的冰块直到下个火球产生才补回；飞冰撞到未提交运算线会冻碎它，已暂存算式保留。永琳药标可随机出现在敌方未封手或公共1，借入己方时落点归0。咲夜在第1、3、5次自身行动临场执行两次合法运算，不提前画出运算线；时停内第二式临场重算，光束到达后逐次显示结果。数符「式神=Agent」中蓝和橙暂时加入自机队伍，共用自机冷却和一槽暂存，三人六手全部完成可提前击破；超时也过段，但无符卡奖励。\n\n阵容 / 每手目标：露米娅10/10；莉格露在第一关第3段加入，6/6；琪露诺9/9、空0/8；觉5/5/5、恋5/5；咲夜16/16、永琳8/8；橙/蓝/紫各8/8；芙兰首段单体2手、目标4/4；首符「四重存在」展开为四体8手，各4/4，四个身体和数珠在战场内移动，不产生额外虚影；之后芙兰消失，先躲避红蓝绿黄的梅花、菱形、井字、桃形弹阵（红蓝黄由场外收向中心再散开，绿色列阵交错穿场）并借布娃娃封双手，碰弹禁连1.5秒；再挑战只有拖动中碰到连续弹带才断线的「恋之迷宫」，弹带没有可穿的空隙，整条预警后一次实化，左右旋无休息衔接，覆盖全屏；E/N/H/L分别1/2/3/4根。四重存在的四个身体、八云一家各非符的敌方行动保持错峰。\n\n暂停：打开菜单、切换窗口或播放对白时，战斗时间停止。继续游戏后从暂停时刻接着进行。对局记录不会揭露被隐藏的数字。\n\n第四关新符：数符「百年一瞬·长生不老药」在「永恒的温柔」之后出现，只在开场时停1.25秒展开十瓶药，不随咲夜行动重新发药；顺延普通冷却但阶段计时继续；解冻后在场内弹跳。鼠标碰药，仅自机未封存数字变为99；封存手与敌方保持原状，受击后短暂无敌。时符「永恒的温柔」为16秒耐久，自机未封存数字锁在99，不能普通运算；BOMB清除禁切状态与待到达压力线，不封自机手，仍须坚持16秒。压力线有2秒可切；线从自机任一数珠出发（封存手也可作为接口），经过随机算符，指向任一未封存敌手；每条完整到达的线让落点向其目标靠近1，不作四则计算。移动鼠标切断正在伸展的压力线，同时避开向外飞行的三十枚蓝色中玉。碰弹后3秒有效战斗时间内无法切线，重复碰药刷新至该次命中后3秒，暂停时倒计时停止；BOMB仍可使用。无掉残、无BOMB撑到结束即可获取耐久符及满额奖励，不随等待衰减。\n\n第五关空间符：二次元与三次元的界线阻挡中央，左右外缘同高相连；四重结界外框与内框之间鼠标反向，内框与框外正常。神隐开场固定三对同色门，选四个数字和两个算符成对互换所指；一端取用另一端内容，可以从实体算符借数、在实体数字上选算符，也可把数写给实体算符所连的手。公共1不传送。按出口的阵营与封存状态判断许可。三张空间符用鼠标操作，支持拖动或依次点击，不使用Tab跨越端点。\n\n六面后半：芙兰退场后，妹红双手目标均为0。火鸟锁定发射时光标飞行；正直者激光随机从左右发射，多条可以同时扫过；迎着未实化的半透明光柱穿过，白热后才有判定。火鸟命中只清未封自机手并禁连3秒，正直者激光禁连1.5秒，BOMB可救急。蓝色雪帽富士山挡操作线，四则顺时针绕山20秒一圈，灵梦带双手顺时针、妹红带双手逆时针围山旋转；线碰山或火鸟粗尾迹会燃烧断开。数符「蓬莱人偶-to be or not to be」中四个芙兰经侧面的竖排四则主动帮妹红归零；她们的数字只供己方协作，灵梦不能取用或改写，爱丽丝以丝线牵引副算符；自机仍使用主算符。数符「生死有命，富贵在天」为30秒纯BONUS收币加分，到时结束，不设99目标：小町撒币，芙兰大玉、幽幽子蝴蝶与妹红火鸟瞄准发射时光标。每枚钱币即时加1万分；中弹扣1条生命，保留已收钱币与分数；禁收集2秒并同期保护；BOMB只清危险弹，不毁币、不送钱。"
			_page.add_child(rules)
			var return_text := "返回标题" if _snapshot.is_empty() else ("返回战斗（仍暂停）" if _snapshot.get("run",{}).get("phase","") == "battle" else "返回结果")
			_page.add_child(_button(return_text, func() -> void: _nav("battle", {})))
		"score":
			var records=SCORE_RECORDS.new()
			records.configure(options.get("records",[]),str(options.get("recordsError","")),options.get("highScores",{}))
			_page.add_child(records)
			_menu_buttons.append_array(records.menu_buttons)
		"result":
			var result = RESULT_PANEL.new()
			result.configure(_snapshot,_resolver,options)
			result.navigation_requested.connect(_nav)
			result.copy_requested.connect(copy_battle_log)
			_page.add_child(result)
			_menu_buttons.append_array(result.menu_buttons)
			var summary: Dictionary = result.result_summary
			var background_id: String = "bg_banquet" if summary.extraClear else "bg_ending" if summary.fullClear else ("bg_prologue_shrine" if summary.stage == 0 else "bg_ending") if summary.extra else ["bg_rumia","bg_cirno","bg_satori","bg_sakuya","bg_yakumo","bg_flandre"][clampi(summary.stage,0,5)]
			if _resolver.is_valid():
				var background: Variant = _resolver.call(background_id)
				_menu_art.texture = background as Texture2D if background is Texture2D else null
			_backdrop.color = Color(0.035,0.025,0.045,0.49)

	if route in ["handbook", "result", "score"]:
		_menu_add(_page, "Esc  /  返回标题", func() -> void: _nav("title", {}))
	if not _menu_buttons.is_empty():
		_focus_menu.call_deferred()


func _build_practice(route: String) -> void:
	_menu_art.hide()
	var selection=PRACTICE_MENU.new()
	selection.navigation_requested.connect(_nav)
	selection.choice_changed.connect(func(rank:String,stage:int)->void:_difficulty=rank;_practice_stage=stage)
	selection.menu_changed.connect(func(buttons:Array[Button])->void:_menu_buttons=buttons.duplicate())
	_page.add_child(selection)
	selection.configure("spell" in route,_difficulty,_practice_stage,_resolver,_reduced_motion)


func _build_title() -> void:
	_menu_art.visible = false
	_backdrop.color = Color("f3e7d1")
	var canvas := Control.new()
	canvas.name = "TitleComposition"
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(canvas)
	var portrait := TextureRect.new()
	portrait.name = "TitleReimu"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _resolver.is_valid():
		var asset: Variant = _resolver.call("portrait_reimu_neutral")
		portrait.texture = asset as Texture2D if asset is Texture2D else null
	canvas.add_child(portrait)
	var title := _label("东\n方\n凑\n十\n录", 105, Color("fff3d9"))
	title.name = "TitleName"
	title.add_theme_color_override("font_outline_color", Color("71302b"))
	title.add_theme_constant_override("outline_size", 7)
	title.add_theme_color_override("font_shadow_color", Color(0.28,0.07,0.05,0.55))
	title.add_theme_constant_override("shadow_offset_x", 7)
	title.add_theme_constant_override("shadow_offset_y", 9)
	title.add_theme_constant_override("line_spacing", -12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(title)
	var subtitle := _label("TOUHOU · TENFOLD INCIDENT", 22, Color("7d3931"))
	subtitle.rotation = -PI * 0.5
	canvas.add_child(subtitle)
	var caption := _label("幻想乡 · 数字化异变", 23, Color("71382e"))
	canvas.add_child(caption)
	var menu := VBoxContainer.new()
	menu.name = "TitleMenu"
	menu.add_theme_constant_override("separation", 7)
	canvas.add_child(menu)
	_title_item(menu, "Start", "开始游戏", func() -> void: _nav("difficulty", {}))
	_title_item(menu, "Practice Start", "关卡练习", func() -> void: _nav("practice", {}))
	_title_item(menu, "Spell Practice", "符卡练习", func() -> void: _nav("spell_practice", {}))
	_title_item(menu, "Score", "本机成绩", func() -> void: _nav("score", {}))
	_title_item(menu, "Options", "设置", func() -> void: _nav("settings", {}))
	_title_item(menu, "Music Room", "音乐室", func() -> void: _nav("music_room", {}))
	_title_item(menu, "Quit", "退出游戏", func() -> void: _nav("title", {"intent":"quit"}))
	var help := _label("↑ ↓ 选择  ·  Enter 确认", 20, Color("76554a"))
	canvas.add_child(help)
	var layout := func() -> void:
		var height := canvas.size.y
		var width := canvas.size.x
		portrait.size = Vector2(height * 0.68, height * 0.99)
		portrait.position = Vector2(width * 0.44 - portrait.size.x * 0.5, height - portrait.size.y)
		title.position = Vector2(width * 0.055, height * 0.055)
		title.size = Vector2(175, height * 0.82)
		subtitle.position = Vector2(width * 0.18, height * 0.84)
		caption.position = Vector2(width * 0.05, height * 0.92)
		menu.position = Vector2(width * 0.66, height * 0.21)
		menu.size = Vector2(width * 0.32, 7 * 65 + 6 * 7)
		help.position = Vector2(width * 0.715, height * 0.91)
	canvas.resized.connect(layout)
	layout.call_deferred()

func _title_item(parent: Control, english: String, chinese: String, callback: Callable) -> Button:
	var item = TITLE_ITEM.new()
	item.configure(english, chinese, _reduced_motion)
	item.pressed.connect(callback)
	parent.add_child(item)
	_menu_buttons.append(item)
	return item

func _focus_menu() -> void:
	var focus_index := 1 if _route == "difficulty" else 0
	if _route in ["practice","spell_practice"]: return
	if _route != "battle" and _menu_buttons.size() > focus_index and is_instance_valid(_menu_buttons[focus_index]) and _menu_buttons[focus_index].is_inside_tree():
		_menu_buttons[focus_index].grab_focus()

func _menu_add(parent: Control, text: String, callback: Callable) -> Button:
	var button := _button(text, callback)
	button.custom_minimum_size.y = 62
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	parent.add_child(button)
	_menu_buttons.append(button)
	return button

func set_fullscreen_setting(enabled: bool) -> void:
	# Keep the current page and keyboard focus: rebuilding it can resume or
	# replace a suspended dialogue, and can emit an extra settings callback.
	var toggle := _page.get_node_or_null("Fullscreen") as CheckButton
	if toggle != null:
		toggle.set_pressed_no_signal(enabled)
		toggle.text = "全屏显示：%s（F11）" % ("开" if enabled else "关")

func _settings_back() -> void:
	if _settings_pause_return:
		_nav("battle", {"intent": "pause_return"})
	else:
		_nav(_settings_return_route, {})

func _menu_key(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo:
		return false
	if event.keycode == KEY_ESCAPE:
		if _route in ["practice","spell_practice"]:
			var selection:Node=_page.get_node_or_null("PracticeComposition")
			if selection!=null:selection.go_back()
		elif _route == "settings":
			_settings_back()
		elif _route != "title":
			_nav("title", {})
		get_viewport().set_input_as_handled()
		return true
	if _route not in ["title", "difficulty", "practice", "spell_practice", "music_room", "result", "ending_prompt", "score"]:
		return false
	var available: Array[Button] = []
	for button: Button in _menu_buttons:
		if is_instance_valid(button) and not button.disabled:
			available.append(button)
	if available.is_empty():
		return false
	var current: int = available.find(get_viewport().gui_get_focus_owner())
	if event.keycode in [KEY_UP, KEY_DOWN]:
		var step := -1 if event.keycode == KEY_UP else 1
		available[posmod(current + step, available.size())].grab_focus()
		get_viewport().set_input_as_handled()
		return true
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		available[maxi(0, current)].pressed.emit()
		get_viewport().set_input_as_handled()
		return true
	return false

func _add_difficulties(parent: Control) -> void:
	parent.add_child(_label("难度 · " + _difficulty.to_upper(), 24, MUTED))
	var row := HBoxContainer.new()
	parent.add_child(row)
	for id: String in ["easy", "normal", "hard", "lunatic"]:
		var button := _button(id.to_upper(), func() -> void:
			_difficulty = id
			show_route(_route))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.modulate = GOLD if id == _difficulty else INK
		row.add_child(button)

func bind_assets(resolver: Callable) -> void:
	_resolver = resolver
	if _built:
		_apply_assets()

func _apply_assets() -> void:
	if not _resolver.is_valid():
		return
	# Floating cut-in captions retain a concrete font while the inherited theme changes.
	var cutin_font: Variant = _resolver.call("font_ui")
	if cutin_font is Font and _memory_caption != null:
		_memory_caption.add_theme_font_override("font", cutin_font)
	var supplied_theme: Variant = _resolver.call("ui_theme")
	if supplied_theme is Theme:
		theme = (supplied_theme as Theme).duplicate() as Theme
	# Keep packaged fonts/icons; unify controls with the title's ink and vermilion palette.
	theme.set_stylebox("normal", "Button", _style(Color("24252c"), Color("746657")))
	theme.set_stylebox("hover", "Button", _style(Color("3c3033"), GOLD))
	theme.set_stylebox("pressed", "Button", _style(Color("563337"), Color("e5a89c")))
	theme.set_stylebox("focus", "Button", _style(Color(0,0,0,0), GOLD))
	theme.set_stylebox("disabled", "Button", _style(Color("202228"), Color("3e3c3d")))
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color("81858a"))
	var resource: Variant = _resolver.call("font_ui")
	if resource is Font:
		theme.default_font = resource as Font
	elif not _missing_assets.has("font_ui"):
		_missing_assets["font_ui"] = true
		push_warning("TnGameView: font_ui missing or wrong type; SystemFont fallback")
	var number_resource: Variant = _resolver.call("font_numbers")
	_number_font = number_resource as Font if number_resource is Font else null
	for labels: Dictionary in _hand_labels.values():
		if _number_font != null:
			(labels["value"] as Label).add_theme_font_override("font", _number_font)
	var heart_resource: Variant = _resolver.call("ui_icon_heart")
	for heart: TextureRect in _heart_icons:
		heart.texture = heart_resource as Texture2D if heart_resource is Texture2D else null
		heart.visible = heart.texture != null
	_roster_signature = ""
	_sync_roster()
	var background: Variant = _resolver.call("bg_rumia")
	_menu_art.texture = background as Texture2D if background is Texture2D else null
	if not _snapshot.is_empty():
		_refresh_lives()

func set_continue_available(available: bool) -> void:
	_continue_available = available
	if is_instance_valid(_continue_button):
		_continue_button.disabled = not available

func show_feedback(message: String) -> void:
	if _built:
		_event_text.text = message
		_hold_feedback(message,true)

func set_busy(busy: bool) -> void:
	if _built:
		if busy:
			if not _busy:
				_feedback_before_busy = _event_text.text
			_event_text.text = "数式正在变化……"
		elif _event_text.text == "数式正在变化……":
			_event_text.text = _feedback_before_busy
	_busy = busy

func clear_transient_presentation() -> void:
	# A route change must not revive a short-lived cut-in when battle returns.
	if not _built:
		return
	_memory_timer.stop()
	_memory_cutin.visible = false
	_memory_cutin.texture = null
	_memory_caption.visible = false
	_enemy_portraits.visible = true
	_clear_selection()

func show_memory_cutin(texture: Texture2D) -> void:
	# Presentation-only 0.8 second cut-in; this timer never advances battle time.
	if not _built or texture == null:
		return
	_fit_roster()
	_memory_cutin.texture = texture
	_memory_cutin.visible = true
	_memory_caption.visible = true
	_enemy_portraits.visible = false
	_memory_timer.start()

func _refresh_lives() -> void:
	var lives := maxi(0, int(_snapshot.get("run", {}).get("lives", 0)))
	var has_icons: bool = not _heart_icons.is_empty() and _heart_icons[0].texture != null
	_lives.text = "生命 ♥ × %d" % lives if lives>_heart_icons.size() else "生命" if has_icons else "生命 ♥ × %d" % lives
	for index: int in _heart_icons.size():
		_heart_icons[index].visible=has_icons and lives<=_heart_icons.size()
		_heart_icons[index].modulate = RED if index < lives else Color(0.45, 0.48, 0.54, 0.32)
		_heart_icons[index].tooltip_text = ""

func _sync_portraits() -> void:
	if not _built:
		return
	var signature := ""
	for unit: Dictionary in _snapshot.get("enemyUnits", []):
		signature += str(unit.get("character", unit.get("id", ""))) + ","
	if signature == _portrait_signature:
		return
	_portrait_signature = signature
	for row: Container in [_player_portraits, _enemy_portraits]:
		for child: Node in row.get_children():
			row.remove_child(child)
			child.queue_free()
	_make_portrait(_player_portraits, "reimu", "博丽灵梦", true)
	var seen: Dictionary = {}
	for unit: Dictionary in _snapshot.get("enemyUnits", []):
		var character_id := str(unit.get("character", unit.get("id", "")))
		if seen.has(character_id):
			continue
		seen[character_id] = true
		_make_portrait(_enemy_portraits, character_id, str(unit.get("name", character_id)), false)

func _make_portrait(parent: Container, character_id: String, display_name: String, player: bool) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	parent.add_child(column)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.custom_minimum_size.y = 180 if player else 245
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(space)
	var texture: Texture2D
	if _resolver.is_valid():
		var resource: Variant = _resolver.call("portrait_" + character_id + "_neutral")
		texture = resource as Texture2D if resource is Texture2D else null
	if texture != null:
		var portrait := TextureRect.new()
		portrait.name = "Portrait_" + character_id
		portrait.texture = texture
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_SCALE
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		space.add_child(portrait)
		# Source files remain native 1024x1536. All characters share bottom-center.
		var layout := func() -> void:
			var ratio := minf(space.size.x / texture.get_width(), space.size.y / texture.get_height())
			portrait.size = texture.get_size() * ratio
			portrait.position = Vector2((space.size.x - portrait.size.x) * 0.5, space.size.y - portrait.size.y)
		space.resized.connect(layout)
		layout.call_deferred()
	else:
		var fallback := _label("图像不可用", 19, MUTED)
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		space.add_child(fallback)
	var caption := _label(display_name, 21, GOLD if player else CYAN)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(caption)

func bind_preview(preview: Callable) -> void:
	_preview = preview
	if _built:
		_refresh_preview()

func show_snapshot(snapshot: Dictionary) -> void:
	if str(snapshot.get("schemaVersion", "")) != "tn-exe-port-1":
		push_warning("TnGameView refused unsupported public snapshot")
		return
	var old: Dictionary = _snapshot
	_capture_agent_origins(snapshot)
	if old.get("run", {}).get("phaseId") != snapshot.get("run", {}).get("phaseId") or old.get("timing", {}).get("phaseStartMs") != snapshot.get("timing", {}).get("phaseStartMs"):
		cancel_agent_arrival()
		_restore_dream_layout()
		_restore_p28_layout()
		_restore_volcano_layout()
		_volcano_suspended = false
		_clear_dream_return_actors()
		_dream_suspended = false
	var was_boundary := boundary_active()
	var was_nested := nested_boundary_active()
	_snapshot = snapshot.duplicate(true)
	var portal_changed := _portals.configure(_snapshot.get("spell", {}).get("portals", {}))
	if was_boundary != boundary_active() or was_nested != nested_boundary_active(): _boundary_reset()
	if not _built:
		return
	if not flandre_motion_active():_stop_flandre_motion()
	_sync_roster()
	_sync_flandre_motion()
	_sync_p28_layout.call_deferred()
	if _dream_active() and not _dream_suspended: _sync_dream_layout.call_deferred()
	if volcano_active() and not _volcano_suspended: _sync_volcano_layout.call_deferred()
	if portal_changed: _clear_selection()
	var run: Dictionary = _snapshot.get("run", {})
	if not old.is_empty() and (old.get("run", {}).get("stage") != run.get("stage") or old.get("run", {}).get("spellIndex") != run.get("spellIndex")):
		_cancel_changed_selection("phase_changed", "阶段已变化，上一段的拖动已取消。请重新选择。")
	if not _source.is_empty() and _selection_stamp(old, _source) != _selection_stamp(_snapshot, _source):
		_cancel_changed_selection("source_changed", "来源数字的状态已变化，拖动已取消。请重新选择。")
	if not _target.is_empty() and _selection_stamp(old, _target) != _selection_stamp(_snapshot, _target):
		_cancel_changed_selection("target_changed", "落点的状态或许可已变化，拖动已取消。" + _maze_destination_hint())
	_refresh_score()
	var spell: Dictionary = _snapshot.get("spell", {})
	if _op in spell.get("blockedOps", []):
		_clear_selection()
	_meta_base = "%s · 第%d关 · 阶段%d / %d · %s" % [("Extra试炼" if run.get("practice", false) else "Extra") if run.get("campaign", "main") == "extra" else ("试炼" if run.get("practice", false) else "正篇"), int(run.get("stage", 0)) + 1, int(run.get("spellIndex", 0)) + 1, int(spell.get("total", 1)), str(run.get("difficultyLabel", "EXTRA" if run.get("campaign", "main") == "extra" else run.get("difficulty", ""))).to_upper()]
	_heading.text = str(spell.get("name", ""))
	_heading.tooltip_text = ""
	var enemy_units: Array = _snapshot.get("enemyUnits", [])
	var flandre: bool = str(run.get("encounterId","")) == "flandre" or (not enemy_units.is_empty() and str(enemy_units[0].get("character", "")) == "flandre")
	_formation.text = ("芙兰附身 · 4 / 4" if str(run.get("phaseId","")) == "flandre-alone" else "本体 · 2手" if enemy_units.size() == 1 else "四重存在") if flandre else ""
	if enemy_units.any(func(u: Dictionary)->bool:return u.get("character","")=="mokou"):
		_formation.text = "芙兰 × 妹红 · 毁灭与再生" if enemy_units.size()>1 else "藤原妹红 · 双手归零"
	if fate_active():_formation.text = "钱币  ◉ %d" % int(spell.fateCoins.get("collected",0))
	var agents:bool = "agentTeam" in spell.get("mechanics",[])
	if str(run.get("campaign", "main")) == "extra" or agents:
		var team_sealed: int = 0
		var team_total: int = 0
		for unit: Dictionary in _snapshot.get("playerUnits", []):
			for hand: Dictionary in unit.get("hands", []):
				team_total += 1
				team_sealed += 1 if bool(hand.get("sealed", false)) else 0
		_formation.text = ("蓝 / 灵梦 / 橙" if agents else "魔理沙 / 荷取" if int(run.stage) == 0 else "魔理沙 / 荷取 / 真灵梦") + " · 全队封存 %d/%d" % [team_sealed, team_total]
	# Mechanism explanations live in dialogue / optional reference, not a battle banner.
	_notice.text=""
	_notice.modulate.a=0
	_refresh_lives()
	_bomb.text = "BOMB  %d / 3" % int(run.get("bombs", 0))
	_bomb.disabled = is_view_paused() or not bool(_snapshot.get("canBomb", false))
	_bomb.tooltip_text = ""
	# Portraits are part of each character operation group.
	_sync_sources()
	if _survival_locked():_bomb.tooltip_text = ""
	_update_controls()
	_update_timers()
	_update_queue_label()
	var lines: PackedStringArray = PackedStringArray(_snapshot.get("publicLog", []))
	var next_log := "\n\n".join(lines)
	if _log.text != next_log:
		_log.text = next_log
		_log.set_caret_line(maxi(0, _log.get_line_count() - 1), false)
		_log.set_v_scroll(_log.get_v_scroll_bar().max_value)
	_refresh_preview()
	_boundary_focus_policy()
	queue_redraw()

func _response_hint(spell: Dictionary, run: Dictionary) -> String:
	if portal_active(): return "同色门成对换位 · 点中一端，取用另一端的数字或算符 · 公共1不传送"
	if nested_boundary_active(): return "四重结界：减 / 乘在内框 · 两框之间反向180° · 内框和外框以外正常"
	if boundary_active(): return "中央境界不能穿越 · 将鼠标移到战场左 / 右边缘，从另一侧继续连线"
	var full := str(spell.get("notice", spell.get("description", "")))
	# Extra combines simultaneous rules; preserve every public condition and the
	# bound-formula block instead of replacing it with a main-stage one-line hint.
	if run.get("campaign", "main") == "extra": return full
	var mechanics: Array = spell.get("mechanics", [])
	if "phoenixBirds" in mechanics: return "火鸟锁定发射光标 · 避开火翼与粗火带；火带烧线，中弹归零并禁连3秒"
	if "honestLaser" in mechanics: return "迎着镂空金光穿过 · 白热实化后不可碰；中弹未封手归零并禁连3秒"
	if "fujiVolcano" in mechanics: return "四则绕山而行 · 来源到算符、算符到落点，两段线都须绕开山体"
	if "mokouAssist" in mechanics: return "芙兰在帮妹红归零 · 留意两人的配合，阻止妹红双手封存"
	if "fateCoins" in mechanics: return "BONUS · 收集钱币加分，到时结束 · BOMB只清危险弹"
	if str(spell.get("kind", "")) == "nonspell": return "双手凑成10并封存；坚持到时限也可通过"
	if _dream_active(): return "借周围梦中的数字凑十；它们也会主动改写你，算符围着灵梦转动"
	if "agentTeam" in mechanics: return "蓝在左、灵梦居中、橙在右：目标8 / 10 / 8；六手全封可提前击破；到时过段，无符卡奖励"
	if "lonelyBullets" in mechanics: return "借用或改写布娃娃的数字封双手；碰弹禁连1.5秒，90秒未完成扣1命并过段"
	if "mazeBullets" in mechanics: return "整条曲线先预警再实化 · 左右旋无间歇衔接；拖动时碰到实化弹带会断线"
	if flandre_motion_active():return "四个身体带着数珠飞行；追着数字取数，算符与自机位置固定"
	if "gentleEternity" in mechanics: return "划线撑过16秒；碰蓝色中玉禁切3秒，BOMB立即解除禁切，不封自机手"
	if "eternalPotions" in mechanics: return "只在开场展开十瓶药；避开它们，碰瓶仅未封存的自机数字变99"
	if "liveReactor" in mechanics: return "抓住飞冰，拖进空右手的火球；在她出手前灭火"
	if "lamp" in mechanics: return "从发光数字开始；双方各一个亮源，公共1常亮"
	if "fog" in mechanics: return "移动光团照亮数字，再开始连线；封存手不受黑雾影响"
	if "darkness" in mechanics:
		return "现在是暗面 · 完成一次运算后恢复可见" if spell.get("darkActive", false) else "现在是明面 · 看清数字；完成一次运算后转暗"
	if "randomFreeze" in mechanics:
		var signs: PackedStringArray = []
		for op: String in spell.get("blockedOps", []): signs.append(str(OPS.get(op, op)))
		return ("避开结冰的 " + "、".join(signs) + "；每次成功运算后重抽") if not signs.is_empty() else "本式已解除冻结 · 正常选择算符"
	if "sakuyaLive" in mechanics: return "咲夜时停会连续运算两次；注意她已经封存的手"
	if "medicinePoison" in mechanics: return "避开标药的来源；借它修改自机会归0，每次运算后换标"
	if "nuclearHeat" in mechanics:
		return " / ".join(spell.get("nuclear",{}).get("fireOps",[spell.get("nuclear",{}).get("fireOp","")]).map(func(op:Variant)->String:return str(OPS.get(str(op),op))))+" 着火 ＋1 · 每次运算后换火门"
	if "maze" in mechanics: return _maze_destination_hint().strip_edges()
	return full

func _update_queue_label() -> void:
	var run: Dictionary = _snapshot.get("run", {})
	var spell: Dictionary = _snapshot.get("spell", {})
	var queued: Variant = _snapshot.get("queuedOperation")
	if _survival_locked():
		_queue.text = ""
		_cancel_queue.disabled = true
		return
	_cancel_queue.disabled = queued == null
	if queued is Dictionary:
		_queue.text = "暂存 1 / 1 · " + ("？" if spell.get("takeoverPending", false) else str(queued.get("formula", "")))
		if _fog_enabled():
			_queue.text = "暂存 1 / 1 · ？"
		if str(queued.get("action", {}).get("source", "")) == "one" and _public_one_remaining() > 0:
			_queue.text += "  ·  1  %.2fs" % (_public_one_remaining() * 9.0 / 50000.0)
	else:
		_queue.text = "暂存 0 / 1"

func _selection_stamp(snapshot: Dictionary, id: String) -> String:
	for owner: String in ["playerUnits", "enemyUnits"]:
		for unit: Dictionary in snapshot.get(owner, []):
			for hand: Dictionary in unit.get("hands", []):
				if str(hand.get("id")) == id:
					# Darkness visibility alone does not prove a changed operand. Root/core revalidates.
					return str([hand.get("value") if not hand.get("hidden", false) else "hidden", hand.get("sealed"), unit.get("resetAtRound"), id in snapshot.get("spell", {}).get("blockedSources", []), id in snapshot.get("spell", {}).get("blockedTargets", [])])
	for source: Dictionary in snapshot.get("sources", []):
		if str(source.get("id")) == id:
			return str(source)
	return ""

func _sync_roster() -> void:
	var signature := ""
	var enemies: Array = _display_units("enemyUnits")
	for owner: String in ["enemyUnits", "playerUnits"]:
		for unit: Dictionary in _display_units(owner):
			signature += str(unit.get("id")) + ":" + str(unit.get("character"))
			for hand: Dictionary in unit.get("hands", []):
				signature += str(hand.get("id")) + ","
	if signature == _roster_signature:
		return
	cancel_agent_arrival()
	_roster_signature = signature
	_hand_buttons.clear()
	_hand_labels.clear()
	_unit_views.clear()
	_timers.clear()
	for row: HBoxContainer in [_enemy_row, _player_row]:
		for child: Node in row.get_children():
			row.remove_child(child)
			child.queue_free()
	for owner: String in ["enemyUnits", "playerUnits"]:
		for unit: Dictionary in _display_units(owner):
			var player: bool = owner == "playerUnits"
			var player_count: int = _snapshot.get("playerUnits", []).size()
			var width: float = (610 if player_count == 1 else 480 if player_count == 2 else 400) if player else (510 if enemies.size() <= 2 else 350)
			var group = CHARACTER_NUMBERS.new()
			group.configure(unit, player, width, (player_count >= 3 if player else enemies.size() >= 4), _resolver, _number_font)
			group.show_portrait(PORTRAIT_STATES.asset_id(_snapshot,unit,player))
			var row: HBoxContainer = _player_row if player else _enemy_row
			row.add_child(group)
			_unit_views[str(unit.id)] = group
			_timers[str(unit.id)] = {"bar": group.clock_bar, "label": group.clock_label}
			for id: String in group.beads:
				var button: Button = group.beads[id]
				button.pressed.connect(_hand_clicked.bind(id))
				button.gui_input.connect(_hand_input.bind(id))
				button.mouse_entered.connect(_hover_hand.bind(id))
				button.focus_entered.connect(_hover_hand.bind(id))
				button.mouse_exited.connect(func() -> void:
					if _drag.is_empty():
						_target = ""
						_refresh_preview())
				_hand_buttons[id] = button
				_hand_labels[id] = {"title": button.title_label, "value": button.value_label, "target": button.target_label, "marks": button.status_label}

	_fit_roster.call_deferred()

func _sync_sources() -> void:
	var external: Array[Dictionary] = []
	var signature := ""
	for source: Dictionary in _snapshot.get("sources", []):
		if str(source.get("owner", "")) not in ["enemy", "player"]:
			external.append(source)
			signature += str(source.get("id")) + ","
	if signature != _source_signature:
		_source_signature = signature
		_source_buttons.clear()
		for child: Node in _sources_row.get_children():
			_sources_row.remove_child(child)
			child.queue_free()
		for source: Dictionary in external:
			var id := str(source.get("id"))
			var button = HAND_ORB.new()
			button.configure(108.0, _number_font, CYAN)
			button.pressed.connect(_select_source.bind(id))
			button.gui_input.connect(_hand_input.bind(id))
			button.name = "Source_" + id
			_sources_row.add_child(button)
			_source_buttons[id] = button
	for source: Dictionary in external:
		var button: Button = _source_buttons[str(source.get("id"))]
		var display_source := source.duplicate(true)
		if str(source.get("id")) == "one":
			display_source.merge(_snapshot.get("timing", {}).get("publicOne", {}), true)
		button.call("show_source", display_source, str(source.get("id")) == _source)
		button.tooltip_text = ""
		if str(source.get("id")) == "one":
			button.tooltip_text = ""
		button.disabled = is_view_paused() or _spell_input_locked() or (str(source.get("id")) == "one" and _snapshot.get("spell", {}).has("lamp") and not _snapshot.spell.lamp.get("publicOneAllowed",false))
		if _survival_locked():
			button.target_label.text = "停用"
			button.status_label.text = "耐久符"
		button.modulate = GOLD if str(source.get("id")) == _source else INK
	_layout_sources.call_deferred()

func _layout_sources() -> void:
	if coop_side_active() and not _p28_saved.is_empty():return
	if not _built or _hand_buttons.is_empty() or not is_inside_tree():
		return
	if volcano_active() and not _volcano_suspended and not _volcano_saved.is_empty():
		_layout_volcano_hands(true)
		return
	if flandre_motion_active():
		_sources_row.position=Vector2(8,0);_sources_row.size=Vector2(116,306);return
	# Borrowing beads sit directly beside the occupied enemy formation, rather
	# than in a remote screen-edge sidebar. The symmetric enemy axis is retained.
	var left := INF
	for id: String in _hand_buttons:
		if id.begins_with("e-"):
			left = minf(left, _hand_buttons[id].global_position.x)
	if is_finite(left):
		_sources_row.position.x = maxf(4.0, left - _sources_row.get_parent().global_position.x - 130.0)
	elif _snapshot.get("enemyUnits",[]).is_empty():
		# Flandre has truly left the field. Keep public1 on the enemy -> gate ->
		# player axis instead of inheriting the previous roster's leftmost offset.
		_sources_row.position.x = maxf(4.0,(_sources_row.get_parent().size.x-_sources_row.size.x)*.5)

func _update_controls() -> void:
	ui_metrics.fullControlRefreshes += 1
	var spell: Dictionary = _snapshot.get("spell", {})
	for owner: String in ["enemyUnits", "playerUnits"]:
		for unit: Dictionary in _snapshot.get(owner, []):
			if _unit_views.has(str(unit.id)):
				_unit_views[str(unit.id)].show_unit(unit)
				_unit_views[str(unit.id)].show_portrait(PORTRAIT_STATES.asset_id(_snapshot,unit,owner == "playerUnits"))
				if _survival_locked() and owner == "playerUnits":
					_unit_views[str(unit.id)].caption.text = str(unit.get("name", "")) + " · 耐久"
					_unit_views[str(unit.id)].caption.tooltip_text = ""
			for hand: Dictionary in unit.get("hands", []):
				_update_hand_control(hand, unit, spell)
	for op: String in _op_buttons:
		var button: Button = _op_buttons[op]
		button.disabled = is_view_paused() or _spell_input_locked() or op in spell.get("blockedOps", [])
		button.text = str(OPS[op])
		button.modulate = GOLD if op == _op else INK
	if portal_active(): _portal_sync_controls()

func _update_hand_control(hand: Dictionary, unit: Dictionary, spell: Dictionary) -> void:
	var id := str(hand.get("id"))
	var button: Button = _hand_buttons[id]
	_fog_reveal_cache[id] = _fog_reveals(id)
	var marks: PackedStringArray = []
	var tips: PackedStringArray = []
	for mark: Dictionary in spell.get("mechanicMarks", []):
		if str(mark.get("handId")) == id:
			marks.append(str(mark.get("label", "")))
			tips.append(str(mark.get("description", mark.get("label", ""))))
	var sealed: bool = bool(hand.get("sealed", false))
	var hand_title := str(hand.get("label", ""))
	if str(unit.get("character", "")) == "utsuho" and id.ends_with("-r"):
		hand_title = "右手 · 炮"
	var display_hand: Dictionary = hand.duplicate(true)
	var fog_masked: bool = not sealed and _fog_enabled() and not _fog_reveals(id) and not hand.get("hidden",false)
	if fog_masked:
		display_hand.hidden = true
		display_hand.value = null
		display_hand.fogConcealed = true
	button.call("show_hand", display_hand, id == _source, " · ".join(marks), hand_title)
	var designated: bool = false
	for mark: Dictionary in spell.get("mechanicMarks", []):
		if str(mark.get("handId", "")) == id and str(mark.get("kind", "")) == "maze":
			designated = true
	button.call("show_availability", id in spell.get("blockedSources", []), id in spell.get("blockedTargets", []), designated)
	if fog_masked:
		button.status_label.text = ""
		button.set_meta("accessible_text",hand_title+" · 迷雾遮挡，移近照亮")
	button.disabled = is_view_paused() or _spell_input_locked() or sealed or not hand.get("interactionAllowed",true) or str(_snapshot.get("run", {}).get("phase", "")) != "battle"
	button.tooltip_text = ""
	if id in spell.get("blockedSources", []):
		button.tooltip_text = ""
	if id in spell.get("blockedTargets", []):
		button.tooltip_text = ""
	if _fog_enabled(): button.tooltip_text = ""
	if _survival_locked() and id.begins_with("p-"):
		button.target_label.text = "耐久"
		button.status_label.text = ""
		button.tooltip_text = ""
		button.set_meta("accessible_text", hand_title + (" · 已封存" if sealed else " · 冻结99") + " · 耐久16秒")
	button.modulate = Color.WHITE

func _refresh_fog_visibility() -> void:
	if not _built or not _fog_enabled() or _route != "battle": return
	var changed := false
	var spell: Dictionary = _snapshot.get("spell", {})
	for owner: String in ["enemyUnits", "playerUnits"]:
		for unit: Dictionary in _snapshot.get(owner, []):
			for hand: Dictionary in unit.get("hands", []):
				var id := str(hand.id)
				if bool(hand.get("sealed", false)) or not _hand_buttons.has(id): continue
				var revealed := _fog_reveals(id)
				if _fog_reveal_cache.get(id) != revealed:
					_update_hand_control(hand, unit, spell)
					ui_metrics.fogHandRefreshes += 1
					changed = true
	if changed: _refresh_preview()

func show_countdown(timing: Dictionary, score: Dictionary) -> void:
	# Pure timer changes must not rebuild portraits, labels, styles or preview tables.
	if not _built or _snapshot.is_empty(): return
	ui_metrics.countdownRefreshes += 1
	var was_locked := _spell_input_locked()
	var was_ready: bool = bool(_snapshot.get("timing", {}).get("player", {}).get("ready", false))
	_snapshot.timing = timing.duplicate(true)
	_snapshot.timing.player.ready = int(timing.player.get("remainingMs", 0)) == 0
	_snapshot.score = score.duplicate(true)
	_update_timers()
	_refresh_score()
	_update_queue_label()
	if _survival_locked(): _refresh_eternity_status()
	if _source_buttons.has("one"):
		for source: Dictionary in _snapshot.get("sources", []):
			if str(source.get("id", "")) == "one":
				var display := source.duplicate(true)
				display.merge(timing.get("publicOne", {}), true)
				_source_buttons.one.show_source(display, _source == "one")
				if _survival_locked():
					_source_buttons.one.target_label.text = "停用"
					_source_buttons.one.status_label.text = "耐久符"
	if was_locked != _spell_input_locked():
		_update_controls()
		_sync_sources()
	if was_locked or _spell_input_locked(): _refresh_preview()
	if was_ready != bool(_snapshot.timing.player.ready): _refresh_preview()

func _update_timers() -> void:
	var timing: Dictionary = _snapshot.get("timing", {})
	var timers: Array = timing.get("enemies", []).duplicate()
	var takeover:Dictionary=_snapshot.get("spell",{}).get("unconsciousTimer",{})
	if takeover.get("presentationOnly",false):
		timers.append({"unitId":"koishi","readyAtMs":takeover.get("nextAtMs",0),"periodMs":takeover.get("periodMs",1),"takeover":true})
	var player_ids: Array = []
	for unit: Dictionary in _snapshot.get("playerUnits", []):
		player_ids.append(str(unit.id))
		var shared_timer: Dictionary = timing.get("player", {}).duplicate(true)
		shared_timer.unitId = str(unit.id)
		timers.append(shared_timer)
	for timer: Dictionary in timers:
		var id := str(timer.get("unitId", ""))
		if not _timers.has(id):
			continue
		var nodes: Dictionary = _timers[id]
		var bar: ProgressBar = nodes["bar"]
		var label: Label = nodes["label"]
		var freeze_until: int = int(timing.get("freezeUntilMs", 0))
		var display_now: int = maxi(int(timing.get("nowMs", 0)), freeze_until)
		var remaining: float = float(maxi(0, int(timer.get("readyAtMs", display_now)) - display_now))
		var period: float = maxf(1.0, float(timer.get("periodMs", 1)))
		bar.value = clampf(100.0 * (1.0 - remaining / period), 0, 100)
		label.text = ("复位 " if timer.get("resetting", false) else "冷却 ") + "%.2fs" % (remaining * 9.0 / 50000.0) if remaining > 0 else "可操作" if id in player_ids else "即将行动"
		if volcano_active():label.text=("灵梦 · " if id in player_ids else "妹红 · ")+label.text
		if timer.get("takeover",false):label.text="无意识蓄力 · %.1fs" % (remaining*.00018)
		if freeze_until > int(timing.get("nowMs", 0)):
			label.text = "时停 · %.2fs" % ((freeze_until - int(timing.get("nowMs", 0))) * .00018)
		if id in player_ids and player_ids.size() > 1:
			label.text = "共享 · " + label.text
		if _survival_locked() and id in player_ids:
			label.text = ""
			bar.value = 100
	_meta.text = _meta_base
	var remaining_seconds := float(timing.get("remainingMs", 0)) * .00018
	_phase_clock.text = ("耐久 " if _survival_locked() else "剩余 ") + "%.1f 秒" % remaining_seconds
	_phase_clock.add_theme_color_override("font_color", RED if remaining_seconds <= 10.0 else INK)
	var phase_span := maxi(1, int(timing.get("phaseLimitMs", 1)))
	_phase_time.value = clampf(100.0 * float(timing.get("remainingMs", 0)) / float(phase_span), 0.0, 100.0)

func set_paused(paused: bool, reason: String) -> void:
	_boundary_reset()
	if paused:
		_pause_reasons[reason] = true
	else:
		_pause_reasons.erase(reason)
	_clear_selection()
	if _built:
		_pause_label.visible = false # Dedicated PausePanel owns menu/focus presentation.
		_pause_label.text = "已暂停 · 点击“暂停 / 继续”恢复"
		if not _snapshot.is_empty():
			show_snapshot(_snapshot)

func is_view_paused() -> bool:
	return not _pause_reasons.is_empty()

func _spell_input_locked() -> bool:
	return int(_snapshot.get("spell", {}).get("cursorBullets", {}).get("blockedUntilMs", 0)) > int(_snapshot.get("timing", {}).get("nowMs", 0)) or _survival_locked() or int(_snapshot.get("spell", {}).get("potions", {}).get("frozenUntilMs", 0)) > int(_snapshot.get("timing", {}).get("nowMs", 0))

func _survival_locked() -> bool:
	return bool(_snapshot.get("spell", {}).get("eternity", {}).get("active", false))

func _can_interact() -> bool:
	return not _arrival_pending and not (is_instance_valid(_arrival_layer) and bool(_arrival_layer.state().active)) and not _spell_input_locked() and _route == "battle" and not is_view_paused() and str(_snapshot.get("run", {}).get("phase", "")) == "battle"

func _hand_clicked(id: String) -> void:
	if portal_active(): return
	var control: Button = _hand_buttons.get(id)
	if control == null or control.disabled or not _boundary_control_allowed(control): return
	if not _can_interact() or Time.get_ticks_msec() < _suppress_click_until:
		return
	if not _source.is_empty() and not _op.is_empty() and id != _source:
		_target = id
		_submit_selection()
	else:
		_select_source(id)

func _select_source(id: String) -> void:
	if portal_active(): return
	var control: Button = _hand_buttons.get(id, _source_buttons.get(id))
	if control == null or control.disabled or not _boundary_control_allowed(control): return
	if not _can_interact() or Time.get_ticks_msec() < _suppress_click_until:
		return
	_source = id
	_target = ""
	_feedback_until = 0
	_update_controls()
	_sync_sources()
	_refresh_preview()

func _choose_op(op: String) -> void:
	if portal_active(): return
	if not _op_buttons.has(op) or not _boundary_control_allowed(_op_buttons[op]): return
	if not _can_interact():
		return
	_op = op
	_feedback_until = 0
	_update_controls()
	_refresh_preview()

func _hover_hand(id: String) -> void:
	if portal_active(): return
	if _hand_buttons.has(id) and not _boundary_control_allowed(_hand_buttons[id]): return
	if not _can_interact():
		return
	_target = id
	_refresh_preview()

func _refresh_eternity_status() -> void:
	_status.text="" # Cursor seal and remaining ring carry this state.

func _refresh_preview() -> void:
	ui_metrics.previewRefreshes += 1
	if not _built:return
	_status.text=""
	_status.add_theme_color_override("font_color",INK)
	if _feedback_is_error and Time.get_ticks_msec()<_feedback_until:
		_status.text=_feedback_message
		_status.add_theme_color_override("font_color",RED)
		return
	if is_view_paused() or _spell_input_locked():return
	if _source.is_empty() or _op.is_empty() or _target.is_empty() or _source==_target or not _preview.is_valid():return
	ui_metrics.previewCalls+=1
	var result:Dictionary=_preview.call(_selected_action())
	if result.get("legal",false):
		if result.get("takeoverPending",false) or (_fog_enabled() and (not _fog_reveals(_source) or not _fog_reveals(_target))):
			_status.text="？ " + str(OPS.get(_op,"")) + " ？"
		else:
			_status.text=str(result.get("formula",""))+("  ✓" if result.get("sealed",false) else "")
	else:
		_status.text="无法执行 · "+str(result.get("reason","组合不可执行"))
		_status.add_theme_color_override("font_color",RED)

func _public_one_remaining() -> float:
	return float(_snapshot.get("timing", {}).get("publicOne", {}).get("remainingMs", 0))

func _source_label(id: String) -> String:
	for source: Dictionary in _snapshot.get("sources", []):
		if str(source.get("id")) == id:
			return str(source.get("label", id)) + " " + ("？" if source.get("hidden", false) or source.get("value") == null or (_fog_enabled() and not _fog_reveals(id)) else str(source.get("value")))
	return id

func _selected_action() -> Dictionary:
	return {"type": "operate", "source": _source, "target": _target, "op": _op}

func _submit_selection() -> void:
	var action := _selected_action()
	if not _can_interact():
		_report_input_rejected(action, "view_paused", "当前处于暂停或符卡结算中，尚未提交这式。")
		return
	if _source.is_empty() or _op.is_empty() or _target.is_empty():
		_report_input_rejected(action, "missing_operator" if _op.is_empty() else "missing_target", "拖动须经过一个算符，再松手到对侧的数珠上。" + _maze_destination_hint())
		return
	if not _preview.is_valid():
		_report_input_rejected(action, "preview_unavailable", "数式尚未准备好，请稍后重试。")
		return
	var result: Dictionary = _preview.call(action)
	if not result.get("legal", false):
		_report_input_rejected(action, str(result.get("code", "illegal")), str(result.get("reason", "组合不可执行")) + _maze_destination_hint())
		return
	if boundary_active() and (_target.is_empty() or not _boundary_control_allowed(_hand_buttons.get(_target))):
		_report_input_rejected(action, "boundary_blocked", "请从战场外缘绕过境界，再到达落点。")
		return
	if _operation_guard.is_valid() and not _operation_guard.call(): return
	_clear_selection()
	command_requested.emit({"kind": "submit_operation", "action": action})

func _maze_destination_hint() -> String:
	for mark: Dictionary in _snapshot.get("spell", {}).get("mechanicMarks", []):
		if str(mark.get("kind", "")) != "maze":
			continue
		var id := str(mark.get("handId", ""))
		var bead: Control = _hand_buttons.get(id)
		if str(_snapshot.get("run", {}).get("campaign", "main")) == "extra":
			for unit: Dictionary in _snapshot.get("playerUnits", []):
				for hand: Dictionary in unit.get("hands", []):
					if str(hand.id) == id:
						return "\n本式落点：%s · %s（青色双环）；其余未封存手仍可借数修改敌方。" % [unit.name, hand.label]
		if bead != null:
			var side := "右" if bead.get_global_rect().get_center().x > _player_row.get_global_rect().get_center().x else "左"
			var hand_name := "左手" if id.ends_with("-l") else "右手"
			return "\n本式落点是%s（画面%s侧的青色双环）；另一手仅可借数修改敌方。" % [hand_name, side]
	return ""

func _report_input_rejected(action: Dictionary, code: String, reason: String) -> void:
	var run: Dictionary = _snapshot.get("run", {})
	var elapsed := float(_snapshot.get("timing", {}).get("elapsedMs", 0)) * 9.0 / 50000.0
	var line := "[第%d关 · 阶段%d · %.2fs] %s" % [int(run.get("stage", 0)) + 1, int(run.get("spellIndex", 0)) + 1, elapsed, reason]
	_input_feedback.append(line)
	while _input_feedback.size() > 20:
		_input_feedback.remove_at(0)
	_hold_feedback("无法执行 · " + reason, true)
	_event_text.text = reason
	_event_text.tooltip_text = ""
	input_rejected.emit(action.duplicate(true), code, reason)

func _cancel_changed_selection(code: String, reason: String) -> void:
	var active := not _source.is_empty() or not _drag.is_empty()
	var action := _selected_action()
	if str(action.source).is_empty() and _drag.has("source"):
		action.source = _drag.source
	_clear_selection()
	if active:
		_report_input_rejected(action, code, reason)

func _clear_selection() -> void:
	_portal_press = ""
	_source = ""
	_op = ""
	_target = ""
	_drag.clear()
	drag_cleared.emit()
	if _built:
		_update_controls()
		_sync_sources()
		_refresh_preview()
		queue_redraw()

func _hand_input(event: InputEvent, id: String) -> void:
	if portal_active(): return
	var control: Button = _hand_buttons.get(id, _source_buttons.get(id))
	if control == null or control.disabled or not _boundary_control_allowed(control): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _can_interact():
		var button: Control = _hand_buttons.get(id, _source_buttons.get(id))
		var point: Vector2 = button.get_global_transform() * event.position
		_drag = {"source": id, "start": point, "last": point, "active": false}
		if id == "one": public_source_metrics.dragStarts += 1

func _public_source_press_feedback(event: InputEvent, original: Vector2) -> bool:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT or not _source_buttons.has("one"): return false
	var bead: Control = _source_buttons.one
	if not bead.is_visible_in_tree() or not bead.call("_has_point",bead.get_global_transform().affine_inverse()*original): return false
	public_source_metrics.presses += 1
	var code := ""
	var reason := ""
	var adjusted: Vector2 = get_canvas_transform().affine_inverse()*event.position
	if is_view_paused():
		code="input_suspended"
		reason="对局已暂停，请先点击‘暂停 / 继续’恢复；公共1冷却中也能拖动暂存。" if _pause_reasons.has("menu") or _pause_reasons.has("focus") else "当前正在播放对白或结算演出，请稍候再借公共1。"
	elif str(_snapshot.get("run",{}).get("phase","")) != "battle":
		code="not_battle";reason="本阶段已经结束，暂时不能借公共1。"
	elif _spell_input_locked():
		code="input_locked"
		reason="耐久符停用普通运算与公共1；移动鼠标切线，坚持16秒。" if _survival_locked() else "时停期间不能起手，等时停解除后再借公共1。"
	elif boundary_active() and (not _boundary_control_allowed(bead) or not bead.call("_has_point",bead.get_global_transform().affine_inverse()*adjusted)):
		code="boundary_blocked";reason="中央境界挡住了公共1。请从战场左右外缘绕回这一侧；公共1冷却中也能拖动暂存。"
	elif bead.disabled:
		code="source_blocked";reason="当前符卡暂不允许借公共1，请先查看本卡来源限制。"
	if code.is_empty():
		public_source_metrics.eligiblePresses += 1
		return false
	public_source_metrics.rejections += 1
	public_source_metrics.lastRejection={"code":code,"original":str(original),"adjusted":str(adjusted),"boundarySide":_boundary_side,"remainingMs":_public_one_remaining(),"paused":_pause_reasons.keys()}
	_clear_selection()
	_report_input_rejected({"type":"operate","source":"one","target":"","op":""},code,reason)
	return true

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _route != "battle":
		_menu_key(event)
		return
	if _portal_input(event):
		get_viewport().set_input_as_handled()
		return
	if _nested_filter_event(event):
		get_viewport().set_input_as_handled()
		return
	var original_press: Vector2 = get_canvas_transform().affine_inverse()*event.position if event is InputEventMouseButton else Vector2(INF,INF)
	_boundary_filter_event(event)
	if _public_source_press_feedback(event,original_press):
		get_viewport().set_input_as_handled()
		return
	# Main must sample the release position while the live drag still exists,
	# before submitting its formula. Portal/nested remapping retains priority.
	if _battle_input.is_valid() and _battle_input.call(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not _drag.is_empty():
		if _release_pointer_drag(event):
			get_viewport().set_input_as_handled()
			return
	if _pause_reasons.has("dialogue"):
		return
	if event is InputEventMouseMotion:
		_keyboard_reveal = false
		_pointer_world = get_canvas_transform().affine_inverse() * event.position
	if event is InputEventKey and event.pressed and _fog_enabled():
		_keyboard_reveal = true
		_fog_refresh_pending = true
	if event is InputEventMouseMotion and _fog_enabled():
		_fog_refresh_pending = true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pressed_at: Vector2 = get_canvas_transform().affine_inverse() * event.position
		for id: String in _hand_buttons:
			if not id.begins_with("p-"):
				continue
			var bead: Control = _hand_buttons[id]
			if (not _can_interact() or bead.disabled) and bead.call("_has_point", bead.get_global_transform().affine_inverse() * pressed_at):
				var reason := "耐久不能普通运算；切断压力线，坚持16秒。碰弹后3秒禁切，BOMB仍可用。" if _survival_locked() else "这只手已封存，请继续操作另一只未完成的手。"
				if _pause_reasons.has("menu") or _pause_reasons.has("focus"):
					reason = "对局已暂停，请先点击“暂停 / 继续”。"
				elif not _pause_reasons.is_empty():
					reason = "符卡或动作正在结算，请等待演出结束后操作。"
				elif int(_snapshot.get("spell",{}).get("cursorBullets",{}).get("blockedUntilMs",0)) > int(_snapshot.get("timing",{}).get("nowMs",0)):
					_refresh_preview()
					get_viewport().set_input_as_handled()
					return # The fixed countdown already explains the hit; never mislabel this hand as sealed.
				elif str(_snapshot.get("run", {}).get("phase", "")) != "battle":
					reason = "本场对局已结束，当前不能修改数字。"
				_report_input_rejected({"type":"operate", "source":"", "target":id, "op":""}, "input_locked", reason)
				break
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if not _source.is_empty() or not _drag.is_empty():
			_clear_selection()
		else:
			_nav("battle", {"intent": "resume" if _pause_reasons.has("menu") else "pause", "reason": "menu"})
		get_viewport().set_input_as_handled()
		return
	if _drag.is_empty():
		return
	if not _can_interact():
		_cancel_changed_selection("input_suspended", "对局暂时进入暂停或结算，拖动已取消。")
		return
	if event is InputEventMouseMotion:
		var selection_before := [_source, _op, _target]
		var point: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if not _drag["active"] and point.distance_to(_drag["start"]) >= 8:
			_drag["active"] = true
			_source = str(_drag["source"])
			_feedback_until = 0
			_op = ""
		if _drag["active"]:
			var latest_crossing := -1.0
			for op: String in _op_buttons:
				var gate: Button = _op_buttons[op]
				var crossing := _crossing_fraction(gate.get_global_rect(), _drag["last"], point)
				if boundary_active() and BOUNDARY.side_of(_drag["last"], _boundary_world_rect()) != BOUNDARY.side_of(point, _boundary_world_rect()): crossing = -1.0
				if not gate.disabled and crossing >= 0.0 and crossing >= latest_crossing:
					_op = op
					latest_crossing = crossing
			_target = _hand_at(point)
			drag_feedback.emit(_source, get_global_transform().affine_inverse() * point, _target)
			if selection_before != [_source, _op, _target]:
				_update_controls()
				_refresh_preview()
			queue_redraw()
		_drag["last"] = point

func _hand_at(point: Vector2) -> String:
	if boundary_active() and _boundary_side != 0 and BOUNDARY.side_of(point, _boundary_world_rect()) != _boundary_side: return ""
	for id: String in _hand_buttons:
		var button: Button = _hand_buttons[id]
		if button.is_visible_in_tree() and not button.disabled and button.call("_has_point", button.get_global_transform().affine_inverse() * point):
			return id
	return ""

func _crosses(rect: Rect2, start: Vector2, end: Vector2) -> bool:
	return _crossing_fraction(rect, start, end) >= 0.0

func _crossing_fraction(rect: Rect2, start: Vector2, end: Vector2) -> float:
	# One mouse-motion packet can cross several gates. Select the last gate
	# along the actual path, independent of add/sub/mul/div dictionary order.
	var low := 0.0
	var high := 1.0
	var delta := end - start
	for axis: int in 2:
		if is_zero_approx(delta[axis]):
			if start[axis] < rect.position[axis] or start[axis] > rect.end[axis]:
				return -1.0
		else:
			var a: float = (rect.position[axis] - start[axis]) / delta[axis]
			var b: float = (rect.end[axis] - start[axis]) / delta[axis]
			low = maxf(low, minf(a, b))
			high = minf(high, maxf(a, b))
			if low > high:
				return -1.0
	return low

# Root FX owns active beams and public mechanic link arcs.
func get_hand_rects(fx_canvas: CanvasItem) -> Dictionary:
	if fate_active():return {}
	var controls := _hand_buttons.duplicate()
	controls.merge(_source_buttons)
	return _control_rects(controls, fx_canvas)

func get_operator_rects(fx_canvas: CanvasItem) -> Dictionary:
	if fate_active():return {}
	return _control_rects(_op_buttons, fx_canvas)

func _control_rects(controls: Dictionary, fx_canvas: CanvasItem) -> Dictionary:
	var result: Dictionary = {}
	if not _built or not is_inside_tree() or not is_instance_valid(fx_canvas) or not _battle.is_visible_in_tree():
		return result
	var inverse := fx_canvas.get_global_transform_with_canvas().affine_inverse()
	for id: String in controls:
		var button: Button = controls[id]
		if not is_instance_valid(button) or not button.is_visible_in_tree() or button.size.x <= 0 or button.size.y <= 0:
			continue
		var transform := inverse * button.get_global_transform_with_canvas()
		var corners: Array[Vector2] = [Vector2.ZERO, Vector2(button.size.x, 0), button.size, Vector2(0, button.size.y)]
		var rect := Rect2(transform * corners[0], Vector2.ZERO)
		for corner: Vector2 in corners:
			rect = rect.expand(transform * corner)
		result[id] = rect
	return result

func play_events(events: Array) -> void:
	# Root paces events. This method only changes text/control feedback; no FX/audio/core calls.
	for event: Dictionary in events:
		var id := str(event.get("id", ""))
		if not id.is_empty() and _seen_events.has(id):
			continue
		if not id.is_empty():
			_seen_events[id] = true
		var snapshot: Variant = event.get("snapshot")
		if snapshot is Dictionary:
			show_snapshot(snapshot)
		# Public history remains in the log; normal event labels are not HUD toasts.
	# No synthetic cinematic signals: no view-owned cinematic is running in P0.

func copy_battle_log() -> void:
	DisplayServer.clipboard_set(battle_log_text())
	if _built:
		_event_text.text = "公开战斗记录已复制"

func battle_log_text() -> String:
	var text := "\n".join(PackedStringArray(_snapshot.get("publicLog", [])))
	if not _input_feedback.is_empty():
		text += "\n\n—— 输入反馈（最近20条） ——\n" + "\n".join(_input_feedback)
	return text

func _fog_enabled() -> bool:
	return bool(_snapshot.get("spell", {}).get("fog", {}).get("enabled",false))

func _fog_reveals(id: String) -> bool:
	if not _fog_enabled() or not _hand_buttons.has(id): return true
	var control: Control = _hand_buttons[id]
	if _keyboard_reveal: return control.has_focus()
	var radius: float = float(_snapshot.spell.fog.get("radiusPx",100))
	return control.get_global_rect().get_center().distance_to(_pointer_world) <= radius

func get_actor_visuals(target_canvas: CanvasItem) -> Dictionary:
	var output: Dictionary = {}
	if not is_instance_valid(target_canvas) or not _battle.is_visible_in_tree(): return output
	var inverse := target_canvas.get_global_transform_with_canvas().affine_inverse()
	for id: String in _unit_views:
		var portrait: TextureRect = _unit_views[id].portrait
		if portrait == null or portrait.texture == null: continue
		var transform := inverse * portrait.get_global_transform_with_canvas()
		var rect := Rect2(transform * Vector2.ZERO,Vector2.ZERO)
		for corner: Vector2 in [Vector2.ZERO,Vector2(portrait.size.x,0),portrait.size,Vector2(0,portrait.size.y)]: rect = rect.expand(transform * corner)
		output[id] = {"rect":rect,"texture":portrait.texture}
	return output


func bind_battle_input(handler: Callable, operation_guard: Callable) -> void:
	_battle_input = handler
	_operation_guard = operation_guard

func pending_operation_path(canvas: CanvasItem) -> PackedVector2Array:
	# Only an unsubmitted pointer/click selection. Core's queued formula is separate.
	var points := PackedVector2Array()
	if portal_active(): return points # portal_live_route supplies disconnected legs.
	if _source.is_empty() or not _can_interact(): return points
	var hands := get_hand_rects(canvas)
	if not hands.has(_source): return points
	points.append(hands[_source].get_center())
	var gates := get_operator_rects(canvas)
	if not _op.is_empty() and gates.has(_op): points.append(gates[_op].get_center())
	var pointer: Vector2 = canvas.get_global_transform_with_canvas().affine_inverse() * get_canvas_transform() * _pointer_world
	if not _target.is_empty() and hands.has(_target): pointer = hands[_target].get_center()
	if points[-1].distance_to(pointer) > 5: points.append(pointer)
	return points if points.size() >= 2 else PackedVector2Array()

func interrupt_operation_line() -> void:
	if _source.is_empty() and _drag.is_empty(): return
	_suppress_click_until = Time.get_ticks_msec() + 250
	_clear_selection() # Collision animation owns the interruption, no duplicate error text.

func interrupt_cursor_drag() -> bool:
	# Root validates the authoritative dragToken before calling this method.
	# Neither click selections nor the core's queued operation are a held drag.
	if not bool(_drag.get("active",false)):return false
	_suppress_click_until = Time.get_ticks_msec() + 250
	_cancel_changed_selection("cursor_bullet", "鼠标撞到弹珠，连线被撞断了。重新起手！")
	return true

func pointer_for(canvas: CanvasItem) -> Vector2:
	return canvas.get_global_transform_with_canvas().affine_inverse() * get_canvas_transform() * _pointer_world

func focused_hand_id() -> String:
	if not _keyboard_reveal: return ""
	for id: String in _hand_buttons:
		if _hand_buttons[id].has_focus(): return id
	return ""

func battlefield_rect(canvas: CanvasItem) -> Rect2:
	var inverse := canvas.get_global_transform_with_canvas().affine_inverse()
	var transform := inverse * _board.get_global_transform_with_canvas()
	return Rect2(transform * Vector2.ZERO, _board.size * _board.get_global_transform_with_canvas().get_scale())


func get_hand_attachments(canvas: CanvasItem) -> Dictionary:
	var output: Dictionary = {}
	var inverse := canvas.get_global_transform_with_canvas().affine_inverse()
	for group: Control in _unit_views.values():
		var transform := inverse * group.get_global_transform_with_canvas()
		for id: String in group.anchors:
			if _dream_active() and group._unit.get("character","") == "dream_number" and _hand_buttons.has(id):
				var bead: Control = _hand_buttons[id]
				output[id] = inverse * bead.get_global_transform_with_canvas() * (bead.size*.5)
			else: output[id] = transform * group.anchors[id]
	return output


func _release_pointer_drag(event: InputEventMouseButton) -> bool:
	var active: bool = bool(_drag.get("active", false))
	_drag.clear()
	if not active:
		return false # Button.pressed will complete a genuine click selection.
	_suppress_click_until = Time.get_ticks_msec() + 250
	var released_at: Vector2 = get_canvas_transform().affine_inverse() * event.position
	_target = _hand_at(released_at)
	var origin: Control = _hand_buttons.get(_source, _source_buttons.get(_source))
	var returned_to_source: bool = origin != null and origin.call("_has_point", origin.get_global_transform().affine_inverse() * released_at)
	if not returned_to_source:
		_submit_selection()
	# All paths end the visual/input transaction, including an illegal preview,
	# no target, newly paused battle, and a guarded collision. Core queue is separate.
	_clear_selection()
	return true

func _pointer_left_window() -> void:
	_nested_reset()
	_boundary_warp_echo = Vector2(INF, INF)
	_boundary_last = Vector2(INF, INF)
	if not _drag.is_empty() or ((boundary_active() or nested_boundary_active() or portal_active()) and not _source.is_empty()):
		_suppress_click_until = Time.get_ticks_msec() + 250
		_clear_selection()

func _refresh_score() -> void:
	if not _built or _score == null: return
	var score: Dictionary = _snapshot.get("score", {})
	_score.text = "SCORE  %09d" % int(score.get("total", 0))
	var card: Dictionary = score.get("spell", {})
	if fate_active():
		var bonus:Dictionary=_snapshot.spell.fateCoins
		_spell_score.text="BONUS  ·  30秒  ·  每枚 %s 分"%_score_number(int(bonus.get("coinValue",10000)))
		_spell_score.add_theme_color_override("font_color",GOLD)
		return
	if str(card.get("kind", "")) != "spell":
		_spell_score.text = "非符  ·  本段无符卡奖金"
		_spell_score.add_theme_color_override("font_color", MUTED)
	elif card.get("settled",false) and score.get("lastResult") is Dictionary and score.lastResult.get("capture",false):
		_spell_score.text = "符卡已获取 · 奖励 ＋" + _score_number(int(score.lastResult.get("captureAward",0)))
		_spell_score.add_theme_color_override("font_color", GOLD)
	elif bool(card.get("eligible", false)):
		_spell_score.text = "符卡奖金  %s   ·   无伤 / 无 BOMB" % _score_number(int(card.get("current", 0)))
		_spell_score.add_theme_color_override("font_color", GOLD)
	else:
		_spell_score.text = "获取失败  ·  %s  ·  仍可继续" % _score_failure(card.get("failureReasons", []))
		_spell_score.add_theme_color_override("font_color", RED)

func _score_number(value: int) -> String:
	var raw := str(value)
	var result := ""
	for index: int in raw.length():
		if index > 0 and (raw.length() - index) % 3 == 0: result += ","
		result += raw[index]
	return result

func _score_failure(reasons: Array) -> String:
	var labels: PackedStringArray = []
	for reason: Variant in reasons:
		labels.append(str({"bomb":"使用 BOMB", "bombUsed":"使用 BOMB", "lifeLost":"掉残", "life_lost":"掉残", "defeat":"生命耗尽", "legacyUnscored":"旧版未计分", "timeout":"时间到"}.get(str(reason), str(reason))))
	return " / ".join(labels) if not labels.is_empty() else "本符奖励失效"



func boundary_active() -> bool:
	var run: Dictionary = _snapshot.get("run", {})
	return str(run.get("campaign", "main")) == "main" and int(run.get("stage", -1)) == 4 and int(run.get("spellIndex", -1)) == 1

func _boundary_world_rect() -> Rect2:
	if not _built: return Rect2()
	var board_rect := _board.get_global_rect()
	var top := _enemy_band.get_global_rect().position.y
	var bottom := _player_row.get_global_rect().end.y
	return Rect2(board_rect.position.x, top, board_rect.size.x, maxf(1.0, bottom - top))

func boundary_rect(canvas: CanvasItem) -> Rect2:
	var arena := _boundary_world_rect()
	var transform := canvas.get_global_transform_with_canvas().affine_inverse() * get_canvas_transform()
	return Rect2(transform * arena.position, transform * arena.end - transform * arena.position)

func boundary_paths(points: PackedVector2Array, canvas: CanvasItem) -> Array[PackedVector2Array]:
	if not boundary_active(): return [points] if points.size() > 1 else []
	return BOUNDARY.split_path(points, boundary_rect(canvas))

func _boundary_reset() -> void:
	_nested_reset()
	_boundary_side = 0
	_boundary_edge_armed = true
	_boundary_warp_echo = Vector2(INF, INF)
	_boundary_last = Vector2(INF, INF)

func _boundary_resized() -> void:
	if boundary_active() or nested_boundary_active() or portal_active():
		_clear_selection()
	_boundary_reset()

func _boundary_focus_policy() -> void:
	# Combat hotkeys must not teleport selection through the wall. HUD remains
	# keyboard navigable, including pause and title; ordinary phases keep Tab.
	for controls: Dictionary in [_hand_buttons, _source_buttons, _op_buttons]:
		for button: Button in controls.values():
			button.focus_mode = Control.FOCUS_NONE if boundary_active() or nested_boundary_active() or portal_active() else Control.FOCUS_ALL
	var footer: Label = _body.get_child(-1)
	_nested_spacing()
	if portal_active():
		footer.text = str(ProjectSettings.get_setting("application/config/version", "TN-EXE-P0.30.1"))
		return
	if nested_boundary_active():
		footer.text = str(ProjectSettings.get_setting("application/config/version", "TN-EXE-P0.30.1"))
		return
	footer.text = str(ProjectSettings.get_setting("application/config/version", "TN-EXE-P0.30.1"))

func _nested_spacing() -> void:
	var compact:=nested_boundary_active() or portal_active()
	# Normal battle trades the duplicate footer for a stable two-line feedback
	# slot. Compact boundary layouts already place feedback beside the gates.
	_body.get_child(-1).visible = _route != "battle" or compact
	var top := 36 if portal_active() else 24 if compact else 0
	var bottom := 8 if portal_active() else 20 if compact else 0
	var desired_parent: Node=_enemy_band if compact else _status_slot
	if _status.get_parent()==desired_parent and _op_frame_space.get_theme_constant("margin_top")==top and _op_frame_space.get_theme_constant("margin_bottom")==bottom:return
	# Reuse the feedback row's vertical space as a clear lane above/below the
	# two-gate frame; feedback itself fits in the newly freed normal left lane.
	if _status.get_parent()!=desired_parent:_status.reparent(desired_parent,false)
	_status_slot.visible=not compact
	_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if compact else Control.PRESET_FULL_RECT)
	_op_frame_space.add_theme_constant_override("margin_top",top)
	_op_frame_space.add_theme_constant_override("margin_bottom",bottom)
	_status.max_lines_visible=4 if compact else 2
	_status.add_theme_font_size_override("font_size",19 if compact else 23)
	_layout_nested_status.call_deferred()

func _layout_nested_status() -> void:
	if not _built or _status.get_parent()!=_enemy_band:return
	if portal_active():
		var arena := _boundary_world_rect()
		var gate: Rect2 = _op_buttons.add.get_global_rect()
		var width := minf(400.0,gate.position.x-arena.position.x-48.0)
		if width<=0.0:return
		_status.position=_enemy_band.get_global_transform().affine_inverse()*Vector2(arena.position.x+16.0,gate.get_center().y-56.0)
		_status.size=Vector2(width,112.0)
		return
	if not nested_boundary_active():return
	var rects:=_nested_world_rects()
	if rects.size()!=2:return
	var arena:=_boundary_world_rect()
	var width:=minf(400,rects[0].position.x-arena.position.x-48)
	if width<=0:return
	var anchor:=Vector2(arena.position.x+16,rects[1].get_center().y-56)
	_status.position=_enemy_band.get_global_transform().affine_inverse()*anchor
	_status.size=Vector2(width,112)

func _boundary_control_allowed(control: Control) -> bool:
	if control == null: return false
	if nested_boundary_active():
		return not _nested_state.is_empty() and control.get_global_rect().grow(2.0).has_point(_nested_state.point)
	if not boundary_active(): return true
	if _boundary_side == 0:
		return false # An actual mouse packet must establish the current side.
	return BOUNDARY.side_of(control.get_global_rect().get_center(), _boundary_world_rect()) == _boundary_side

func _boundary_filter_event(event: InputEvent) -> void:
	if not boundary_active() or not _can_interact(): return
	if DisplayServer.get_name() != "headless" and not get_window().has_focus(): return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	var viewport_point: Vector2 = event.position
	# Never warp an OS cursor after it has left the window or on focus loss.
	if not get_viewport_rect().has_point(viewport_point): return
	var point: Vector2 = get_canvas_transform().affine_inverse() * viewport_point
	var arena := _boundary_world_rect()
	# HUD/record controls remain free. Retaining side prevents a return through
	# the opposite half from circumventing the central wall.
	if point.y < arena.position.y or point.y > arena.end.y: return
	if _boundary_side == 0: _boundary_side = BOUNDARY.side_of(point, arena)
	boundary_metrics.motions += 1
	if _boundary_warp_echo.is_finite() and point.distance_squared_to(_boundary_warp_echo) < 9.0:
		_boundary_warp_echo = Vector2(INF, INF)
		_boundary_last = point
		if not _drag.is_empty(): _drag.last = point
		return
	var result := BOUNDARY.constrain(point, arena, _boundary_side, _boundary_edge_armed)
	var adjusted: Vector2 = result.point
	_boundary_side = int(result.side)
	_boundary_edge_armed = bool(result.armed)
	if adjusted != point:
		if result.wrapped:
			boundary_metrics.warps += 1
		else:
			boundary_metrics.clamps += 1
		_boundary_warp_echo = adjusted
		event.position = get_canvas_transform() * adjusted
		event.global_position = event.position
		# warp_mouse expects viewport coordinates; no desktop/global mouse mode.
		if DisplayServer.get_name() != "headless": get_viewport().warp_mouse(event.position)
	_boundary_last = adjusted

func nested_boundary_active() -> bool:
	var run: Dictionary = _snapshot.get("run", {})
	return str(run.get("campaign", "main")) == "main" and str(run.get("phaseId", "")) == "yakumo-s3"

func portal_active() -> bool:
	return _portals.active

func _portal_controls() -> Dictionary:
	var controls: Dictionary = {}
	for id: String in _hand_buttons: controls["hand:"+id] = _hand_buttons[id]
	for op: String in _op_buttons: controls["op:"+op] = _op_buttons[op]
	for id: String in _source_buttons: controls["source:"+id] = _source_buttons[id]
	return controls

func portal_endpoints(canvas: CanvasItem) -> Dictionary:
	var result: Dictionary = {}
	var inverse := canvas.get_global_transform_with_canvas().affine_inverse()
	var controls := _portal_controls()
	for token: String in controls:
		var control: Control = controls[token]
		var transform := inverse * control.get_global_transform_with_canvas()
		var rect := Rect2(transform * Vector2.ZERO, transform * control.size - transform * Vector2.ZERO)
		result[token] = {"rect":rect,"label":_portal_label(token),"logicalLabel":_portal_label(_portals.resolve(token)),"logical":_portals.resolve(token),"selected":token == _portals.resolve(PORTAL_ROUTER.source_token(_source)) or token == _portals.resolve("op:"+_op) or token == _portals.resolve("hand:"+_target)}
	return result

func _portal_label(token: String) -> String:
	if token.begins_with("op:"): return "算符 " + str(OPS.get(token.trim_prefix("op:"),""))
	if token == "source:one": return "公共1"
	var id := token.trim_prefix("hand:")
	for side: String in ["playerUnits","enemyUnits"]:
		for unit: Dictionary in _snapshot.get(side,[]):
			for hand: Dictionary in unit.get("hands",[]):
				if str(hand.id) == id: return str(unit.get("name","")) + " · " + str(hand.get("label",""))
	return "数字"

func _portal_anchors(canvas: CanvasItem) -> Dictionary:
	var anchors: Dictionary = {}
	var endpoints := portal_endpoints(canvas)
	for token: String in endpoints: anchors[token] = endpoints[token].rect.get_center()
	return anchors

func portal_route(action: Dictionary, canvas: CanvasItem) -> Dictionary:
	return _portals.route(action, _portal_anchors(canvas))

func portal_live_route(canvas: CanvasItem) -> Dictionary:
	if _source.is_empty() or not _can_interact(): return {"active":portal_active(),"segments":[],"transfers":[]}
	return _portals.route(_selected_action(), _portal_anchors(canvas), pointer_for(canvas))

func _portal_hand(id: String) -> Dictionary:
	for side: String in ["playerUnits","enemyUnits"]:
		for unit: Dictionary in _snapshot.get(side, []):
			for hand: Dictionary in unit.get("hands", []):
				if str(hand.id) == id: return hand
	return {}

func _portal_allowed(logical: String, role: String) -> bool:
	if not _can_interact(): return false
	var spell: Dictionary = _snapshot.get("spell", {})
	if logical.begins_with("op:"):
		return role == "operator" and logical.trim_prefix("op:") in OPS and not logical.trim_prefix("op:") in spell.get("blockedOps", [])
	if logical.begins_with("source:"):
		return role == "source" and _source_buttons.has(logical.trim_prefix("source:"))
	if not logical.begins_with("hand:"): return false
	var id := logical.trim_prefix("hand:")
	var hand := _portal_hand(id)
	if hand.is_empty() or bool(hand.get("sealed", false)): return false
	return not id in spell.get("blockedSources" if role == "source" else "blockedTargets", []) if role in ["source","target"] else false

func _portal_sync_controls() -> void:
	var controls := _portal_controls()
	for physical: String in controls:
		var logical := _portals.resolve(physical)
		var control: Button = controls[physical]
		control.disabled = not (_portal_allowed(logical,"source") or _portal_allowed(logical,"operator") or _portal_allowed(logical,"target"))
		if _portals.links.has(physical):
			control.tooltip_text = ""

func _portal_endpoint_at(point: Vector2) -> String:
	var controls := _portal_controls()
	for token: String in controls:
		var control: Control = controls[token]
		# Disabled is a physical visual state, never the logical entrance rule.
		var local := control.get_global_transform().affine_inverse()*point
		if (control.call("_has_point",local) if control.has_method("_has_point") else Rect2(Vector2.ZERO,control.size).has_point(local)): return token
	return ""

func _portal_click(physical: String) -> void:
	var logical := _portals.resolve(physical)
	if _portal_allowed(logical,"operator"):
		_op = logical.trim_prefix("op:")
		_target = ""
	elif not _source.is_empty() and not _op.is_empty() and _portal_allowed(logical,"target"):
		_target = logical.trim_prefix("hand:")
		_submit_selection()
		return
	elif _portal_allowed(logical,"source"):
		_source = logical.trim_prefix("hand:").trim_prefix("source:")
		_target = ""
	else: return
	_feedback_until = 0
	_update_controls(); _sync_sources(); _refresh_preview()
	if not _source.is_empty(): drag_feedback.emit(_source,get_global_transform().affine_inverse()*_pointer_world,_target)

func _portal_operator_crossing(control: Control, token: String, start: Vector2, finish: Vector2) -> float:
	var rect := control.get_global_rect()
	if token.begins_with("op:"): return _crossing_fraction(rect,start,finish)
	# Number beads are circles; a segment touching an empty rectangle corner
	# must not accidentally select an operator hidden behind that bead's portal.
	var radius := minf(rect.size.x,rect.size.y)*0.5
	var offset := start-rect.get_center()
	var delta := finish-start
	if offset.length_squared() <= radius*radius: return 0.0
	var a := delta.length_squared()
	if a < 0.001: return -1.0
	var b := 2.0*offset.dot(delta)
	var c := offset.length_squared()-radius*radius
	var discriminant := b*b-4.0*a*c
	if discriminant < 0.0: return -1.0
	var t := (-b-sqrt(discriminant))/(2.0*a)
	return t if t >= 0.0 and t <= 1.0 else -1.0

func _portal_input(event: InputEvent) -> bool:
	if not portal_active() or not _can_interact(): return false
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return false
	var point: Vector2 = get_canvas_transform().affine_inverse()*event.position
	_pointer_world = point
	var physical := _portal_endpoint_at(point)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_portal_press = physical
			if physical.is_empty(): return false
			var logical := _portals.resolve(physical)
			if _portal_allowed(logical,"source"):
				_drag = {"portal":true,"entry":physical,"source":logical.trim_prefix("hand:").trim_prefix("source:"),"start":point,"last":point,"active":false}
			return true
		var pressed := _portal_press
		_portal_press = ""
		if bool(_drag.get("portal",false)) and bool(_drag.get("active",false)):
			var logical := _portals.resolve(physical)
			_target = logical.trim_prefix("hand:") if _portal_allowed(logical,"target") else ""
			if physical != str(_drag.entry): _submit_selection()
			_clear_selection()
			return true
		_drag.clear()
		if not pressed.is_empty() and physical == pressed: _portal_click(physical)
		return not pressed.is_empty() or not physical.is_empty()
	if event is InputEventMouseMotion and bool(_drag.get("portal",false)):
		if not bool(_drag.active) and point.distance_to(_drag.start) >= 8.0:
			_drag.active = true
			_source = str(_drag.source)
			_op = ""; _target = ""; _feedback_until = 0
		if bool(_drag.active):
			var before := [_source,_op,_target]
			var latest := -1.0
			var controls := _portal_controls()
			for entry: String in controls:
				var logical := _portals.resolve(entry)
				if not _portal_allowed(logical,"operator"): continue
				var crossing := _portal_operator_crossing(controls[entry],entry,_drag.last,point)
				if crossing >= 0.0 and crossing >= latest:
					_op = logical.trim_prefix("op:")
					latest = crossing
			var destination := _portals.resolve(physical)
			_target = destination.trim_prefix("hand:") if _portal_allowed(destination,"target") else ""
			drag_feedback.emit(_source,get_global_transform().affine_inverse()*point,_target)
			if before != [_source,_op,_target]: _update_controls(); _refresh_preview()
		_drag.last = point
		return true
	if event is InputEventMouseMotion and not _source.is_empty():
		var logical := _portals.resolve(physical)
		var hover_target := logical.trim_prefix("hand:") if not _op.is_empty() and _portal_allowed(logical,"target") else ""
		if _target != hover_target:
			_target = hover_target
			_refresh_preview()
		drag_feedback.emit(_source,get_global_transform().affine_inverse()*point,_target)
	return not physical.is_empty()

func _nested_world_rects() -> Array[Rect2]:
	if not _built: return []
	var arena := _boundary_world_rect()
	if arena.size.x < 240.0 or arena.size.y < 200.0: return []
	var gates: Dictionary={}
	var key: Array=[arena]
	for op: String in ["add","sub","mul","div"]:
		var rect: Rect2=_op_buttons[op].get_global_rect()
		if rect.size.x<=0 or rect.size.y<=0:return []
		gates[op]=rect;key.append(rect)
	var enemies: Array[Rect2]=[]
	var players: Array[Rect2]=[]
	for id: String in _hand_buttons:
		var rect: Rect2=_hand_buttons[id].get_global_rect()
		if rect.size.x<=0 or rect.size.y<=0:return []
		key.append(rect)
		if id.begins_with("e-"):enemies.append(rect)
		else:players.append(rect)
	if enemies.size()!=6 or players.size()!=2:return []
	if key==_nested_layout_key:return _nested_layout
	# The two vertical seams occupy the gaps +|− and ×|÷. Only − and ×
	# are enclosed; their complete clickable rectangles remain in one zone.
	var inner: Rect2=gates.sub.merge(gates.mul).grow_individual(0,10,0,10)
	var left:=lerpf(gates.add.end.x,gates.sub.position.x,.5)
	var right:=lerpf(gates.mul.end.x,gates.div.position.x,.5)
	inner.position.x=left;inner.size.x=right-left
	if inner.size.x<80 or inner.size.y<40:return []
	# Include the central four enemy beads plus both player hands. The outer
	# two enemy beads/public 1 stay fully outside, leaving broad normal lanes.
	# A tighter frame around Ran alone would cut Chen/Yukari's adjacent beads.
	enemies.sort_custom(func(a: Rect2,b: Rect2)->bool:return a.get_center().x<b.get_center().x)
	var outer:=inner
	for i: int in range(1,enemies.size()-1):outer=outer.merge(enemies[i])
	for rect: Rect2 in players:outer=outer.merge(rect)
	outer=outer.grow_individual(32,24,32,24).intersection(arena.grow(-24))
	if not outer.grow(-32).encloses(inner):return []
	_nested_layout_key=key;_nested_layout=[outer,inner]
	return _nested_layout

func nested_boundary_rects(canvas: CanvasItem) -> Array[Rect2]:
	var transform := canvas.get_global_transform_with_canvas().affine_inverse() * get_canvas_transform()
	var result: Array[Rect2] = []
	for rect: Rect2 in _nested_world_rects():
		result.append(Rect2(transform * rect.position, transform * rect.end - transform * rect.position))
	return result

func nested_boundary_state(canvas: CanvasItem) -> Dictionary:
	var point: Vector2 = _nested_state.get("point", _pointer_world)
	var transform := canvas.get_global_transform_with_canvas().affine_inverse() * get_canvas_transform()
	return {"active":nested_boundary_active() and _can_interact(), "point":transform * point, "zone":int(_nested_state.get("zone",0)), "transition":maxf(0.0, float(_nested_transition_until - Time.get_ticks_msec()) / 300.0), "stabilizing":not _nested_state.get("gate",{}).is_empty()}

func _nested_reset() -> void:
	_nested_state.clear()
	_nested_pointer.reset()
	_nested_transition_until = 0

func _nested_filter_event(event: InputEvent) -> bool:
	if not nested_boundary_active() or not _can_interact(): return false
	if DisplayServer.get_name() != "headless" and not get_window().has_focus(): return false
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return false
	var viewport_point: Vector2 = event.position
	if not get_viewport_rect().has_point(viewport_point):
		_pointer_left_window()
		return false
	var transform := get_canvas_transform()
	var screen_transform := get_viewport().get_screen_transform()
	if is_zero_approx((screen_transform * transform).determinant()):
		_nested_reset()
		return false
	var point: Vector2 = transform.affine_inverse() * viewport_point
	var arena := _boundary_world_rect()
	var rects := _nested_world_rects()
	if rects.size() != 2: return false
	if _nested_state.is_empty():
		if not arena.has_point(point): return false
		_nested_state = NESTED_BOUNDARY.begin(point, rects[0], rects[1])
		_nested_pointer.begin(viewport_point, screen_transform)
		_pointer_world = point
		return false
	var now := Time.get_ticks_msec()
	var adjusted: Vector2 = _nested_state.point
	if event is InputEventMouseMotion:
		var physical_delta := _nested_pointer.motion(viewport_point, transform, screen_transform)
		if physical_delta == Vector2.ZERO:
			nested_metrics.echoes += 1
			return true
		var viewport_start := transform.affine_inverse() * get_viewport_rect().position
		var viewport_world := Rect2(viewport_start, transform.affine_inverse() * get_viewport_rect().end - viewport_start)
		_nested_state = NESTED_BOUNDARY.advance(_nested_state, physical_delta, rects[0], rects[1], viewport_world)
		adjusted = _nested_state.point
		nested_metrics.motions += 1
		if _nested_state.crossed: _nested_transition_until = now + 300
	else:
		_nested_pointer.begin(viewport_point, screen_transform)
	var left_arena := not arena.has_point(adjusted)
	if left_arena:
		if not _source.is_empty() or not _drag.is_empty(): _clear_selection()
	# Button packets use the controlled coordinate, preventing a raw click from
	# bypassing a boundary between motion packets. No global cursor capture.
	event.position = transform * adjusted
	event.global_position = event.position
	var warp := _nested_pointer.settle(event.position, screen_transform)
	if warp.needed:
		# Same native client-pixel coordinate system used by Viewport.warp_mouse,
		# but already integer, so Windows and our feedback anchor agree exactly.
		if DisplayServer.get_name() != "headless": Input.warp_mouse(Vector2(warp.pixel))
		nested_metrics.warps += 1
	if left_arena: _nested_reset()
	_pointer_world = adjusted
	return false


func flandre_motion_active()->bool:
	return _snapshot.get("run",{}).get("campaign","main")=="main" and _snapshot.get("run",{}).get("phaseId")=="flandre-s1" and _snapshot.get("enemyUnits",[]).size()==4

func _sync_flandre_motion()->void:
	if not flandre_motion_active():return
	var epoch:int=int(_snapshot.get("timing",{}).get("phaseStartMs",0))
	if not _flandre_units.is_empty():
		if epoch!=_flandre_epoch:_flandre_epoch=epoch;_flandre_now=-1;advance_flandre_motion(float(_snapshot.timing.nowMs),true)
		return
	if not is_instance_valid(_flandre_layer):
		_flandre_layer=Control.new();_flandre_layer.name="FlyingFlandre"
		_flandre_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(_flandre_layer)
		_flandre_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for unit:Dictionary in _snapshot.enemyUnits:
		var group:Control=_unit_views[str(unit.id)]
		group.reparent(_flandre_layer,false);group.custom_minimum_size=FLANDRE_MOTION.GROUP_SIZE
		group.size=FLANDRE_MOTION.GROUP_SIZE;group.scale=Vector2.ONE*FLANDRE_MOTION.SCALE
		_flandre_units.append(group);flight_metrics.reparents+=1
	_flandre_layer.show();_flandre_epoch=epoch;_flandre_now=-1;flight_metrics.transitions+=1
	# Fixed targets remain legible in front of portrait wings; flying beads avoid them.
	_op_frame_space.z_index=3;_player_row.z_index=3;_sources_row.z_index=3
	_configure_flandre_geometry.call_deferred()

func _stop_flandre_motion()->void:
	if _flandre_units.is_empty():return
	for group:Control in _flandre_units:
		if is_instance_valid(group):group.scale=Vector2.ONE;group.reparent(_enemy_row,false);flight_metrics.reparents+=1
	_flandre_units.clear();_flandre_epoch=-1;_flandre_now=-1
	_flandre_layer.hide();_op_frame_space.z_index=0;_player_row.z_index=0;_sources_row.z_index=0
	flight_metrics.transitions+=1;_flandre_revision+=1

func _configure_flandre_geometry()->void:
	if _flandre_units.is_empty() or not is_instance_valid(_flandre_layer):return
	var inverse:=_flandre_layer.get_global_transform_with_canvas().affine_inverse()
	var top:Vector2=inverse*_enemy_band.get_global_transform_with_canvas()*Vector2.ZERO
	var bottom:Vector2=inverse*_player_row.get_global_transform_with_canvas()*_player_row.size
	var arena:=Rect2(top,Vector2(_enemy_band.size.x,bottom.y-top.y))
	var gates:Dictionary=get_operator_rects(_flandre_layer)
	var union:=Rect2()
	for rect:Rect2 in gates.values():union=rect if union.size==Vector2.ZERO else union.merge(rect)
	var player_top:float=bottom.y
	for id:String in _hand_buttons:
		if id.begins_with("p-"):
			var button:Control=_hand_buttons[id]
			player_top=minf(player_top,(inverse*button.get_global_transform_with_canvas()*Vector2.ZERO).y)
	var previous_now:float=_flandre_now
	if _flandre_motion.configure(arena,union,player_top):_flandre_now=-1
	advance_flandre_motion(maxf(float(_snapshot.timing.nowMs),previous_now),true)

func advance_flandre_motion(now_ms:float,force:bool=false)->bool:
	if _flandre_units.is_empty() or not flandre_motion_active() or (is_view_paused() and not force):return false
	if is_equal_approx(now_ms,_flandre_now):return false
	_flandre_now=now_ms
	for index:int in _flandre_units.size():_flandre_units[index].position=_flandre_motion.position_at(index,now_ms-_flandre_epoch)
	if bool(_drag.get("active",false)):_target=_hand_at(_pointer_world)
	_flandre_revision+=1;flight_metrics.positionUpdates+=1
	# Node positions drive both Godot GUI hit-testing and every public anchor getter.
	return true

func motion_geometry_revision()->int:return _flandre_revision

func flandre_motion_state()->Dictionary:
	var positions:Array=[]
	for group:Control in _flandre_units:positions.append(group.position)
	return {"active":not _flandre_units.is_empty(),"nowMs":_flandre_now,"phaseStartMs":_flandre_epoch,"positions":positions,"arena":_flandre_motion.arena,"gates":_flandre_motion.gates,"layoutBuilds":_flandre_motion.layout_builds,"revision":_flandre_revision,"metrics":flight_metrics.duplicate()}


func _agent_phase(snapshot: Dictionary) -> bool:
	return snapshot.get("run", {}).get("campaign", "main") == "main" and snapshot.get("run", {}).get("phaseId", "") == "yakumo-agent"

func _display_units(owner: String) -> Array:
	var units: Array = _snapshot.get(owner, []).duplicate()
	if owner=="enemyUnits" and _snapshot.get("spell",{}).get("unconsciousTimer",{}).get("presentationOnly",false):
		units.append({"id":"koishi","character":"koishi","name":"古明地恋","hands":[],"presentationOnly":true})
	if owner == "playerUnits" and _agent_phase(_snapshot):
		var order := {"ran": 0, "reimu": 1, "chen": 2}
		units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(order.get(a.get("character"), 9)) < int(order.get(b.get("character"), 9)))
	return units

func _capture_agent_origins(next_snapshot: Dictionary) -> void:
	if not _agent_phase(next_snapshot) or _agent_phase(_snapshot): return
	_arrival_origins.clear()
	var inverse := get_global_transform_with_canvas().affine_inverse()
	for unit: Dictionary in _snapshot.get("enemyUnits", []):
		var character := str(unit.get("character", ""))
		if character not in ["ran", "chen"]: continue
		var group: Control = _unit_views.get(str(unit.id))
		if not is_instance_valid(group): continue
		var sum := Vector2.ZERO
		for bead: Control in group.beads.values(): sum += inverse * bead.get_global_transform_with_canvas() * (bead.size * 0.5)
		_arrival_origins[character] = sum / maxf(1, group.beads.size())

func start_agent_arrival() -> bool:
	if not _built or not _agent_phase(_snapshot) or _route != "battle" or _arrival_pending: return false
	if is_instance_valid(_arrival_layer) and bool(_arrival_layer.state().active): return false
	_arrival_pending = true
	_arrival_generation += 1
	_clear_selection()
	_begin_agent_arrival.call_deferred(_arrival_generation)
	return true

func _begin_agent_arrival(generation: int) -> void:
	if generation != _arrival_generation or not _arrival_pending: return
	if not _agent_phase(_snapshot) or _route not in ["battle", "settings"]:
		cancel_agent_arrival()
		return
	if not is_instance_valid(_arrival_layer):
		_arrival_layer = AGENT_ARRIVAL.new()
		_arrival_layer.name = "AgentArrival"
		add_child(_arrival_layer)
		_arrival_layer.completed.connect(func(cancelled: bool) -> void: agent_arrival_finished.emit(cancelled))
	var groups: Array[Control] = []
	var origins: Dictionary = {}
	var inverse := get_global_transform_with_canvas().affine_inverse()
	for character: String in ["ran", "chen"]:
		for unit: Dictionary in _snapshot.get("playerUnits", []):
			if unit.get("character") != character: continue
			var group: Control = _unit_views.get(str(unit.id))
			if not is_instance_valid(group): continue
			groups.append(group)
			var enemy_center := inverse * _enemy_band.get_global_transform_with_canvas() * Vector2(_enemy_band.size.x * (0.5 if character == "ran" else 0.23), 190)
			origins[group.get_instance_id()] = _arrival_origins.get(character, enemy_center)
	_arrival_pending = false
	if not _arrival_layer.begin(groups, origins, _reduced_motion):
		agent_arrival_finished.emit(true)
		return
	_arrival_layer.visible = _route == "battle"
	_arrival_layer.refresh_destinations.call_deferred()

func advance_agent_arrival(delta: float) -> bool:
	if _route != "battle" or not is_instance_valid(_arrival_layer): return false
	for reason: String in _pause_reasons:
		if reason != "agent_arrival": return false
	return _arrival_layer.advance(delta)

func cancel_agent_arrival() -> void:
	var pending := _arrival_pending
	_arrival_pending = false
	_arrival_generation += 1
	if is_instance_valid(_arrival_layer): _arrival_layer.cancel()
	if pending: agent_arrival_finished.emit(true)

func agent_arrival_state() -> Dictionary:
	var state: Dictionary = _arrival_layer.state() if is_instance_valid(_arrival_layer) else {"active": false}
	state.pending = _arrival_pending
	state.generation = _arrival_generation
	state.origins = _arrival_origins.duplicate()
	return state

func _build_difficulty() -> void:
	_menu_art.hide()
	var canvas := Control.new()
	canvas.name = "RankComposition"
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page.add_child(canvas)
	var heading := _label("难度选择", 70, Color("71382e"))
	if _resolver.is_valid():
		var font: Variant = _resolver.call("font_chapter")
		if font is Font: heading.add_theme_font_override("font", font)
	canvas.add_child(heading)
	var english := _label("S E L E C T   R A N K", 22, Color("845c4a"))
	canvas.add_child(english)
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.modulate = Color(1,1,1,.50)
	if _resolver.is_valid(): art.texture = _resolver.call("portrait_reimu_confident") as Texture2D
	canvas.add_child(art)
	var seal := _label("常", 200, Color("a33430"))
	seal.rotation = -.1
	seal.add_theme_color_override("font_outline_color",Color("f4e7ce"))
	seal.add_theme_constant_override("outline_size",5)
	if _resolver.is_valid():
		var font: Variant = _resolver.call("font_chapter")
		if font is Font: seal.add_theme_font_override("font",font)
	canvas.add_child(seal)
	var selected := _label("NORMAL", 38, Color("71382e"))
	canvas.add_child(selected)
	var description := _label("读懂目标，留意下一步。", 24, Color("71382e"))
	canvas.add_child(description)
	var menu := VBoxContainer.new()
	menu.name = "RankMenu"
	menu.add_theme_constant_override("separation",22)
	canvas.add_child(menu)
	var names := {"easy":"易", "normal":"常", "hard":"难", "lunatic":"狂"}
	var lines := {"easy":"初来乍到，也能从容借数。", "normal":"读懂目标，留意下一步。", "hard":"迟疑片刻，机会便擦肩而过。", "lunatic":"此处的常识，尚且算得清吗？"}
	var captions := {"easy":"初探异变", "normal":"寻常的退治", "hard":"进退有数", "lunatic":"常识之外"}
	for rank: String in ["easy", "normal", "hard", "lunatic"]:
		var button := _title_item(menu, rank.to_upper(), captions[rank], func() -> void:
			_difficulty = rank
			_nav("battle", {"intent":"new_run", "difficulty":rank}))
		button.name = "Difficulty_" + rank
		button.custom_minimum_size = Vector2(490,72)
		var highlight := func() -> void:
			seal.text = names[rank]
			selected.text = rank.to_upper()
			description.text = lines[rank]
		button.focus_entered.connect(highlight)
		button.mouse_entered.connect(highlight)
	var back := _title_item(canvas,"Back","返回标题",func() -> void: _nav("title",{}))
	var layout := func() -> void:
		var w := canvas.size.x
		var h := canvas.size.y
		heading.position = Vector2(w*.055,h*.025)
		english.position = Vector2(w*.06,h*.16)
		art.position = Vector2(w*.22,h*.12)
		art.size = Vector2(w*.37,h*.87)
		seal.position = Vector2(w*.12,h*.33)
		selected.position = Vector2(w*.12,h*.72)
		description.position = Vector2(w*.12,h*.81)
		menu.position = Vector2(w*.59,h*.25)
		menu.size = Vector2(w*.39,365)
		back.position = Vector2(w*.59,h*.87)
	layout.call_deferred()
	canvas.resized.connect(layout)

func _dream_active() -> bool:
	return bool(_snapshot.get("spell",{}).get("dreamNumbers",{}).get("active",false))

func prepare_dialogue_layout() -> void:
	_p28_suspended=true
	_restore_p28_layout()
	_volcano_suspended = true
	_restore_volcano_layout()
	_dream_suspended = true
	_restore_dream_layout()

func resume_battle_layout() -> void:
	_p28_suspended=false
	_sync_p28_layout.call_deferred()
	_volcano_suspended = false
	if volcano_active(): _sync_volcano_layout.call_deferred()
	_dream_suspended = false
	_clear_dream_return_actors()
	if _dream_active(): _sync_dream_layout.call_deferred()

func _dream_float(control: Control) -> void:
	var holder := Control.new()
	holder.custom_minimum_size = control.custom_minimum_size
	holder.size_flags_horizontal = control.size_flags_horizontal
	holder.size_flags_vertical = control.size_flags_vertical
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parent := control.get_parent()
	var index := control.get_index()
	var saved_size := control.size
	parent.add_child(holder)
	parent.move_child(holder,index)
	_dream_saved.append({"node":control,"parent":parent,"holder":holder,"size":saved_size,"position":control.position,"scale":control.scale})
	control.reparent(_dream_layer,true)
	control.size = saved_size

func _sync_dream_layout() -> void:
	if not _dream_active() or _dream_suspended or _route != "battle": return
	if not _dream_saved.is_empty():
		advance_dream_motion(float(_snapshot.get("timing",{}).get("nowMs",0)),true)
		return
	if not is_instance_valid(_dream_layer):
		_dream_layer = Control.new()
		_dream_layer.name = "DreamArena"
		_dream_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_dream_layer)
		_dream_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for unit: Dictionary in _snapshot.get("playerUnits",[]):
		var group: Control = _unit_views.get(str(unit.id))
		if is_instance_valid(group): _dream_float(group)
	for row: Dictionary in _snapshot.get("spell",{}).get("dreamNumbers",{}).get("numbers",[]):
		var button: Control = _hand_buttons.get(str(row.handId))
		if is_instance_valid(button): _dream_float(button)
	for button: Control in _op_buttons.values(): _dream_float(button)
	_status.modulate.a = 0
	_enemy_row.modulate.a = 0
	_dream_layer.show()
	_dream_now = -1
	advance_dream_motion(float(_snapshot.get("timing",{}).get("nowMs",0)),true)

func _restore_dream_layout() -> void:
	for state: Dictionary in _dream_saved:
		var control: Control = state.node
		if is_instance_valid(control) and is_instance_valid(state.parent):
			control.reparent(state.parent,false)
			state.parent.move_child(control,state.holder.get_index())
			control.size = state.size
			control.position = state.position
			control.scale = state.scale
			control.modulate.a = 1
		if is_instance_valid(state.holder): state.holder.queue_free()
	_dream_saved.clear()
	_dream_now = -1
	if is_instance_valid(_dream_layer): _dream_layer.hide()
	if is_instance_valid(_status): _status.modulate.a = 1
	if is_instance_valid(_enemy_row): _enemy_row.modulate.a = 1
	_flandre_revision += 1

func advance_dream_motion(now_ms: float, force: bool = false) -> bool:
	if _dream_saved.is_empty() or not _dream_active() or _dream_suspended or _route != "battle" or (is_view_paused() and not force): return false
	if is_equal_approx(now_ms,_dream_now) and not force: return false
	_dream_now = now_ms
	var area := battlefield_rect(_dream_layer).grow(-30)
	var center := area.get_center()
	var dream: Dictionary = _snapshot.spell.dreamNumbers
	for unit: Dictionary in _snapshot.get("playerUnits",[]):
		var group: Control = _unit_views.get(str(unit.id))
		if is_instance_valid(group): group.position = center-group.size*.5
	var phase_start := float(_snapshot.get("timing",{}).get("phaseStartMs",0))
	var angle := (now_ms-phase_start)/maxf(1,float(dream.get("orbit",{}).get("periodMs",120000)))*TAU
	var i := 0
	for op: String in OPS:
		var gate: Control = _op_buttons[op]
		var radius := Vector2(minf(area.size.x*.25,340),minf(area.size.y*.33,235))
		var a := angle + float(i)*TAU/4
		gate.position = center+Vector2(cos(a),sin(a))*radius-gate.size*.5
		i += 1
	for row: Dictionary in dream.get("numbers",[]):
		var bead: Control = _hand_buttons.get(str(row.handId))
		if not is_instance_valid(bead): continue
		var at: Vector2 = DREAM_MOTION.position_at(row,now_ms)
		bead.position = area.position+at*area.size-bead.size*.5
		bead.modulate.a = DREAM_MOTION.opacity_at(row,now_ms)
		bead.visible = bead.modulate.a > .01
	_flandre_revision += 1
	if bool(_drag.get("active",false)): _target = _hand_at(_pointer_world)
	return true

func dream_layout_state() -> Dictionary:
	return {"active":not _dream_saved.is_empty(),"suspended":_dream_suspended,"nowMs":_dream_now,"nodes":_dream_saved.size(),"returnedActors":is_instance_valid(_dream_return_actors)}

func finish_dream_presentation() -> void:
	if not _dream_active(): return
	prepare_dialogue_layout()
	if is_instance_valid(_dream_return_actors): return
	# The dream numbers have no physical character. During the already timed
	# result hold restore the two authors of the dream as portraits only: no
	# invented values, targets, clocks or clickable substitute battle state.
	_enemy_row.hide()
	_dream_return_actors = Control.new()
	_dream_return_actors.name = "DreamAuthorsReturn"
	_dream_return_actors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_band.add_child(_dream_return_actors)
	_dream_return_actors.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i: int in 2:
		var character: String = ["satori", "koishi"][i]
		var picture := TextureRect.new()
		picture.name = "Returned_" + character
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _resolver.is_valid(): picture.texture = _resolver.call("portrait_"+character+"_defeated") as Texture2D
		_dream_return_actors.add_child(picture)
		picture.anchor_left = .2+float(i)*.3
		picture.anchor_right = .5+float(i)*.3
		picture.anchor_bottom = 1
		picture.offset_top = -12
		picture.offset_bottom = -28
		var label := _label(["古明地觉", "古明地恋"][i],22,Color("e3bbdc"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_dream_return_actors.add_child(label)
		label.anchor_left = picture.anchor_left
		label.anchor_right = picture.anchor_right
		label.anchor_top = 1
		label.anchor_bottom = 1
		label.offset_top = -30
	_flandre_revision += 1

func _clear_dream_return_actors() -> void:
	if is_instance_valid(_dream_return_actors):
		_dream_return_actors.get_parent().remove_child(_dream_return_actors)
		_dream_return_actors.queue_free()
	_dream_return_actors = null
	if is_instance_valid(_enemy_row): _enemy_row.show()

func volcano_active() -> bool:
	return bool(_snapshot.get("spell",{}).get("mokouHazards",{}).get("operatorOrbit",false))

func _sync_volcano_layout() -> void:
	if not volcano_active() or _volcano_suspended or _route != "battle":return
	if not is_instance_valid(_volcano_layer):
		_volcano_layer = Control.new()
		_volcano_layer.name = "FujiOperatorOrbit"
		_volcano_layer.z_index = 4 # Real controls remain legible over eruption, below dialogue/pause.
		_volcano_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_volcano_layer)
		_volcano_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _volcano_saved.is_empty():
		for gate: Control in _op_buttons.values():
			var holder := Control.new()
			holder.custom_minimum_size = gate.custom_minimum_size
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var parent := gate.get_parent()
			var index := gate.get_index()
			parent.add_child(holder);parent.move_child(holder,index)
			var old_styles:Dictionary={}
			for style_name:String in ["normal","hover","pressed","focus","disabled"]:
				old_styles[style_name]=gate.get_theme_stylebox(style_name)
				var compact:StyleBox=old_styles[style_name].duplicate()
				compact.content_margin_top=2;compact.content_margin_bottom=2
				compact.content_margin_left=4;compact.content_margin_right=4
				gate.add_theme_stylebox_override(style_name,compact)
			_volcano_saved.append({"node":gate,"parent":parent,"holder":holder,"size":gate.size,"position":gate.position,"minimum":gate.custom_minimum_size,"styles":old_styles})
			gate.reparent(_volcano_layer,true)
			gate.add_theme_font_size_override("font_size",26)
			gate.custom_minimum_size=Vector2(86,44);gate.size=Vector2(86,44)
	_volcano_layer.show()
	if _volcano_group_states.is_empty():
		# Moving children must not remain below later ordinary VBox rows: those
		# transparent rows can consume GUI input outside the old actor row.
		for group:Control in _unit_views.values():
			var holder:=Control.new()
			holder.custom_minimum_size=group.custom_minimum_size
			holder.size_flags_horizontal=group.size_flags_horizontal
			holder.size_flags_vertical=group.size_flags_vertical
			holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var parent:=group.get_parent();var index:=group.get_index()
			parent.add_child(holder);parent.move_child(holder,index)
			_volcano_group_states.append({"node":group,"parent":parent,"holder":holder})
			group.reparent(_volcano_layer,true)
	if _volcano_bomb_state.is_empty():
		var holder:=Control.new();holder.custom_minimum_size=_bomb.size;holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var parent:=_bomb.get_parent();var index:int=_bomb.get_index()
		parent.add_child(holder);parent.move_child(holder,index)
		_volcano_bomb_state={"parent":parent,"holder":holder,"size":_bomb.size}
		_bomb.reparent(_volcano_layer,true)
	if _volcano_source_state.is_empty():
		_volcano_source_state = {"parent":_sources_row.get_parent(),"position":_sources_row.position}
		_sources_row.reparent(_volcano_layer,true)
	_layout_volcano_hands(true)
	advance_volcano_motion(float(_snapshot.get("timing",{}).get("nowMs",0)),true)

func _restore_volcano_layout() -> void:
	for state:Dictionary in _volcano_group_states:
		if is_instance_valid(state.node) and is_instance_valid(state.parent):
			state.node.reparent(state.parent,false)
			state.parent.move_child(state.node,state.holder.get_index())
		if is_instance_valid(state.holder):
			state.holder.get_parent().remove_child(state.holder)
			state.holder.queue_free()
	_volcano_group_states.clear()
	if not _volcano_bomb_state.is_empty():
		_bomb.reparent(_volcano_bomb_state.parent,false)
		_volcano_bomb_state.parent.move_child(_bomb,_volcano_bomb_state.holder.get_index())
		_bomb.size=_volcano_bomb_state.size
		_volcano_bomb_state.holder.queue_free();_volcano_bomb_state.clear()
	for id:String in _volcano_bead_sizes:
		if _hand_buttons.has(id):
			var bead:Control=_hand_buttons[id]
			bead.configure(_volcano_bead_sizes[id],_number_font,bead._accent)
	_volcano_bead_sizes.clear()
	for state:Dictionary in _volcano_clock_states:
		if is_instance_valid(state.node):state.node.visible=state.visible
	_volcano_clock_states.clear()
	if not _volcano_source_state.is_empty():
		_sources_row.reparent(_volcano_source_state.parent,false)
		_sources_row.position = _volcano_source_state.position
		_volcano_source_state.clear()
	if _volcano_hands_positioned:
		_volcano_hands_positioned = false
		_volcano_hand_area = Rect2()
		for group: Control in _unit_views.values():
			if is_instance_valid(group):
				group.orbital_presentation=false
				group._layout()
	for state: Dictionary in _volcano_saved:
		if is_instance_valid(state.node) and is_instance_valid(state.parent):
			state.node.reparent(state.parent,false)
			state.parent.move_child(state.node,state.holder.get_index())
			state.node.custom_minimum_size=state.minimum
			state.node.add_theme_font_size_override("font_size",36)
			for style_name:String in state.get("styles",{}):state.node.add_theme_stylebox_override(style_name,state.styles[style_name])
			state.node.size = state.size
			state.node.position = state.position
		if is_instance_valid(state.holder):state.holder.queue_free()
	_volcano_saved.clear()
	_volcano_now = -1
	_volcano_base_hands.clear()
	_volcano_layout_key.clear()
	if is_instance_valid(_volcano_layer):_volcano_layer.hide()
	_flandre_revision += 1

func advance_volcano_motion(now_ms: float, force: bool = false) -> bool:
	if _volcano_saved.is_empty() or not volcano_active() or _volcano_suspended or _route != "battle" or (is_view_paused() and not force):return false
	var area := battlefield_rect(_volcano_layer).grow(-30)
	if is_equal_approx(now_ms,_volcano_now) and area==_volcano_hand_area and not force:return false
	_volcano_now = now_ms
	if area != _volcano_hand_area: _layout_volcano_hands()
	_place_volcano_motion(now_ms,area)
	return true

func _place_volcano_motion(now_ms:float,area:Rect2)->void:
	# Kinematic placement only: no minimum sizes, Container sort or core layout
	# publication. A geometry refresh must also call this at the same clock.
	var start: float = float(_snapshot.get("timing",{}).get("phaseStartMs",0))
	for op: String in OPS:
		var gate: Control = _op_buttons[op]
		gate.position = area.position+MOKOU_MOTION.operator_position(op,now_ms,start)*area.size-gate.size*.5
	var aspect: float=area.size.x/maxf(1,area.size.y)
	var canvas := _volcano_layer.get_global_transform_with_canvas()
	var start_time: float=float(_snapshot.get("timing",{}).get("phaseStartMs",0))
	for id: String in _hand_buttons:
		if not _volcano_base_hands.has(id):continue
		var bead: Control=_hand_buttons[id]
		var point: Vector2=P28_GEOMETRY.hand_position(id,_volcano_base_hands,now_ms,start_time,aspect)
		bead.position=bead.get_parent().get_global_transform_with_canvas().affine_inverse()*canvas*(area.position+point*area.size)-bead.size*.5
	for group: Control in _unit_views.values():
		_move_volcano_body(group,area,now_ms,start_time)
		group.queue_redraw()
	_flandre_revision += 1
	if bool(_drag.get("active",false)):_target = _hand_at(_pointer_world)

func _layout_volcano_hands(force: bool = false) -> void:
	if not is_instance_valid(_volcano_layer) or _volcano_saved.is_empty(): return
	var area := battlefield_rect(_volcano_layer).grow(-30)
	var key: Array=[area]
	for group: Control in _unit_views.values():key.append(group.get_global_transform_with_canvas());key.append(group.size)
	if key==_volcano_layout_key:return
	_volcano_layout_key=key
	_volcano_hands_positioned=true
	_volcano_hand_area=area
	_volcano_base_hands.clear()
	for id:String in _hand_buttons:
		var bead:Control=_hand_buttons[id]
		if not _volcano_bead_sizes.has(id):_volcano_bead_sizes[id]=bead.size.x
		bead.configure(88*minf(1,area.size.x/1820.0),_number_font,bead._accent)
	for group: Control in _unit_views.values():group._layout()
	var inverse:=_volcano_layer.get_global_transform_with_canvas().affine_inverse()
	for id: String in _hand_buttons:
		var bead: Control=_hand_buttons[id]
		var center: Vector2=inverse*bead.get_global_transform_with_canvas()*(bead.size*.5)
		var normalized:Vector2=(center-area.position)/area.size
		var side:float=1 if id.ends_with("-l") else -1
		normalized=Vector2(.5+side*72.0*minf(1,area.size.x/1820.0)/area.size.x,(.27 if id.begins_with("e-") else .88)+side*8.0*minf(1,area.size.x/1820.0)/area.size.y)
		_volcano_base_hands[id]=[normalized.x,normalized.y]
	var one:Control=_source_buttons.get("one")
	if is_instance_valid(one):
		var desired:Vector2=area.position+area.size*Vector2(.05,.23)
		var current:Vector2=inverse*one.get_global_transform_with_canvas()*(one.size*.5)
		_sources_row.position+=desired-current
		var point:Vector2=(desired-area.position)/area.size
		_volcano_base_hands["one"]=[point.x,point.y]
	# Bodies and fixed local hand offsets travel as two coherent groups.
	var canvas:=_volcano_layer.get_global_transform_with_canvas()
	for group:Control in _unit_views.values():
		_move_volcano_body(group,area,float(_snapshot.timing.nowMs),float(_snapshot.timing.phaseStartMs))
		if _volcano_clock_states.is_empty() or not _volcano_clock_states.any(func(state:Dictionary)->bool:return state.node==group.caption):
			for label:Control in [group.caption,group.clock_label,group.clock_bar]:_volcano_clock_states.append({"node":label,"visible":label.visible})
		group.caption.hide();group.clock_label.show()
		var clock_center:Vector2=area.position+area.size*Vector2(.92 if group._player else .75,.18)
		group.clock_bar.position=group.get_global_transform_with_canvas().affine_inverse()*canvas*clock_center-Vector2(75,0)
		group.clock_bar.size=Vector2(150,6)
		group.clock_label.position=group.clock_bar.position+Vector2(-10,-29)
		group.clock_label.size=Vector2(170,24)
		group.queue_redraw()
	for op:String in OPS:
		_op_buttons[op].custom_minimum_size=Vector2(86,44)*minf(1,area.size.x/1820.0)
		_op_buttons[op].size=_op_buttons[op].custom_minimum_size
		_op_buttons[op].add_theme_font_size_override("font_size",int(26*minf(1,area.size.x/1820.0)))
	_bomb.size=Vector2(240,48)*minf(1,area.size.x/1820.0)
	_bomb.position=area.position+area.size*Vector2(.92,.23)-_bomb.size*.5
	# Deferred roster/source layout may land while time is frozen. Reapply all
	# moving controls now, rather than waiting for a different clock value.
	_place_volcano_motion(_volcano_now if _volcano_now>=0 else float(_snapshot.timing.nowMs),area)
	_flandre_revision+=1
	_op_row.queue_sort() # One layout publication per actual geometry change.

func _move_volcano_body(group:Control,area:Rect2,now_ms:float,start_ms:float)->void:
	group.orbital_presentation=true
	var center:Vector2=area.position+P28_GEOMETRY.fuji_actor_position("player" if group._player else "enemy",now_ms,start_ms)*area.size
	var local:Vector2=group.get_global_transform_with_canvas().affine_inverse()*_volcano_layer.get_global_transform_with_canvas()*center
	var art_scale:float=minf(1,area.size.x/1820.0)
	group.portrait.position=local-Vector2(50,75)*art_scale
	group.portrait.size=Vector2(100,150)*art_scale
	group._texture_rect=Rect2(group.portrait.position,group.portrait.size)
	var attachments:Dictionary=group.ATTACHMENTS.get(group._unit.get("character",""),{})
	for id:String in group.beads:
		var part:String="l" if id.ends_with("-l") else "r"
		group.anchors[id]=group._texture_rect.position+group._texture_rect.size*attachments.get(part,Vector2(.5,.5))

func get_interaction_hand_rects(canvas: CanvasItem) -> Dictionary:
	var rects:Dictionary=get_hand_rects(canvas)
	if not volcano_active() or _volcano_base_hands.is_empty():return rects
	var area:Rect2=battlefield_rect(_volcano_layer).grow(-30)
	var transform:=canvas.get_global_transform_with_canvas().affine_inverse()*_volcano_layer.get_global_transform_with_canvas()
	for id:String in _volcano_base_hands:
		if not rects.has(id):continue
		var p:Array=_volcano_base_hands[id]
		var center:Vector2=transform*(area.position+Vector2(p[0],p[1])*area.size)
		var control:Control=_source_buttons.get("one") if id=="one" else _hand_buttons.get(id)
		var basis:Transform2D=canvas.get_global_transform_with_canvas().affine_inverse()*control.get_global_transform_with_canvas()
		var nominal_size:Vector2=control.custom_minimum_size if id=="one" else Vector2.ONE*88*minf(1,area.size.x/1820.0)
		var stable_size:Vector2=nominal_size*basis.get_scale().abs()
		rects[id]=Rect2(center-stable_size*.5,stable_size)
	return rects

func volcano_layout_state() -> Dictionary:
	return {"active":not _volcano_saved.is_empty(),"suspended":_volcano_suspended,"nodes":_volcano_saved.size(),"nowMs":_volcano_now}

func fate_active() -> bool:
	return bool(_snapshot.get("spell",{}).get("fateCoins",{}).get("active",false))

func coop_side_active() -> bool:
	return str(_snapshot.get("run",{}).get("phaseId",""))=="flandre-mokou-tobe"

func _sync_p28_layout() -> void:
	if _route!="battle" or _p28_suspended:return
	if fate_active():
		if _p28_fate_saved.is_empty():_p28_fate_saved={"playerMin":_player_row.custom_minimum_size,"opMin":_op_frame_space.custom_minimum_size,"queueMin":_queue.get_parent().custom_minimum_size}
		_player_row.custom_minimum_size.y=254
		_op_frame_space.custom_minimum_size.y=72
		for group:Control in _unit_views.values():group.hide()
		for gate:Control in _op_buttons.values():gate.hide()
		_sources_row.hide();_status.hide()
		_queue.get_parent().custom_minimum_size.y=_queue.get_parent().size.y
		for control:Control in _queue.get_parent().get_children():control.hide()
		return
	if not coop_side_active():return
	if not is_instance_valid(_p28_layer):
		_p28_layer=Control.new();_p28_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(_p28_layer);_p28_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_p28_layer.z_index=1
		for op:String in OPS:
			var gate:=_label(str(OPS[op]),34,GOLD)
			gate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;gate.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			gate.mouse_filter=Control.MOUSE_FILTER_IGNORE;gate.size=Vector2(80,54)
			_p28_layer.add_child(gate);_p28_side_gates[op]=gate
	_p28_layer.show()
	if _p28_saved.is_empty():
		for group:Control in _unit_views.values():
			var parent:Node=group.get_parent();var holder:=Control.new();holder.custom_minimum_size=group.size;holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
			parent.add_child(holder);parent.move_child(holder,group.get_index())
			_p28_saved.append({"node":group,"parent":parent,"holder":holder,"size":group.size,"min":group.custom_minimum_size,"scale":group.scale})
			group.reparent(_p28_layer,true)
		for control:Control in [_op_buttons.add,_op_buttons.sub,_op_buttons.mul,_op_buttons.div,_sources_row,_bomb]:
			var parent:Node=control.get_parent();var holder:=Control.new();holder.custom_minimum_size=control.size;holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
			parent.add_child(holder);parent.move_child(holder,control.get_index())
			_p30_coop_controls.append({"node":control,"parent":parent,"holder":holder,"size":control.size,"min":control.custom_minimum_size,"scale":control.scale})
			control.reparent(_p28_layer,true)
	var area:Rect2=battlefield_rect(_p28_layer).grow(-30)
	if area==_p30_coop_key:return
	_p30_coop_key=area
	var scale:float=minf(1.0,area.size.x/1820.0)
	var clone_index:=0
	for state:Dictionary in _p28_saved:
		var group:Control=state.node;var clone:bool=group._unit.get("character")=="flandre"
		group.custom_minimum_size=Vector2(330,306) if clone else Vector2(510,306) if not group._player else Vector2(610,254)
		group.size=group.custom_minimum_size;group.scale=Vector2.ONE*scale*(.65 if clone else 1.0)
		var point:Vector2
		if clone:
			point=Vector2(.13+.18*(clone_index%2),.40+.31*floori(clone_index/2.0));clone_index+=1
		else:point=Vector2(.74,.78 if group._player else .25)
		group.position=area.position+area.size*point-group.size*group.scale*.5
		group._layout()
	var index:int=0
	for op:String in OPS:
		var gate:Control=_p28_side_gates[op]
		gate.position=area.position+area.size*Vector2(.42,.34+index*.11)-gate.size*.5
		var main:Control=_op_buttons[op];main.scale=Vector2.ONE*scale
		main.position=area.position+area.size*Vector2(.59+index*.10,.52)-main.size*main.scale*.5
		index+=1
	_sources_row.scale=Vector2.ONE*scale
	_sources_row.position=area.position+area.size*Vector2(.52,.29)-_sources_row.size*_sources_row.scale*.5
	_bomb.scale=Vector2.ONE*scale
	_bomb.position=area.position+area.size*Vector2(.74,.95)-_bomb.size*_bomb.scale*.5
	_flandre_revision+=1

func _restore_p28_layout() -> void:
	if not _p28_fate_saved.is_empty():
		_player_row.custom_minimum_size=_p28_fate_saved.playerMin
		_op_frame_space.custom_minimum_size=_p28_fate_saved.opMin
		_queue.get_parent().custom_minimum_size=_p28_fate_saved.queueMin
		for control:Control in _queue.get_parent().get_children():control.show()
		_p28_fate_saved.clear()
		for group:Control in _unit_views.values():group.show()
		for gate:Control in _op_buttons.values():gate.show()
		_status.show()
	for state:Dictionary in _p28_saved+_p30_coop_controls:
		if is_instance_valid(state.node) and is_instance_valid(state.parent):
			state.node.reparent(state.parent,false);state.node.scale=state.scale
			if is_instance_valid(state.get("holder")):
				state.parent.move_child(state.node,state.holder.get_index());state.holder.queue_free()
			state.node.custom_minimum_size=state.min;state.node.size=state.size
	_p28_saved.clear();_p30_coop_controls.clear();_p30_coop_key=Rect2()
	if is_instance_valid(_p28_layer):_p28_layer.hide()
	if is_instance_valid(_enemy_row):_enemy_row.show()
	if is_instance_valid(_player_row):_player_row.show()
	if is_instance_valid(_op_frame_space):_op_frame_space.show()
	if is_instance_valid(_sources_row):_sources_row.show()

func get_side_operator_rects(canvas:CanvasItem)->Dictionary:
	var output:Dictionary={}
	if not coop_side_active() or not is_instance_valid(_p28_layer):return output
	var inverse:=canvas.get_global_transform_with_canvas().affine_inverse()
	for op:String in _p28_side_gates:
		var gate:Control=_p28_side_gates[op]
		var transform:=inverse*gate.get_global_transform_with_canvas()
		output[op]=Rect2(transform*Vector2.ZERO,gate.size*transform.get_scale())
	return output

func coop_operator_route(action:Dictionary,canvas:CanvasItem)->Dictionary:
	if not coop_side_active():return {}
	var source:String=str(action.get("source",""));var target:String=str(action.get("target",""));var op:String=str(action.get("op",""))
	var eligible:=false
	for unit:Dictionary in _snapshot.get("enemyUnits",[]):
		if unit.get("character")=="flandre" and unit.hands.any(func(h:Dictionary)->bool:return h.id==source):eligible=true
	if not eligible or not target.begins_with("e-"):return {}
	var hands:Dictionary=get_hand_rects(canvas);var gates:Dictionary=get_side_operator_rects(canvas)
	if not hands.has(source) or not hands.has(target) or not gates.has(op):return {}
	return {"active":true,"segments":[PackedVector2Array([hands[source].get_center(),gates[op].get_center(),hands[target].get_center()])],"transfers":[]}

func get_event_operator_rects(event:Dictionary,canvas:CanvasItem)->Dictionary:
	if event.get("kind")=="enemyOperate" and not coop_operator_route(event.get("details",{}),canvas).is_empty():return get_side_operator_rects(canvas)
	return get_operator_rects(canvas)

func set_p28_entry_active(active:bool) -> void:
	_p28_entry_active=active
	for unit:Dictionary in _snapshot.get("enemyUnits",[]):
		if unit.get("character")=="doll" and _unit_views.has(str(unit.id)):_unit_views[str(unit.id)].modulate.a=0.0 if active else 1.0

func fate_arena_rect(canvas:CanvasItem)->Rect2:
	var inverse:=canvas.get_global_transform_with_canvas().affine_inverse()
	var area:Rect2=battlefield_rect(canvas).grow(-24)
	var top:float=(inverse*_phase_time.get_global_transform_with_canvas()*Vector2(0,_phase_time.size.y)).y+14
	var bottom:float=(inverse*_bomb.get_global_transform_with_canvas()*Vector2.ZERO).y-18
	return Rect2(Vector2(area.position.x,top),Vector2(area.size.x,maxf(240,bottom-top)))

func reset_session() -> void:
	## Root calls only after a successful new/import; not on route changes.
	_seen_events.clear()
