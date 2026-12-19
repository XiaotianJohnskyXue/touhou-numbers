extends HBoxContainer
## A standalone continuation page after the completed main story.
signal navigation_requested(route: String, options: Dictionary)
var menu_buttons: Array[Button] = []

func configure(snapshot: Dictionary, resolver: Callable) -> void:
	name = "MainEndingInvitation"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 70)
	var portrait := TextureRect.new()
	portrait.name = "EndingReimu"
	portrait.custom_minimum_size = Vector2(520, 650)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if resolver.is_valid(): portrait.texture = resolver.call("portrait_reimu_neutral") as Texture2D
	add_child(portrait)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 990
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 24)
	add_child(column)
	column.add_child(_label("MAIN STORY COMPLETE", 25, Color("b7abb2")))
	var heading := _label("正篇完", 100, Color("f1d8aa"))
	heading.add_theme_color_override("font_outline_color", Color("673f45"))
	heading.add_theme_constant_override("outline_size", 5)
	column.add_child(heading)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.045, 0.08, 0.92)
	style.border_color = Color("bf9e76")
	style.set_border_width_all(1)
	style.border_width_left = 5
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	panel.add_theme_stylebox_override("panel", style)
	column.add_child(panel)
	var message := _label("六关旅程，告一段落。\n\n这一次的数式，留在成绩里。", 33, Color("f1e8d9"))
	message.name = "MainEndingMessage"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(message)
	column.add_child(_label("正篇 SCORE  %09d" % int(snapshot.get("score", {}).get("total", 0)), 25, Color("c7b49c")))
	_add_button(column, "查看正篇成绩", "result", {"intent":"ending_results"})
	_add_button(column, "返回标题", "title", {"intent":"ending_title"})

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _add_button(parent: Control, text: String, route: String, options: Dictionary) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 65
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(func() -> void: navigation_requested.emit(route, options))
	parent.add_child(button)
	menu_buttons.append(button)
