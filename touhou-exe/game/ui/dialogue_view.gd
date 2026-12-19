class_name TnDialogueView
extends Control
## Presentation-only STORY-03 dialogue. The owner handles routing and pause reasons.

const ROBOT_REVEAL = preload("res://ui/robot_reveal.gd")
const PORTRAIT_STATES = preload("res://ui/portrait_states.gd")

signal scene_finished(scene_id: String)
signal music_requested(asset_id: String)

var _scene: Dictionary = {}
var _actors: Dictionary = {}
var _lines: Array = []
var _resolver: Callable
var _line_index: int = -1
var _active: bool = false
var _finished: bool = true
var _modal_blocked: bool = false
var _fast_forward_elapsed: float = 0.0
const FAST_FORWARD_INTERVAL := 0.12
var _skippable: bool = false
var _built: bool = false
var _missing_reported: Dictionary = {}
var _music_id: String = ""
var _presentation: Dictionary = {}
var _reveal: Control

var _background: TextureRect
var _shade: ColorRect
var _chapter: Label
var _title: Label
var _progress: Label
var _speech_panel: PanelContainer
var _portraits: Array[TextureRect] = []
var _portrait_names: Array[Label] = []
var _slot_actors: Array[String] = ["", ""]
var _slot_assets: Array[String] = ["", ""]
var _reveal_slot: int = 0
var portrait_metrics := {"slotUpdates":0,"textureChanges":0}
var _speaker_id: String = ""
var _narration: bool = false
var _speaker: Label
var _expression: Label
var _text: RichTextLabel
var _next: Button
var _skip: Button


func _ready() -> void:
	_ensure_ui()
	visible = _active


func play_scene(scene: Dictionary, actors: Dictionary, resolver: Callable, presentation: Dictionary = {}) -> void:
	_ensure_ui()
	_presentation = presentation.duplicate(true)
	_reveal.clear_reveal()
	_scene = scene.duplicate(true)
	_actors = actors.duplicate(true)
	_resolver = resolver
	if _resolver.is_valid():
		var supplied_theme: Variant = _resolver.call("ui_theme")
		if supplied_theme is Theme:
			theme = (supplied_theme as Theme).duplicate() as Theme
		var supplied_font: Variant = _resolver.call("font_ui")
		if supplied_font is Font:
			if theme == null:
				theme = Theme.new()
			theme.default_font = supplied_font as Font
	_lines = []
	var raw_lines: Variant = _scene.get("lines", [])
	if raw_lines is Array:
		for line: Variant in raw_lines:
			if line is Dictionary:
				_lines.append(line.duplicate(true))
	_line_index = -1
	_fast_forward_elapsed = 0.0
	_active = true
	_finished = false
	_skippable = _scene.get("skippable", false) == true
	_music_id = ""
	_slot_actors = ["", ""]
	_slot_assets = ["", ""]
	for portrait: TextureRect in _portraits:
		portrait.texture = null
		portrait.visible = false
	visible = true
	_title.text = _string(_scene.get("title", _scene.get("id", "剧情")))
	_skip.disabled = not _skippable
	_skip.text = "跳过本段 · 长按 Ctrl 快进" if _skippable else "长按 Ctrl 快进"
	_show_background(_string(_scene.get("background", "")))
	_request_music(_string(_scene.get("music", "")))
	if _lines.is_empty():
		_finish_scene()
		return
	_advance_line()
	if is_inside_tree():
		_next.grab_focus()


func skip_scene() -> void:
	if not _active or _finished or not _skippable or _modal_blocked:
		return
	_finish_scene()


