extends Button
const STATUS=preload("res://vfx/tn_status_symbols.gd")
const SEAL_FONT = preload("res://assets/fonts/ui.otf")
## A public-state number bead. The arc is bounded numerical distance, never odds.
var value_label: Label
var title_label: Label
var target_label: Label
var status_label: Label
var _hand: Dictionary = {}
var _selected: bool = false
var _public_source: bool = false
var _number_font: Font
var _accent := Color("94dfc3")
var _base_status: String = ""
var _target_blocked: bool = false
var _source_blocked: bool = false
var _designated: bool = false
var _fog_veil: Control

func _init() -> void:
	flat = true
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for key: String in ["title", "value", "target", "status"]:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		add_child(label)
		match key:
			"title": title_label = label
			"value": value_label = label
			"target": target_label = label
			"status": status_label = label
	_fog_veil = Control.new()
	_fog_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fog_veil)
	_fog_veil.draw.connect(_draw_fog)
	move_child(value_label,0)
	move_child(_fog_veil,1) # Goal, owner and permission labels stay above the numeric veil.
	resized.connect(_layout)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func configure(diameter: float, font: Font, accent: Color) -> void:
	custom_minimum_size = Vector2(diameter, diameter)
	size = custom_minimum_size
	_number_font = font
	_accent = accent
	if font != null:
		value_label.add_theme_font_override("font", font)
	_layout()

func show_hand(hand: Dictionary, selected: bool, marks: String = "", title_override: String = "") -> void:
	_hand = hand.duplicate(true)
	_fog_veil.visible = false # P0.10 guidance overlay owns the full cloud; never cover a seal.
	_fog_veil.queue_redraw()
	_selected = selected
	_public_source = false
	var concealed: bool = bool(hand.get("hidden", false)) or hand.get("value") == null
	var sealed: bool = bool(hand.get("sealed", false))
	z_index = 1 if sealed else 0
	if sealed or _number_font != null:
		value_label.add_theme_font_override("font", SEAL_FONT if sealed else _number_font)
	else: value_label.remove_theme_font_override("font")
	title_label.text = title_override if not title_override.is_empty() else str(hand.get("label", ""))
	value_label.text = "封" if sealed else "?" if concealed else str(int(hand.get("value", 0)))
	value_label.add_theme_color_override("font_color", Color("fff1bf") if sealed else Color("f2f5ef"))
	value_label.add_theme_color_override("font_outline_color", Color("714c22") if sealed else Color("0c141c"))
	value_label.add_theme_constant_override("outline_size", 5 if sealed else 2)
	target_label.text = "" if sealed else "→ %d" % int(hand.get("goal", 0))
	status_label.text = "" if sealed else "暗 · 差距隐藏" if concealed else "差 %d" % absi(int(hand.value) - int(hand.goal))
	if not marks.is_empty() and not sealed and not concealed:
		status_label.text = marks
	if int(hand.get("goal", 0)) < 0:
		target_label.text = ""
		status_label.text = ""
	var balance: Dictionary = hand.get("marks",{})
	if not balance.is_empty() and not sealed:
		target_label.text = "妹%d  芙%d" % [int(balance.get("mokou",0)),int(balance.get("flandre",0))]
		if hand.get("illusion",false):
			status_label.text = "幻象 · 尚未平衡"
			value_label.add_theme_color_override("font_color",Color("ffbd91") if int(balance.get("mokou",0))>int(balance.get("flandre",0)) else Color("dbb5ff"))
		else: status_label.text = "真数 · 等量可封"
	_base_status = status_label.text
	set_meta("accessible_text", "%s %s → %s · %s" % [title_label.text, value_label.text, hand.get("goal", ""), status_label.text])
	queue_redraw()

func show_availability(source_blocked: bool, target_blocked: bool, designated: bool) -> void:
	_source_blocked = source_blocked
	_target_blocked = target_blocked
	_designated = designated and not bool(_hand.get("sealed", false))
	status_label.text = _base_status
	if not bool(_hand.get("sealed", false)):
		if target_blocked:
			status_label.text = ""
		elif _designated:
			status_label.text = ""
	status_label.add_theme_color_override("font_color", Color("a4f2e6") if _designated else Color("e8b3ac") if target_blocked else Color("e7e9df"))
	# Restrictions reveal permissions only, never a concealed value or distance.
	set_meta("accessible_text", "%s %s %s · %s" % [title_label.text, value_label.text, target_label.text, status_label.text])
	queue_redraw()

func show_source(source: Dictionary, selected: bool) -> void:
	_hand = source.duplicate(true)
	_fog_veil.visible = false
	_public_source = true
	_designated = false
	_target_blocked = false
	_source_blocked = false
	_selected = selected
	title_label.text = str(source.get("label", "公共借数"))
	if str(source.get("id", "")) == "one":
		title_label.text = "公共"
	value_label.text = "?" if source.get("hidden", false) or source.get("value") == null else str(int(source.value))
	target_label.text = "借数"
	status_label.text = ""
	if source.has("remainingMs"):
		var remaining: float = float(source.get("remainingMs", 0))
		target_label.text = "%.2fs" % (remaining * 9.0 / 50000.0) if remaining > 0 else "借数"
		status_label.text = ""
		var status_color := Color("e7e9df")
		if status_label.get_theme_color("font_color") != status_color: status_label.add_theme_color_override("font_color",status_color)
	set_meta("accessible_text", "%s %s · %s · %s" % [title_label.text, value_label.text, target_label.text, status_label.text])
	queue_redraw()

