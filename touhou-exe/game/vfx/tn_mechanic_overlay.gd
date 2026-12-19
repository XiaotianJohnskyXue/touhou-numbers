extends Control
## Static position-only public spell guidance. No values, clocks or service access.
## Links name known positions; relay arrows do NOT predict its future written hand.

const SWAP := Color(0.77, 0.57, 0.94, 0.68)
const RELAY := Color(0.94, 0.77, 0.40, 0.70)
const SHIELD := Color(0.51, 0.86, 0.84, 0.68)
const ECHO := Color(0.77, 0.68, 0.85, 0.58)
var _paths: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _rects: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = false
	set_process(false)

func show_spell(spell: Dictionary, hand_rects: Dictionary) -> void:
	clear_marks()
	for id: Variant in hand_rects:
		if hand_rects[id] is Rect2 and hand_rects[id].has_area():
			_rects[str(id)] = hand_rects[id]
	var seen: Dictionary = {}
	for raw: Variant in spell.get("links", []):
		if not raw is Dictionary:
			continue
		var kind := str(raw.get("kind", ""))
		var source := str(raw.get("from", ""))
		var target := str(raw.get("to", ""))
		if kind not in ["swap", "relay"] or source == target or not _rects.has(source) or not _rects.has(target):
			continue
		# Current public links only join enemy slots / public one, never own hands.
		if not target.begins_with("e-") or not (source.begins_with("e-") or source == "one"):
			continue
		var key := kind + ":" + source + ":" + target
		if seen.has(key):
			continue
		seen[key] = true
		_paths.append(_path(kind, source, target, _paths.size()))
	var shields: Dictionary = {}
	var echoes: Dictionary = {}
	for id: Variant in spell.get("immuneHands", []):
		shields[str(id)] = true
	for mark: Variant in spell.get("mechanicMarks", []):
		if not mark is Dictionary:
			continue
		var id := str(mark.get("handId", ""))
		if str(mark.get("kind", "")) == "shield":
			shields[id] = true
		elif str(mark.get("kind", "")) == "echo" and id in spell.get("blockedSources", []):
			echoes[id] = true
	for kind: String in ["shield", "echo"]:
		var ids: Dictionary = shields if kind == "shield" else echoes
		for id: String in ids:
			if id.begins_with("e-") and _rects.has(id):
				var rect: Rect2 = _rects[id]
				_rings.append({"kind":kind, "handId":id, "center":rect.get_center(), "radius":minf(rect.size.x, rect.size.y) * 0.5 + 7.0})
	queue_redraw()

func _path(kind: String, source: String, target: String, lane: int) -> Dictionary:
	var source_rect: Rect2 = _rects[source]
	var target_rect: Rect2 = _rects[target]
	var start := Vector2(source_rect.get_center().x, source_rect.position.y - 9.0)
	var end := Vector2(target_rect.get_center().x, target_rect.position.y - 9.0)
	var top := minf(start.y, end.y)
	for id: String in _rects:
		if id.begins_with("e-"):
			top = minf(top, _rects[id].position.y - 9.0)
	# Stay above the entire enemy bead row, away from operators below the row.
	var lane_y := maxf(8.0, top - 38.0 - float(lane) * 12.0)
	var p1 := Vector2(start.x, lane_y)
	var p2 := Vector2(end.x, lane_y)
	var points := PackedVector2Array()
	for index: int in range(49):
		var t := float(index) / 48.0
		var u := 1.0 - t
		points.append(start * u*u*u + p1 * 3.0*u*u*t + p2 * 3.0*u*t*t + end * t*t*t)
	return {"kind":kind, "from":source, "to":target, "points":points, "arrows":2 if kind == "swap" else 1}

func _draw() -> void:
	for path: Dictionary in _paths:
		var points: PackedVector2Array = path.points
		var color := SWAP if str(path.kind) == "swap" else RELAY
		for index: int in range(points.size()-1):
			if str(path.kind) == "swap" and index % 4 >= 2:
				continue
			if _segment_clear(points[index], points[index+1]):
				draw_line(points[index], points[index+1], color, 1.8, true)
		_arrow(points[-2], points[-1], color)
		if str(path.kind) == "swap":
			_arrow(points[1], points[0], color)
	for ring: Dictionary in _rings:
		var center: Vector2 = ring.center
		var radius: float = ring.radius
		if str(ring.kind) == "shield":
			# Faceted double shield; no filled disk over the number.
			var polygon := PackedVector2Array()
			for index: int in range(9):
				polygon.append(center + Vector2.from_angle(float(index) * TAU / 8.0 + PI/8.0) * (radius+4.0))
			draw_polyline(polygon, SHIELD, 2.0, true)
			draw_arc(center, radius, -PI*0.85, -PI*0.15, 32, SHIELD, 1.0, true)
		else:
			for index: int in range(12):
				var angle := float(index) * TAU/12.0
				draw_arc(center, radius, angle, angle + TAU/22.0, 8, ECHO, 2.0, true)

func _segment_clear(a: Vector2, b: Vector2) -> bool:
	# Conservative rectangles prevent decorative links crossing any number content.
	for rect: Rect2 in _rects.values():
		var protected := rect.grow(2.0)
		if protected.has_point(a) or protected.has_point(b) or protected.has_point((a+b)*0.5):
			return false
	return true

func _arrow(previous: Vector2, tip: Vector2, color: Color) -> void:
	var direction := (tip - previous).normalized()
	var normal := direction.orthogonal()
	var left := tip - direction * 9.0 + normal * 4.0
	var right := tip - direction * 9.0 - normal * 4.0
	if _segment_clear(left, tip) and _segment_clear(right, tip):
		draw_polyline(PackedVector2Array([left, tip, right]), color, 2.0, true)

func clear_marks() -> void:
	_paths.clear()
	_rings.clear()
	_rects.clear()
	queue_redraw()

func debug_visual_state() -> Dictionary:
	# Geometry, stable IDs and shape kind only; no numbers or future results.
	return {"paths":_paths.duplicate(true), "rings":_rings.duplicate(true), "static":true, "mouseIgnore":mouse_filter == Control.MOUSE_FILTER_IGNORE}