func _advance_line() -> void:
	if not _active or _finished or _modal_blocked:
		return
	_reveal.clear_reveal()
	_line_index += 1
	if _line_index >= _lines.size():
		_finish_scene()
		return
	var line: Dictionary = _lines[_line_index]
	var speaker_id: String = _string(line.get("speaker", "narrator"))
	_speaker_id = speaker_id
	_narration = speaker_id == "narrator"
	var actor: Dictionary = {}
	var actor_value: Variant = _actors.get(speaker_id, {})
	if actor_value is Dictionary:
		actor = actor_value
	_speaker.text = _speaker_name(speaker_id, actor)
	var actor_color: Color = {"reimu":Color("edb8ac"),"reimu_true":Color("edb8ac"),
		"rumia":Color("e5d38e"),"cirno":Color("a9e5ec"),"utsuho":Color("c4d59c"),
		"satori":Color("e5b2d3"),"koishi":Color("b8d6bc"),"sakuya":Color("b8cde3"),
		"eirin":Color("c6bfe5"),"chen":Color("e8c086"),"ran":Color("eed5a0"),
		"yukari":Color("d5b4e6"),"flandre":Color("edb2a9")}.get(speaker_id,Color("ddcba4"))
	_speaker.add_theme_color_override("font_color", actor_color)
	_chapter.text = _title.text
	_chapter.visible = false
	_text.text = _string(line.get("text", ""))
	_text.scroll_to_line(0)
	var reactions: Dictionary = line.get("portraits",{}) if line.get("portraits",{}) is Dictionary else {}
	var portrait_id: String = _safe_portrait(_string(reactions.get(speaker_id,line.get("portrait", ""))),speaker_id)
	_show_portrait(portrait_id, speaker_id, reactions, _string(line.get("listener","")))
	_expression.text = _expression_name(portrait_id)
	_progress.text = "%d / %d" % [_line_index + 1, _lines.size()]
	_next.text = "结束本段  Enter" if _line_index == _lines.size() - 1 else "下一句  Enter"
	# Optional line-level background/music retain the same stable resource IDs.
	if line.has("background"):
		_show_background(_string(line.get("background")))
	if line.has("music"):
		_request_music(_string(line.get("music")))
	_present_line_cues(line)


func _present_line_cues(line: Dictionary) -> void:
	# STORY-03: never at scene entry, never before the complete reveal sentence.
	if _scene.get("id","") != "stage6_clear" or _line_index != 2 or line.get("speaker","") != "flandre" or line.get("text","") != "你是机器人呀。":
		return
	var directions: Dictionary = _presentation.get("directions",{})
	if directions.get("sceneId","") != "stage6_clear":
		return
	for direction: Dictionary in directions.get("lines",[]):
		if int(direction.get("line",0)) != _line_index + 1:
			continue
		for cue: Dictionary in direction.get("optionalCues",[]):
			if cue.get("assetId","") == "fx_robot_reveal" and cue.get("when","") == "line_text_completed":
				var subject: int = _slot_actors.find("reimu")
				if subject >= 0 and _portraits[subject].texture != null:
					# Reveal only on Flandre's completed disclosure, never at scene entry.
					var robot_texture := _texture_for("portrait_robot_reimu_neutral")
					if robot_texture != null:
						_portraits[subject].texture = robot_texture
						_slot_assets[subject] = "portrait_robot_reimu_neutral"
					_reveal_slot = subject
					_reveal.show_reveal(_portraits[subject].get_rect(),bool(_presentation.get("reduced_motion",false)))


func _finish_scene() -> void:
	if _finished:
		return
	_finished = true
	_active = false
	_reveal.clear_reveal()
	visible = false
	var scene_id: String = _string(_scene.get("id", ""))
	# State is finalized before emission: a synchronous listener may start a new scene.
	scene_finished.emit(scene_id)


func set_modal_blocked(blocked:bool)->void:
	_modal_blocked=blocked
	if not _built:return
	_next.disabled=blocked
	_skip.disabled=blocked or not _skippable
	_reveal.set_process(not blocked)

func has_current_scene()->bool:
	return _active and not _finished

func cancel_scene() -> void:
	_active = false
	_finished = true
	_fast_forward_elapsed = 0.0
	if is_instance_valid(_reveal): _reveal.clear_reveal()
	hide()

func _process(delta: float) -> void:
	if not has_current_scene() or _modal_blocked or not is_visible_in_tree() or not Input.is_key_pressed(KEY_CTRL):
		_fast_forward_elapsed = 0.0
		return
	_fast_forward_elapsed += minf(delta, FAST_FORWARD_INTERVAL)
	if _fast_forward_elapsed >= FAST_FORWARD_INTERVAL:
		_fast_forward_elapsed = 0.0
		_advance_line()

