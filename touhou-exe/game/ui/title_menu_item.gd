extends Button
## A light text menu item. The hit rectangle stays fixed while the ink slides.
var _name_label: Label
var _detail_label: Label
var _slide: float = 0.0
var _tween: Tween
var _reduced: bool = false
var detail_column:float=310.0
const ENGLISH_SIZE=38
const CHINESE_SIZE=28

func configure(caption: String, detail: String, reduced: bool) -> void:
	_reduced = reduced
	custom_minimum_size = Vector2(490, 65)
	flat = true
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_name_label = Label.new()
	_name_label.text = caption
	_name_label.add_theme_font_size_override("font_size", ENGLISH_SIZE)
	_detail_label = Label.new()
	_detail_label.text = detail
	_detail_label.add_theme_font_size_override("font_size", CHINESE_SIZE)
	for label: Label in [_name_label, _detail_label]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_shadow_color", Color(1.0,0.94,0.84,0.7))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 2)
		add_child(label)
	mouse_entered.connect(_highlight)
	mouse_exited.connect(_highlight)
	focus_entered.connect(_highlight)
	focus_exited.connect(_highlight)
	resized.connect(_layout)
	_layout()

func _highlight() -> void:
	var next := 18.0 if (is_hovered() or has_focus()) and not disabled else 0.0
	if _tween != null:
		_tween.kill()
	if _reduced:
		_set_slide(next)
	else:
		_tween = create_tween()
		_tween.tween_method(_set_slide, _slide, next, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _set_slide(value: float) -> void:
	_slide = value
	_layout()
	queue_redraw()

func _layout() -> void:
	if _name_label == null:
		return
	_name_label.position = Vector2(30 + _slide, 0)
	_detail_label.position = Vector2(detail_column + _slide, 10)
	var active := not disabled and (has_focus() or is_hovered())
	_name_label.add_theme_color_override("font_color", Color("9b251f") if active else Color("57332b"))
	_detail_label.add_theme_color_override("font_color", Color("9b251f") if active else Color("76554a"))
	_name_label.modulate.a = 0.35 if disabled else 1.0
	_detail_label.modulate.a = 0.35 if disabled else 0.85

func _draw() -> void:
	_layout()
	if disabled or not (has_focus() or is_hovered()):
		return
	draw_colored_polygon(PackedVector2Array([Vector2(0,9),Vector2(size.x - 20,9),Vector2(size.x,55),Vector2(18,55)]),Color(0.63,0.13,0.10,0.07))
	draw_line(Vector2(18,57), Vector2(size.x - 22,57), Color(0.59,0.14,0.10,0.4), 1.0, true)
	var center := Vector2(11,32)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-7),center+Vector2(7,0),center+Vector2(0,7),center+Vector2(-7,0)]),Color("9b251f"))
