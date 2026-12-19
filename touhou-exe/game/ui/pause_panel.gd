extends Control
## Presentation only. Main owns pause reasons, settings navigation and cleanup.
signal action_requested(action: String)
const ACTIONS := ["resume", "restart", "practice", "spell_practice", "settings", "title"]
const LABELS := ["继续游戏", "重新开始", "返回关卡练习", "返回符卡练习", "设置", "返回标题"]
const DETAILS := ["RESUME", "RESTART", "PRACTICE", "SPELL PRACTICE", "OPTIONS", "RETURN TO TITLE"]
const GOLD := Color("f4dfad")
var _buttons: Array[Button] = []
var _title: Label
var _subtitle: Label
var _resources: Label
var _hint: Label
var _selected := 0
var _available: Array[int] = [0,1,4,5]
var _built := false
var _resolver: Callable
var _context: Dictionary = {}

func _ready() -> void:
	_build()
	hide()

func _build() -> void:
	if _built: return
	_built = true
	name = "PausePanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.015, 0.045, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(620, 0)
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)
	_title = _label("暂停", 88, GOLD)
	column.add_child(_title)
	var english := _label("P A U S E", 22, Color("bfa6ba"))
	column.add_child(english)
	_subtitle = _label("", 24, Color("d6c5d7"))
	_subtitle.custom_minimum_size.y = 40
	column.add_child(_subtitle)
	for index: int in ACTIONS.size():
		var button := Button.new()
		button.name = "Pause_" + ACTIONS[index]
		button.text = LABELS[index] + "    /    " + DETAILS[index]
		button.custom_minimum_size = Vector2(620, 60)
		button.add_theme_font_size_override("font_size", 27)
		button.add_theme_color_override("font_color", Color("d8c7d6"))
		button.add_theme_color_override("font_hover_color", GOLD)
		button.add_theme_color_override("font_focus_color", GOLD)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.18, 0.08, 0.17, 0.64) if state == "normal" else Color(0.42, 0.14, 0.23, 0.88)
			style.border_color = Color(0.74, 0.51, 0.52, 0.25) if state == "normal" else GOLD
			style.set_border_width_all(1 if state == "normal" else 2)
			style.border_width_left = 7 if state != "normal" else 1
			style.set_corner_radius_all(3)
			style.content_margin_left = 28
			style.content_margin_right = 28
			button.add_theme_stylebox_override(state, style)
		button.pressed.connect(_activate.bind(index))
		button.focus_entered.connect(func() -> void: _selected = index)
		button.mouse_entered.connect(func() -> void: button.grab_focus())
		column.add_child(button)
		_buttons.append(button)
	_resources = _label("", 23, Color("e7abb3"))
	_resources.custom_minimum_size.y = 33
	column.add_child(_resources)
	_hint = _label("↑ ↓ 选择    Enter / 单击确认    Esc 继续", 20, Color("a897ac"))
	column.add_child(_hint)
	resized.connect(queue_redraw)

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func show_pause(context: Dictionary = {}, resolver: Callable = Callable()) -> void:
	_build()
	var already_open := visible
	_context = context.duplicate()
	_available = [0,1]
	if context.get("campaign", "main") != "extra" and bool(context.get("practice", false)):
		_available.append(3 if context.get("practiceMode", "stage") == "spell" else 2)
	_available.append_array([4,5])
	for index: int in _buttons.size(): _buttons[index].visible = index in _available
	if _selected not in _available: _selected = 0
	_subtitle.text = str(context.get("subtitle", ""))
	var resources := str(context.get("difficulty", "")).to_upper()
	if context.has("lives"): resources += "    " + ("♥ × %d" % int(context.lives) if int(context.lives)>8 else "♥".repeat(maxi(0, int(context.lives))))
	if context.has("bombs"): resources += "    BOMB  " + str(context.bombs)
	_resources.text = resources
	if resolver.is_valid() and resolver != _resolver:
		_resolver = resolver
		var ui: Variant = resolver.call("font_ui")
		if ui is Font:
			var panel_theme := Theme.new()
			panel_theme.default_font = ui
			theme = panel_theme
		var title_font: Variant = resolver.call("font_chapter")
		if title_font is Font: _title.add_theme_font_override("font", title_font)
	show()
	if not already_open:
		_selected = maxi(0, ACTIONS.find(str(context.get("selected", "resume"))))
		_buttons[_selected].grab_focus()
	queue_redraw()

func close_pause() -> void:
	if not visible: return
	for button: Button in _buttons:
		if button.has_focus(): button.release_focus()
	hide()

func _activate(index: int) -> void:
	if not visible: return
	_selected = index
	action_requested.emit(ACTIONS[index])

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey: return
	# Main owns the global display shortcut, including while a modal is open.
	if event.keycode == KEY_F11: return
	# All keys stop at this modal, including key-up/echo, so GameView never also
	# toggles pause or changes its behind-the-menu selection.
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE:
		_activate(0)
	elif event.keycode in [KEY_UP, KEY_DOWN, KEY_TAB]:
		var step := -1 if event.keycode == KEY_UP or (event.keycode == KEY_TAB and event.shift_pressed) else 1
		_selected = _available[posmod(_available.find(_selected) + step, _available.size())]
		_buttons[_selected].grab_focus()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_activate(_selected)

func _draw() -> void:
	if not visible: return
	var c := size * 0.5
	# Static ritual rings keep the pause screen calm, even in full-motion mode.
	for radius: float in [374.0, 391.0]:
		draw_arc(c, radius, 0, TAU, 112, Color(0.8, 0.54, 0.57, 0.10), 2, true)
	for side: float in [-1.0, 1.0]:
		var x := c.x + side * 365.0
		draw_line(Vector2(x, c.y - 260), Vector2(x, c.y + 260), Color(0.87, 0.68, 0.53, 0.28), 2, true)

func presentation_state() -> Dictionary:
	return {"visible": visible, "selected": ACTIONS[_selected], "context": _context.duplicate(), "buttons": _available.size(), "actions": _available.map(func(i: int) -> String: return ACTIONS[i])}