func _input(event: InputEvent) -> void:
	if not _active or _finished or _modal_blocked or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Buttons retain their own press/release path; the rest advances exactly once.
		var pointer: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if _next.get_global_rect().has_point(pointer) or _skip.get_global_rect().has_point(pointer):
			return
		get_viewport().set_input_as_handled()
		if event.pressed: _advance_line()
		return
	if not event is InputEventKey:
		return
	if not event.is_action("ui_accept") and not event.is_action("ui_cancel"):
		return
	# Consume both edges before focused Buttons: otherwise release triggers a second line.
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_accept"):
		if get_viewport().gui_get_focus_owner() == _skip and not _skip.disabled:
			skip_scene()
		else:
			_advance_line()
	elif _skippable:
		skip_scene()


func _speaker_name(speaker_id: String, actor: Dictionary) -> String:
	# Root merges scene-specific actor display names, including the reveal boundary.
	if speaker_id == "reimu_true":
		var real_name: String = _string(actor.get("displayName", "博丽灵梦"))
		return real_name if real_name.begins_with("真正") else "真正的" + real_name
	if actor.has("displayName"):
		return _string(actor["displayName"])
	var scene_id: String = _string(_scene.get("id", ""))
	# Keep STORY-03's robot / real Reimu IDs distinct without revealing the prologue.
	if speaker_id == "reimu" and (scene_id.begins_with("extra_") or scene_id == "ending"):
		return _string(actor.get("displayNameAfterReveal", "机器人灵梦"))
	return _string(actor.get("displayName", "旁白" if speaker_id == "narrator" else speaker_id))


func _show_background(asset_id: String) -> void:
	_background.texture = _texture_for(asset_id)
	# The paused scene remains visible. Missing art never creates a solid fullscreen page.
	_background.visible = _background.texture != null


func _safe_portrait(asset_id: String, actor_id: String) -> String:
	if actor_id == "narrator" or actor_id.is_empty(): return ""
	var family := actor_id
	if actor_id == "reimu_true": family = "reimu"
	elif actor_id == "reimu":
		var scene_id := str(_scene.get("id",""))
		var disclosed := scene_id.begins_with("extra_") or scene_id == "ending" or (scene_id == "stage6_clear" and _line_index >= 3)
		family = "robot_reimu" if disclosed else "reimu"
	if not PORTRAIT_STATES.EXPRESSIONS.has(family): return asset_id
	var expression := asset_id.get_slice("_",asset_id.get_slice_count("_")-1)
	if expression not in PORTRAIT_STATES.EXPRESSIONS[family]: expression = "neutral"
	return "portrait_"+family+"_"+expression

func _set_portrait_slot(slot: int, actor_id: String, asset_id: String) -> void:
	var safe_id := _safe_portrait(asset_id,actor_id)
	portrait_metrics.slotUpdates += 1
	if _slot_assets[slot] != safe_id:
		var texture := _texture_for(safe_id)
		if _portraits[slot].texture != texture:
			_portraits[slot].texture = texture
			portrait_metrics.textureChanges += 1
		_slot_assets[slot] = safe_id
	_slot_actors[slot] = actor_id
	_portrait_names[slot].text = _speaker_name(actor_id,_actors.get(actor_id,{}))

func _show_portrait(asset_id: String, speaker_id: String, reactions: Dictionary = {}, listener_id: String = "") -> void:
	if not _narration:
		# Actor identity and texture identity are independent. A listener can react
		# on every line, and a consecutive speaker can change expression in place.
		var slot: int = _slot_actors.find(speaker_id)
		if slot < 0: slot = _side_for(speaker_id)
		if listener_id.is_empty():
			for actor_id: String in reactions:
				if actor_id != speaker_id and actor_id != "narrator": listener_id = actor_id; break
		if listener_id.is_empty():
			for actor_id: String in _slot_actors:
				if not actor_id.is_empty() and actor_id != speaker_id: listener_id = actor_id; break
		_set_portrait_slot(slot,speaker_id,asset_id)
		if not listener_id.is_empty() and listener_id != speaker_id:
			var previous: int = _slot_actors.find(listener_id)
			var prior_id := _slot_assets[previous] if previous >= 0 else "portrait_"+listener_id+"_neutral"
			_set_portrait_slot(1-slot,listener_id,_string(reactions.get(listener_id,prior_id)))
		else:
			_slot_actors[1-slot] = ""; _slot_assets[1-slot] = ""; _portraits[1-slot].texture = null
	for index: int in 2:
		var speaking: bool = _slot_actors[index] == speaker_id
		_portraits[index].visible = not _narration and _portraits[index].texture != null
		_portrait_names[index].visible = _portraits[index].visible and not speaking
		_portraits[index].modulate = Color.WHITE if speaking else Color(0.70, 0.72, 0.80, 0.91)
		_portraits[index].z_index = 3 if speaking else 1
		_portrait_names[index].z_index = 4 if speaking else 2
		_portrait_names[index].modulate = Color.WHITE if speaking else Color(0.76, 0.79, 0.86, 0.92)
	_layout_dialogue()


