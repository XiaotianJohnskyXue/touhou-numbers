extends Control
## Deterministic teaching board; never changes the battle service.
signal completed(skipped: bool)
signal step_changed(step: int)
const ORB = preload("res://ui/hand_orb.gd")
const TITLES := ["借来一个数字", "反过来，也能出手", "除法：大数除小数", "改变方向，改变落点", "不能整除，就不能出手", "恰好到十，就能封存", "冷却时，先留下一式", "BOMB，退敌并封存一手"]
const TASKS := [
	"敌方的 8 → ＋ → 灵梦的 1。只有落点改变：1 ＋ 8 ＝ 9。",
	"下方灵梦的 2 → − → 敌方的 18。减法永远大减小：18 − 2 ＝ 16。",
	"敌方的 18 → ÷ → 灵梦的 2。除法永远大除小：18 ÷ 2 ＝ 9。",
	"反过来：灵梦的 2 → ÷ → 敌方的 18。仍是 18 ÷ 2 ＝ 9。",
	"先试敌方 7 ÷ 灵梦 2：不能整除，不会执行。两数中有 0 也不能做除法。",
	"常亮的公共 1 → ＋ → 灵梦的 9。9 ＋ 1 ＝ 10。",
	"灵梦正在冷却。先拖出 2 ＋ 3，让唯一暂存槽保留这一步。",
	"点击 BOMB：敌方都回到起点；灵梦随机一只未封存手直接完成。这里演示封存左手。"
]
const EXPECTED_OP := ["add", "sub", "div", "div", "div", "add", "add", ""]
const EXPECTED_ORIGIN := ["enemy", "player", "enemy", "player", "enemy", "enemy", "enemy", ""]
const COOLDOWN := 2.16
var _active := false
var _modal_blocked := false
var _step := 0
var _solved := false
var _origin := ""
var _selected_op := ""
var _dragging := false
var _candidate := ""
var _press_at := Vector2.ZERO
var _suppress_click_until := 0
var _queued := false
var _cooldown := 0.0
var _pointer_world := Vector2.ZERO
var _previous_pointer := Vector2.ZERO
var _source_value := 8
var _target_value := 1
var _invalid_seen := false
var _font: Font
var _title: Label
var _task: Label
var _status: Label
var _progress: Label
var _source: Button
var _target: Button
var _other: Button
var _operators: Dictionary = {}
var _next: Button
var _skip: Button
var _bomb: Button
var _retry: Button
var _board: Control
var _line: Line2D
var _bar: ProgressBar

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var base := ColorRect.new()
	base.color = Color("0d1721")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_title = _label(54, Color("f0d29a"))
	_task = _label(27, Color("cbd7d6"))
	_task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_progress = _label(21, Color("8fa3b3"))
	_status = _label(27, Color("ade3d3"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_board = Control.new()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	_line = Line2D.new()
	_line.width = 5
	_line.default_color = Color(0.6,0.94,1.0,0.7)
	_board.add_child(_line)
	for id: String in ["enemy", "player", "other"]:
		var orb = ORB.new()
		orb.configure(154, null, Color("a8d8d1"))
		_board.add_child(orb)
		match id:
			"enemy": _source = orb
			"player": _target = orb
			"other": _other = orb
		if id != "other":
			orb.pressed.connect(_choose_hand.bind(id))
			orb.gui_input.connect(_hand_input.bind(id))
	for op: String in ["add", "sub", "mul", "div"]:
		var button := Button.new()
		button.text = {"add":"＋", "sub":"−", "mul":"×", "div":"÷"}[op]
		button.add_theme_font_size_override("font_size", 38)
		button.pressed.connect(_choose_op.bind(op))
		_board.add_child(button)
		_operators[op] = button
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.add_child(_bar)
	_bomb = _button("BOMB  3 / 3", _use_bomb)
	_board.add_child(_bomb)
	_retry = _button("换成 6，再试一次 ÷", func() -> void:
		_source_value = 6
		_retry.visible = false
		_status.text = "6 ÷ 2 能整除。再从上方出发，经过 ÷，落到下方。"
		_refresh())
	_board.add_child(_retry)
	_next = _button("下一步", _advance)
	add_child(_next)
	_skip = _button("Ctrl  /  跳过教学", func() -> void: _finish(true))
	add_child(_skip)
	resized.connect(_layout)
	visible = false

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size",24)
	button.pressed.connect(callback)
	return button

func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label

func show_lesson(step: int, resolver: Callable) -> void:
	_active = true
	visible = true
	_step = clampi(step, 0, 7)
	var resource: Variant = resolver.call("ui_theme") if resolver.is_valid() else null
	if resource is Theme: theme = resource
	resource = resolver.call("font_numbers") if resolver.is_valid() else null
	_font = resource as Font if resource is Font else null
	for orb in [_source, _target, _other]: orb.configure(154, _font, Color("a8d8d1"))
	_reset_step()
	_layout()

func _reset_step() -> void:
	_solved = false
	_suppress_click_until = 0
	_clear_input()
	_queued = false
	_cooldown = 0.0
	_invalid_seen = false
	_source_value = [8,18,18,18,7,1,3,10][_step]
	_target_value = [1,2,2,2,2,9,2,6][_step]
	_title.text = TITLES[_step]
	_task.text = TASKS[_step]
	_progress.text = "EASY 操作入门   /   %d · 8    练习棋盘，不消耗正式生命或 BOMB" % (_step+1)
	_status.text = "也可依次点击：来源 → 算符 → 对侧落点。来源不变，落点改变。" if _step<6 else "暂存最多一式，新式会替换旧式。" if _step==6 else "冷却中也能用BOMB，不消耗或重置自机读条。符卡中用BOMB会失去该卡奖励。"
	_next.disabled = true
	_next.text = "进入正篇" if _step==7 else "下一步"
	_bomb.text = "BOMB  3 / 3"
	_bomb.disabled = false
	_bomb.visible = _step==7
	_retry.visible = false
	_target.visible = true
	_other.visible = _step==7
	_bar.visible = _step==6
	_bar.value = 0
	for op: String in _operators: _operators[op].visible = _step!=7
	_refresh()

func _refresh() -> void:
	_source.show_hand({"id":"tutorial-enemy", "label":"敌方已封存" if _step==7 and not _solved else "敌方", "value":_source_value, "goal":10, "hidden":false, "sealed":_step==7 and not _solved}, _origin=="enemy")
	if _step==5: _source.show_source({"id":"one","label":"公共1 · 常亮","value":1,"hidden":false},_origin=="enemy")
	_target.show_hand({"id":"tutorial-player", "label":"灵梦 · 左手" if _step==7 else "灵梦", "value":_target_value, "goal":10, "hidden":false, "sealed":_step in [5,7] and _solved}, _origin=="player")
	_other.show_hand({"id":"tutorial-other", "label":"敌方未封存", "value":3 if _step==7 and _solved else 6, "goal":10, "hidden":false, "sealed":false}, false)
	for op: String in _operators: _operators[op].modulate = Color("f0d29a") if op==_selected_op else Color.WHITE
	_source.disabled = _step==7 or _solved or _queued
	_target.disabled = _solved or _queued
	_draw_line()

func _choose_hand(id: String) -> void:
	if not _active or _modal_blocked or _solved or _queued or _step==7 or Time.get_ticks_msec()<_suppress_click_until: return
	if _origin.is_empty() or _selected_op.is_empty() or _origin==id:
		_origin = id
		_refresh()
	else: _operate(id)

func _choose_op(op: String) -> void:
	if not _active or _modal_blocked or _solved or _queued: return
	_selected_op = op
	_refresh()

func _operate(destination: String) -> void:
	if not _active or _modal_blocked or _solved or _queued or _step==7: return
	if _origin.is_empty() or _selected_op.is_empty() or destination==_origin: return
	if _origin!=EXPECTED_ORIGIN[_step]:
		_status.text = "本步请从%s出发；方向只决定改哪边，不决定谁减谁、谁除谁。" % ("灵梦" if EXPECTED_ORIGIN[_step]=="player" else "敌方 / 公共1")
		return
	if _selected_op!=EXPECTED_OP[_step]:
		_status.text = "本步请试 %s。实战中四则是常态操作，符卡另有限制。" % {"add":"＋", "sub":"−", "div":"÷"}[EXPECTED_OP[_step]]
		return
	var high := maxi(_source_value, _target_value)
	var low := mini(_source_value, _target_value)
	if _selected_op=="div" and (low==0 or high%low!=0):
		_status.text = "不能整除：7 ÷ 2 不是整数。数字不变，也不消耗操作。" if low!=0 else "除数不能为0，本式不执行。"
		_invalid_seen = true
		_retry.visible = _step==4
		_clear_input()
		_refresh()
		return
	if _step==6:
		_queued = true
		_cooldown = COOLDOWN
		_status.text = "暂存 1 / 1：2 ＋ 3 → 5。松手收线，冷却结束自动执行。"
	else:
		var value: int = _source_value+_target_value if _selected_op=="add" else high-low if _selected_op=="sub" else high/low
		if destination=="player": _target_value = value%100
		else: _source_value = value%100
		_complete_step()
	_clear_input()
	_refresh()

func _complete_step() -> void:
	_solved = true
	_next.disabled = false
	_status.text = [
		"来源8保留，灵梦变成9。敌方 → 自机，就是改自机。",
		"灵梦2保留，敌方变成16。自机 → 敌方，就是改敌方；始终18−2。",
		"敌方18保留，灵梦变成9。无论起手大小，除法始终大数÷小数。",
		"灵梦2保留，敌方变成9。结果同样是9，方向只决定落在哪边。",
		"6÷2=3可以执行；7÷2不能整除，不能执行。两数任一为0时也不能除。",
		"达到10即封存，显示“封”。两手都封存过段；坚持到时限也能过段。",
		"暂存已自动执行。实战自机冷却2.16秒；公共1也有独立2.16秒冷却。",
		"敌手恢复2和3；灵梦左手到10，显示“封”。实战从全队未封手中随机选一只，冷却不变。耐久符仍须撑满16秒。"
	][_step]
	_refresh()

func _use_bomb() -> void:
	if not _active or _modal_blocked or _step!=7 or _solved: return
	_source_value = 2
	# A fixed left-hand example makes the random-one-hand rule observable here;
	# this teaching board never consumes the battle service's random state.
	_target_value = 10
	_bomb.text = "BOMB  2 / 3"
	_bomb.disabled = true
	_complete_step()

func _advance() -> void:
	if not _active or _modal_blocked or not _solved: return
	if _step==7:
		_finish(false)
		return
	_step += 1
	_reset_step()
	step_changed.emit(_step)
	_layout()

func _clear_input() -> void:
	_origin = ""
	_selected_op = ""
	_dragging = false
	_candidate = ""
	if _line!=null: _line.clear_points()

func clear() -> void:
	_active = false
	visible = false
	_queued = false
	_clear_input()

func _finish(skipped: bool) -> void:
	if not _active or _modal_blocked: return
	clear()
	completed.emit(skipped)

func _hand_input(event: InputEvent, id: String) -> void:
	if not _active or _modal_blocked or not is_visible_in_tree(): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and _step!=7 and not _solved and not _queued:
		_candidate = id
		var bead: Control = _source if id=="enemy" else _target
		_press_at = bead.get_global_transform()*event.position
		_previous_pointer = _press_at
		_pointer_world = _press_at

func set_modal_blocked(blocked: bool) -> void:
	if blocked and not _modal_blocked:
		_clear_input() # A gesture cannot span a modal pause; the queued lesson survives.
	_modal_blocked = blocked

func _input(event: InputEvent) -> void:
	if not _active or _modal_blocked or not is_visible_in_tree(): return
	if event is InputEventMouse:
		_previous_pointer = _pointer_world
		_pointer_world = get_canvas_transform().affine_inverse()*event.position
	if event is InputEventKey and event.keycode==KEY_CTRL:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo: _finish(true)
		return
	if not _candidate.is_empty() and event is InputEventMouseMotion:
		if not _dragging and _pointer_world.distance_to(_press_at)>=8:
			_dragging = true
			_origin = _candidate
			_selected_op = ""
		if _dragging:
			for op: String in _operators:
				if _crossed(_operators[op].get_global_rect(),_previous_pointer,_pointer_world): _selected_op = op
			_refresh()
	if not _candidate.is_empty() and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		var was_drag := _dragging
		_candidate = ""
		if was_drag:
			_suppress_click_until = Time.get_ticks_msec()+250
			var destination := "enemy" if _source.get_global_rect().has_point(_pointer_world) else "player" if _target.get_global_rect().has_point(_pointer_world) else ""
			if not destination.is_empty(): _operate(destination)
			_clear_input()
			_refresh()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not _active or _modal_blocked or not is_visible_in_tree() or not _queued: return
	_cooldown = maxf(0,_cooldown-delta)
	_bar.value = 100.0*(1.0-_cooldown/COOLDOWN)
	if _cooldown<=0:
		_queued = false
		_target_value = (_target_value+_source_value)%100
		_complete_step()

func _draw_line() -> void:
	_line.clear_points()
	if _origin.is_empty() or _step==7: return
	var origin: Button = _source if _origin=="enemy" else _target
	_line.add_point(origin.position+origin.size*.5)
	if not _selected_op.is_empty(): _line.add_point(_operators[_selected_op].position+_operators[_selected_op].size*.5)
	if _dragging: _line.add_point(_board.get_global_transform().affine_inverse()*_pointer_world)

func _layout() -> void:
	if _board==null: return
	_title.position = Vector2(size.x*.1,size.y*.075)
	_title.size = Vector2(size.x*.8,75)
	_task.position = Vector2(size.x*.15,size.y*.17)
	_task.size = Vector2(size.x*.7,92)
	_progress.position = Vector2(size.x*.08,20)
	_progress.size = Vector2(size.x*.84,40)
	_board.position = Vector2(size.x*.2,size.y*.29)
	_board.size = Vector2(size.x*.6,size.y*.45)
	_source.position = Vector2(_board.size.x*.5-77,0)
	_target.position = Vector2(_board.size.x*.5-77,_board.size.y-154)
	_other.position = Vector2(_board.size.x*.65,_board.size.y*.15)
	var index := 0
	for op: String in _operators:
		_operators[op].position = Vector2(_board.size.x*.5-260+index*135,_board.size.y*.5-32)
		_operators[op].size = Vector2(115,64)
		index += 1
	_bomb.position = Vector2(_board.size.x*.14,_board.size.y*.69)
	_bomb.size = Vector2(300,70)
	_retry.position = Vector2(_board.size.x*.71,20)
	_retry.size = Vector2(310,60)
	_bar.position = Vector2(_board.size.x*.5-150,_board.size.y-8)
	_bar.size = Vector2(300,8)
	_status.position = Vector2(size.x*.14,size.y*.77)
	_status.size = Vector2(size.x*.72,90)
	_next.position = Vector2(size.x*.6,size.y*.9)
	_next.size = Vector2(size.x*.24,62)
	_skip.position = Vector2(size.x*.16,size.y*.9)
	_skip.size = Vector2(size.x*.24,62)
	_draw_line()

func _crossed(rect: Rect2, start: Vector2, end: Vector2) -> bool:
	if rect.has_point(start) or rect.has_point(end): return true
	var corners := [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	for index: int in 4:
		if Geometry2D.segment_intersects_segment(start,end,corners[index],corners[(index+1)%4])!=null: return true
	return false
