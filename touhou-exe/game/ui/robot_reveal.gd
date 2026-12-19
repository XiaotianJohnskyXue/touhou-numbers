extends Control
## Local dialogue illustration; no battle data, input, sound, pause or route ownership.
var reduced_motion: bool = false
var elapsed: float = 0.0
var _subject: Rect2

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)

func show_reveal(subject: Rect2, reduced: bool) -> void:
	_subject = subject
	reduced_motion = reduced
	elapsed = 0.0
	visible = subject.has_area()
	set_process(visible and not reduced)
	queue_redraw()

func clear_reveal() -> void:
	visible = false
	elapsed = 0.0
	set_process(false)
	queue_redraw()

func update_subject(subject: Rect2) -> void:
	_subject = subject
	queue_redraw()

func _process(delta: float) -> void:
	elapsed = minf(1.25, elapsed + delta)
	queue_redraw()
	if elapsed >= 1.25:
		set_process(false)

func _draw() -> void:
	if not visible or not _subject.has_area():
		return
	var box := _subject.grow(-_subject.size.x * 0.10)
	var pale := Color(0.76, 0.93, 0.88, 0.78)
	var gold := Color(0.91, 0.78, 0.54, 0.74)
	# The portrait stays recognisable; only thin brackets and a quiet circuit trace.
	var corner := minf(34.0, box.size.x * 0.13)
	for point: Vector2 in [box.position, Vector2(box.end.x,box.position.y), box.end, Vector2(box.position.x,box.end.y)]:
		var direction := Vector2(1 if point.x < box.get_center().x else -1, 1 if point.y < box.get_center().y else -1)
		draw_line(point,point + Vector2(corner * direction.x,0),gold,2.0,true)
		draw_line(point,point + Vector2(0,corner * direction.y),gold,2.0,true)
	var center := box.get_center()
	for direction: float in [-1.0, 1.0]:
		var wrist := center + Vector2(box.size.x * 0.28 * direction,box.size.y * 0.20)
		var shoulder := center + Vector2(box.size.x * 0.17 * direction,-box.size.y * 0.18)
		var trace := PackedVector2Array([wrist,wrist + Vector2(0,-box.size.y * 0.17),shoulder,center + Vector2(0,-box.size.y * 0.18)])
		draw_polyline(trace,Color(pale,0.38),1.6,true)
		draw_arc(wrist,12.0,0,TAU,32,pale,1.6,true)
		draw_circle(wrist,3.0,gold)
	# Single, low-opacity scan. Reduced motion renders exactly the steady frame.
	if not reduced_motion and elapsed < 1.25:
		var y := box.position.y + box.size.y * (elapsed / 1.25)
		draw_rect(Rect2(Vector2(box.position.x,y - 7),Vector2(box.size.x,14)),Color(0.65,0.90,0.85,0.09))
		draw_line(Vector2(box.position.x,y),Vector2(box.end.x,y),Color(pale,0.72),2.0,true)
	var font := get_theme_default_font()
	var label := "人工造物"
	var point := Vector2(center.x - font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x * 0.5,box.position.y - 10)
	draw_string(font,point,label,HORIZONTAL_ALIGNMENT_LEFT,-1,22,gold)