func _side_for(speaker_id: String) -> int:
	var scene_id: String = _string(_scene.get("id", ""))
	if scene_id.begins_with("extra_"):
		var actor_direction: Dictionary = _presentation.get("directions", {}).get("actorsForPlayback", {}).get(speaker_id, {})
		var slot := str(actor_direction.get("slot", ""))
		if slot.begins_with("left"):
			return 0
		if slot.begins_with("right"):
			return 1
		if speaker_id == "reimu_true":
			return 1 if scene_id in ["extra_intro", "extra_reimu_clear"] else 0
		if speaker_id == "nitori":
			return 0
	if speaker_id in ["reimu_true", "marisa"]:
		return 0
	if speaker_id == "reimu":
		return 1 if scene_id.begins_with("extra_") else 0
	return 1


func _layout_dialogue() -> void:
	if _speech_panel == null:
		return
	var inset: float = clampf(size.x * 0.045, 26.0, 86.0)
	var panel_height: float = 216.0 if _narration else 266.0
	panel_height = minf(panel_height, size.y * 0.34)
	_speech_panel.position = Vector2(inset, size.y - panel_height - 24.0)
	_speech_panel.size = Vector2(maxf(200.0, size.x - inset * 2.0), panel_height)
	_chapter.position = Vector2(inset, size.y * 0.16)
	_chapter.size = Vector2(size.x - inset * 2.0, 66.0)
	var portrait_height: float = minf(760.0, _speech_panel.position.y - 16.0)
	var portrait_width: float = minf(size.x * 0.34, 540.0)
	for index: int in 2:
		var portrait: TextureRect = _portraits[index]
		if portrait.texture == null:
			continue
		var texture_size: Vector2 = portrait.texture.get_size()
		var ratio: float = minf(portrait_width / texture_size.x, portrait_height / texture_size.y)
		portrait.size = texture_size * ratio
		portrait.position.x = inset + size.x * 0.055 if index == 0 else size.x - inset - portrait.size.x - size.x * 0.055
		portrait.position.y = _speech_panel.position.y + 30.0 - portrait.size.y
		_portrait_names[index].position = Vector2(portrait.position.x, _speech_panel.position.y - 34.0)
		_portrait_names[index].size = Vector2(portrait.size.x, 30.0)
	if _reveal != null and _reveal.visible:
		_reveal.update_subject(_portraits[_reveal_slot].get_rect())


func _texture_for(asset_id: String) -> Texture2D:
	if asset_id.is_empty():
		return null
	var resource: Variant = null
	if _resolver.is_valid():
		resource = _resolver.call(asset_id)
	if resource is Texture2D:
		return resource as Texture2D
	if asset_id.begins_with("portrait_") and _resolver.is_valid():
		var neutral := PORTRAIT_STATES.neutral_for(asset_id)
		if not neutral.is_empty() and neutral != asset_id:
			var fallback:Variant = _resolver.call(neutral)
			if fallback is Texture2D:return fallback as Texture2D
	if not _missing_reported.has(asset_id):
		_missing_reported[asset_id] = true
		push_warning("TnDialogueView: missing or non-Texture2D resource: " + asset_id)
	return null


func _request_music(asset_id: String) -> void:
	if asset_id.is_empty() or asset_id == _music_id:
		return
	_music_id = asset_id
	# The audio owner resolves and type-checks AudioStream. Dialogue never plays audio.
	music_requested.emit(asset_id)


func _expression_name(portrait_id: String) -> String:
	if portrait_id.is_empty():
		return ""
	var expression_id: String = portrait_id.get_slice("_", portrait_id.get_slice_count("_") - 1)
	var names: Dictionary = {"neutral": "平静", "confident": "自信", "surprised": "惊讶", "defeated": "落败", "happy":"开心"}
	return "表情 · " + _string(names.get(expression_id, expression_id))


func _string(value: Variant) -> String:
	return "" if value == null else str(value)


