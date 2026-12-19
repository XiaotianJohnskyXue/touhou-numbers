extends Control
## Once-per-stage local presentation. Root owns the durable shown ledger and pause.
signal dismissed
const TITLES := ["光明与黑暗","冰冻与烈火","记忆与意识","刹那与永恒","境界与式神","生存与毁灭"]
const SUBTITLES := ["一束微光，亦会改变长夜", "寒热交错，数式流转", "所见与所忆，谁在倾听", "一瞬之间，永恒之内", "越过边界，循数而行", "在毁灭的尽头，寻找生存"]
const INK := Color("f7ecd5")
const GOLD := Color("d9b678")
var _active := false
var _modal_blocked := false
var _stage := 0
var _font: Font
var _background: TextureRect
var _ink: Control
var _title: Label
var _shadow: Label
var _eyebrow: Label
var _subtitle: Label
var _seal: Label
var _hint: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_background = TextureRect.new()
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.modulate = Color(0.30,0.26,0.31)
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	_ink = Control.new()
	_ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.draw.connect(_paint_ornaments)
	add_child(_ink)
	for key in ["shadow","title","eyebrow","subtitle","seal","hint"]:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(label)
		match key:
			"shadow": _shadow = label
			"title": _title = label
			"eyebrow": _eyebrow = label
			"subtitle": _subtitle = label
			"seal": _seal = label
			"hint": _hint = label
	resized.connect(_layout)
	visible = false

func show_chapter(stage: int, resolver: Callable) -> void:
	_stage = clampi(stage,0,5)
	_active = true
	visible = true
	var font: Variant = resolver.call("font_chapter") if resolver.is_valid() else null
	if not font is Font and resolver.is_valid(): font = resolver.call("font_ui")
	_font = font as Font if font is Font else null
	for label: Label in [_shadow,_title,_seal]:
		if _font != null: label.add_theme_font_override("font",_font)
	var body_font: Variant = resolver.call("font_ui")
	if body_font is Font:
		for label: Label in [_eyebrow,_subtitle,_hint]: label.add_theme_font_override("font",body_font)
	_title.text = TITLES[_stage]
	_shadow.text = _title.text
	_title.add_theme_color_override("font_color",INK)
	_title.add_theme_color_override("font_outline_color",Color("3d252d"))
	_title.add_theme_constant_override("outline_size",10)
	_shadow.add_theme_color_override("font_color",Color(0.02,0.01,0.02,0.70))
	_eyebrow.text = "东 方 凑 十 录   /   第 %s 章" % ["一","二","三","四","五","六"][_stage]
	_eyebrow.add_theme_color_override("font_color",GOLD)
	_subtitle.text = SUBTITLES[_stage]
	_subtitle.add_theme_color_override("font_color",Color("c6b8a1"))
	_seal.text = "数\n式\n异\n变"
	_seal.add_theme_color_override("font_color",Color("eec8af"))
	_hint.text = "左键单击  /  Enter  ·  启程"
	_hint.add_theme_color_override("font_color",Color("b9aaa0"))
	var asset: Variant = resolver.call(["bg_rumia","bg_cirno","bg_satori","bg_sakuya","bg_yakumo","bg_flandre"][_stage]) if resolver.is_valid() else null
	_background.texture = asset as Texture2D if asset is Texture2D else null
	_layout()
	_ink.queue_redraw()

func _layout() -> void:
	if _title == null: return
	var scale := minf(size.x/1920.0,size.y/1080.0)
	var title_size := int(132.0*scale)
	for label: Label in [_title,_shadow]:
		label.add_theme_font_size_override("font_size",title_size)
		label.position = Vector2(size.x*0.12,size.y*0.34)
		label.size = Vector2(size.x*0.76,size.y*0.24)
	_shadow.position += Vector2(8,12)*scale
	_eyebrow.position = Vector2(size.x*0.15,size.y*0.23)
	_eyebrow.size = Vector2(size.x*0.70,60*scale)
	_eyebrow.add_theme_font_size_override("font_size",int(27*scale))
	_subtitle.position = Vector2(size.x*0.17,size.y*0.61)
	_subtitle.size = Vector2(size.x*0.66,60*scale)
	_subtitle.add_theme_font_size_override("font_size",int(32*scale))
	_seal.position = Vector2(size.x*0.85,size.y*0.32)
	_seal.size = Vector2(75*scale,235*scale)
	_seal.add_theme_font_size_override("font_size",int(32*scale))
	_hint.position = Vector2(size.x*0.20,size.y*0.84)
	_hint.size = Vector2(size.x*0.60,60*scale)
	_hint.add_theme_font_size_override("font_size",int(23*scale))
	_ink.queue_redraw()

func _paint_ornaments() -> void:
	_ink.draw_rect(Rect2(Vector2.ZERO,size),Color(0.035,0.016,0.030,0.48))
	var line_y := size.y*0.58
	_ink.draw_line(Vector2(size.x*0.25,line_y),Vector2(size.x*0.75,line_y),Color(GOLD,0.70),1.5,true)
	_ink.draw_rect(Rect2(Vector2(size.x*0.85,size.y*0.32),Vector2(size.x*0.039,size.y*0.218)),Color(0.46,0.09,0.12,0.82))
	for offset: float in [0.055,0.065]:
		_ink.draw_line(Vector2(size.x*offset,size.y*0.16),Vector2(size.x*offset,size.y*0.76),Color(GOLD,0.28),1,true)

func set_modal_blocked(blocked: bool) -> void:
	_modal_blocked = blocked

func _input(event: InputEvent) -> void:
	if not _active or _modal_blocked or not is_visible_in_tree(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if event.pressed: _finish()
	elif event is InputEventKey and (event.is_action("ui_accept") or event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo: _finish()

func clear() -> void:
	_active = false
	visible = false
func _finish() -> void:
	if not _active or _modal_blocked: return
	clear()
	dismissed.emit()
