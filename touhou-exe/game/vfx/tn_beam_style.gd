class_name TnBeamStyle
extends RefCounted
## Shared vector beam style; drawing only. Points are supplied in the drawing canvas.
## Never infers an operator, legal move, hand value, or gameplay timing.

static func point_on_path(points: PackedVector2Array, fraction: float) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	var length: float = 0.0
	for index: int in points.size() - 1:
		length += points[index].distance_to(points[index + 1])
	var remaining: float = clampf(fraction, 0.0, 1.0) * length
	for index: int in points.size() - 1:
		var segment: float = points[index].distance_to(points[index + 1])
		if remaining <= segment and segment > 0.001:
			return points[index].lerp(points[index + 1], remaining / segment)
		remaining -= segment
	return points[-1]

static func paint(canvas: CanvasItem, points: PackedVector2Array, color: Color, phase: float, options: Dictionary = {}) -> void:
	if points.size() < 2:
		return
	var reduced: bool = bool(options.get("reduced", false))
	var queued: bool = bool(options.get("queued", false))
	var intensity: float = float(options.get("intensity", 1.0))
	var source_radius: float = float(options.get("sourceRadius", 28.0))
	var target_radius: float = float(options.get("targetRadius", 28.0))
	# A single supplied polyline, never a generated orthogonal elbow.
	# Queue acknowledgement is static and understated; no travelling attack pulse.
	var widths: Array = [24.0, 14.0, 7.0, 2.5] if not queued else [10.0, 5.0, 2.0]
	var alphas: Array = [0.08, 0.16, 0.32, 0.96] if not queued else [0.10, 0.19, 0.75]
	for index: int in widths.size():
		var tint: Color = color.lerp(Color.WHITE, 0.72) if index == widths.size() - 1 and not queued else color
		canvas.draw_polyline(points, Color(tint, float(alphas[index]) * intensity), float(widths[index]), true)
	# Both endpoints are present from the first rendered frame, including reduced motion.
	for index: int in ([0, points.size() - 1] if bool(options.get("endpoints", true)) else []):
		var radius: float = source_radius if index == 0 else target_radius
		var point: Vector2 = points[index]
		canvas.draw_arc(point, radius, 0, TAU, 64, Color(color, 0.13 * intensity), 12.0 if not queued else 5.0, true)
		canvas.draw_arc(point, radius, 0, TAU, 64, Color(color, 0.90 * intensity), 2.5 if not queued else 1.8, true)
		if not queued:
			canvas.draw_arc(point, radius + 6.0, 0, TAU, 64, Color(color, 0.30 * intensity), 1.3, true)
	if points.size() == 3 and bool(options.get("gate", true)):
		var gate: Vector2 = points[1]
		canvas.draw_circle(gate, 15.0, Color(color, 0.12 * intensity), true, -1, true)
		canvas.draw_arc(gate, 11.0, 0, TAU, 32, Color(color, 0.8 * intensity), 2.0, true)
	if reduced or queued:
		return
	for index: int in 3:
		var location: Vector2 = point_on_path(points, fposmod(phase + float(index) / 3.0, 1.0))
		canvas.draw_circle(location, 11.0, Color(color, 0.16 * intensity), true, -1, true)
		canvas.draw_circle(location, 5.0, Color(color, 0.62 * intensity), true, -1, true)
		canvas.draw_circle(location, 2.2, Color(Color.WHITE, 0.95 * intensity), true, -1, true)

static func paint_paths(canvas: CanvasItem, paths: Array, original: PackedVector2Array, color: Color, phase: float, options: Dictionary = {}) -> void:
	# Cache topology at geometry updates, not here. Disconnected edges cost no
	# travel distance and never create a central chord or false operator halo.
	if paths.size() <= 1:
		paint(canvas, paths[0] if not paths.is_empty() else original, color, phase, options)
		return
	var line_options := options.duplicate()
	line_options["endpoints"] = false
	line_options["gate"] = false
	line_options["reduced"] = true
	for path: PackedVector2Array in paths:
		paint(canvas, path, color, phase, line_options)
	var intensity := float(options.get("intensity", 1.0))
	var queued := bool(options.get("queued", false))
	for i: int in [0, original.size() - 1]:
		var radius := float(options.get("sourceRadius" if i == 0 else "targetRadius", 28.0))
		canvas.draw_arc(original[i], radius, 0, TAU, 48, Color(color, .13 * intensity), 5.0 if queued else 12.0, true)
		canvas.draw_arc(original[i], radius, 0, TAU, 48, Color(color, .9 * intensity), 1.8 if queued else 2.5, true)
	if original.size() == 3:
		canvas.draw_circle(original[1], 15, Color(color, .12 * intensity), true, -1, true)
		canvas.draw_arc(original[1], 11, 0, TAU, 32, Color(color, .8 * intensity), 2.0, true)
	if bool(options.get("reduced", false)) or queued: return
	for i: int in 3:
		var location := point_on_paths(paths, fposmod(phase + float(i) / 3.0, 1.0))
		canvas.draw_circle(location, 11, Color(color, .16 * intensity), true, -1, true)
		canvas.draw_circle(location, 5, Color(color, .62 * intensity), true, -1, true)
		canvas.draw_circle(location, 2.2, Color(Color.WHITE, .95 * intensity), true, -1, true)

static func point_on_paths(paths: Array, fraction: float) -> Vector2:
	var total := 0.0
	for path: PackedVector2Array in paths:
		for i: int in path.size() - 1: total += path[i].distance_to(path[i + 1])
	var remaining := clampf(fraction, 0, 1) * total
	for path: PackedVector2Array in paths:
		for i: int in path.size() - 1:
			var length := path[i].distance_to(path[i + 1])
			if remaining <= length and length > .001:
				return path[i].lerp(path[i + 1], remaining / length)
			remaining -= length
	return paths[-1][-1] if not paths.is_empty() else Vector2.ZERO