func _ensure_ui() -> void:
	if _built:
		return
	_built = true
	# A transparent modal surface blocks mouse input without concealing the paused scene.
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout_dialogue)
	_background = TextureRect.new()
	_background.name = "DialogueBackground"
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A resolved scene owns its background. Blending it at 16% let the next
	# battle's backdrop show through during the previous stage's clear dialogue.
	_background.modulate = Color.WHITE
	_fill(_background)
	_shade = ColorRect.new()
	_shade.name = "DialogueAtmosphere"
	_shade.color = Color(0.035, 0.025, 0.055, 0.18)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill(_shade)
	_chapter = _label("", 38, Color("ecdfbf"))
	_chapter.name = "DialogueNarrationTitle"
	_chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter.add_theme_color_override("font_outline_color", Color("29252d"))
	_chapter.add_theme_constant_override("outline_size", 8)
	_chapter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chapter)
	for index: int in 2:
		var portrait := TextureRect.new()
		portrait.name = "DialoguePortraitLeft" if index == 0 else "DialoguePortraitRight"
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_SCALE
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(portrait)
		_portraits.append(portrait)
		var caption := _label("", 22, Color("f2deb1"))
		caption.name = "DialogueActorLeft" if index == 0 else "DialogueActorRight"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_color_override("font_outline_color", Color("151725"))
		caption.add_theme_constant_override("outline_size", 8)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(caption)
		_portrait_names.append(caption)
	_reveal = ROBOT_REVEAL.new()
	_reveal.name = "RobotReveal"
	_reveal.z_index = 5
	_fill(_reveal)
	_speech_panel = PanelContainer.new()
	_speech_panel.name = "DialogueBottomPanel"
	_speech_panel.z_index = 6
	_speech_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var speech_style := _panel(Color(0.07, 0.055, 0.07, 0.95), Color("ab9268"))
	speech_style.border_width_top = 3
	speech_style.shadow_color = Color(0, 0, 0, 0.32)
	speech_style.shadow_size = 12
	_speech_panel.add_theme_stylebox_override("panel", speech_style)
	add_child(_speech_panel)
	var speech := VBoxContainer.new()
	speech.add_theme_constant_override("separation", 8)
	_speech_panel.add_child(speech)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 24)
	speech.add_child(heading)
	_speaker = _label("", 28, Color("f5dca3"))
	_speaker.name = "DialogueSpeaker"
	_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(_speaker)
	_title = _label("", 18, Color("a7adb8"))
	_title.name = "DialogueSceneTitle"
	_title.visible = false
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.custom_minimum_size.x = 260
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_child(_title)
	_progress = _label("", 17, Color("a6b4ca"))
	heading.add_child(_progress)
	_expression = _label("", 16, Color("9cb1d3"))
	_expression.visible = false
	speech.add_child(_expression)
	_text = RichTextLabel.new()
	_text.name = "DialogueText"
	_text.bbcode_enabled = false
	_text.add_theme_font_size_override("normal_font_size", 28)
	_text.add_theme_color_override("default_color", Color("f1eee5"))
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.scroll_active = true
	_text.mouse_filter = Control.MOUSE_FILTER_STOP
	speech.add_child(_text)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	speech.add_child(footer)
	var hint := _label("左键 / Enter / Space 继续", 16, Color("a6b4ca"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hint)
	_skip = _button("跳过本段  Esc", "DialogueSkip")
	_skip.pressed.connect(skip_scene)
	footer.add_child(_skip)
	_next = _button("下一句  Enter", "DialogueNext")
	_next.pressed.connect(_advance_line)
	footer.add_child(_next)
	_layout_dialogue()


func _fill(child: Control) -> void:
	add_child(child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _label(value: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(value: String, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = value
	button.custom_minimum_size = Vector2(180, 38)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", _panel(Color("2e272e"), Color("76634f")))
	button.add_theme_stylebox_override("hover", _panel(Color("4a343a"), Color("dbc38f")))
	button.add_theme_stylebox_override("pressed", _panel(Color("35242b"), Color("c4a870")))
	button.add_theme_stylebox_override("focus", _panel(Color(0, 0, 0, 0), Color("f2d596")))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var style: StyleBox = button.get_theme_stylebox(state)
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
	button.add_theme_color_override("font_color", Color("f1f3fa"))
	return button


func _panel(fill_color: Color, border_color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill_color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style