func _layout() -> void:
	if value_label == null:
		return
	var diameter := minf(size.x, size.y)
	var dense := diameter < 130
	for label: Label in [title_label, value_label, target_label, status_label]:
		label.size.x = size.x - 12
		label.position.x = 6
	title_label.position.y = diameter * 0.12
	title_label.size.y = diameter * 0.19
	title_label.add_theme_font_size_override("font_size", 15 if dense else 18)
	value_label.position.y = diameter * 0.27
	value_label.size.y = diameter * 0.35
	value_label.add_theme_font_size_override("font_size", 42 if dense else 52)
	target_label.position.y = diameter * 0.59
	target_label.size.y = diameter * 0.20
	target_label.add_theme_font_size_override("font_size", 18 if dense else 22)
	status_label.position.y = diameter * 0.78
	status_label.size.y = diameter * 0.14
	status_label.add_theme_font_size_override("font_size", 13 if dense else 15)
	queue_redraw()

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= minf(size.x, size.y) * 0.5

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 4.0
	var hidden: bool = bool(_hand.get("hidden", false)) or _hand.get("value") == null
	var sealed: bool = bool(_hand.get("sealed", false))
	var active_color := Color("ffd19a") if sealed or _selected or has_focus() else _accent
	draw_circle(center, radius + 4.0, Color(_accent, 0.08), true)
	draw_circle(center, radius, Color("604b31") if sealed else Color(0.035, 0.055, 0.075, 0.97), true)
	draw_circle(center, radius - 9.0, Color(_accent, 0.035), true)
	draw_arc(center, radius - 4, 0, TAU, 80, Color(_accent, 0.30), 1.5, true)
	draw_arc(center, radius, 0, TAU, 80, active_color if sealed or _selected else Color(_accent, 0.45), 3.0, true)
	if _public_source and _hand.has("remainingMs"):
		var fraction := clampf(1.0 - float(_hand.get("remainingMs", 0)) / maxf(1, float(_hand.get("periodMs", 12000))), 0, 1)
		if fraction > 0:
			draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * fraction, 80, active_color, 3.0, true)
	if sealed:
		draw_arc(center, radius - 9, 0, TAU, 80, Color("ffe9a6"), 2.5, true)
	if not hidden and not _hand.get("illusion",false) and not _public_source and int(_hand.get("goal", 0)) >= 0:
		var distance: int = absi(int(_hand.get("value", 0)) - int(_hand.get("goal", 0)))
		var near_target := minf(0.94, maxf(0.0, 1.0 - float(distance) / 8.0))
		if sealed:
			near_target = 1.0
		if near_target > 0.0:
			draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * near_target, 80, active_color, 4.0, true)
	for index: int in 8:
		var angle := float(index) * TAU / 8.0 - PI * 0.5
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(center + direction * (radius - 1), center + direction * (radius - 6), Color(_accent, 0.48), 1.0, true)
	if is_hovered() and not disabled:
		draw_arc(center, radius + 3, 0, TAU, 80, Color("ffd19a"), 1.5, true)
	if _designated:
		draw_arc(center, radius + 4, 0, TAU, 100, Color("a4f2e6"), 3.0, true)
		for sign: int in [-1, 1]:
			var tip := center + Vector2(sign * (radius + 7), 0)
			draw_polyline(PackedVector2Array([tip + Vector2(sign * 9, -7), tip, tip + Vector2(sign * 9, 7)]), Color("a4f2e6"), 2.5, true)
	elif _target_blocked and not bool(_hand.get("sealed", false)):
		if _source_blocked:STATUS.lock(self,center+Vector2(0,radius*.73),Color("e8b3ac"),.7)
		# A broken warm-red outer ring means "not a destination", not disabled.
		draw_arc(center, radius + 3, 0.25, PI - 0.25, 40, Color("b67e77"), 2.0, true)
		draw_arc(center, radius + 3, PI + 0.25, TAU - 0.25, 40, Color("b67e77"), 2.0, true)

func _draw_fog() -> void:
	# A non-interactive mist veil; underlying permissions and source hit area remain unchanged.
	var center := size * Vector2(0.5,0.46)
	var scale := minf(size.x,size.y) / 150.0
	for layer: int in range(7,0,-1):
		var alpha := 0.10 if layer>3 else 0.36
		for cloud: int in 5:
			var at := center + Vector2(cos(cloud*1.7)*20,sin(cloud*2.1)*14)*scale
			_fog_veil.draw_circle(at,(16+layer*4)*scale,Color(0.02,0.025,0.045,alpha))
	_fog_veil.draw_arc(center,31*scale,0.4,2.6,24,Color(0.29,0.35,0.43,0.25),1.4,true)
