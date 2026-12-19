extends Control
## Original code-drawn paper, vermilion wash and numerical shrine rings.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("f3e7d1"))
	for band: int in 80:
		var t := float(band) / 79.0
		var color := Color("ecd9bf").lerp(Color("a53735"), t * t * 0.72)
		draw_rect(Rect2(0, h * t, w, h / 79.0 + 1), color)
	# Soft radial ink washes, drawn from outside inward.
	for ring: int in range(28, 0, -1):
		draw_circle(Vector2(w * 0.42, h * 0.51), float(ring) * h * 0.021, Color(0.69, 0.13, 0.12, 0.007))
	draw_circle(Vector2(w * 0.43, h * 0.48), h * 0.34, Color(0.97, 0.88, 0.72, 0.25))
	for radius: float in [0.33, 0.36, 0.41]:
		draw_arc(Vector2(w * 0.43, h * 0.48), h * radius, -PI * 0.8, PI * 0.85, 150, Color(0.66, 0.23, 0.18, 0.22), 2.0, true)
	for i: int in 40:
		var angle := float(i) * TAU / 40.0
		var direction := Vector2(cos(angle), sin(angle))
		var center := Vector2(w * 0.43, h * 0.48)
		draw_line(center + direction * h * 0.35, center + direction * h * (0.365 if i % 5 else 0.385), Color(0.58,0.20,0.16,0.25), 2, true)
	# Deterministic paper grain and drifting slips; no imported reference pixels.
	for i: int in 210:
		var x := fposmod(float(i * 337), w)
		var y := fposmod(float(i * 157), h)
		draw_circle(Vector2(x,y), 0.7 + float(i % 3) * 0.4, Color(0.31,0.16,0.12,0.07))
	for i: int in 9:
		var x := w * (0.12 + float(i) * 0.085)
		var y := h * (0.10 + float((i * 3) % 8) * 0.10)
		var a := Vector2(x, y)
		var points := PackedVector2Array([a, a + Vector2(10, -5), a + Vector2(39, 73), a + Vector2(25, 79)])
		draw_colored_polygon(points, Color(0.92,0.83,0.68,0.42))
	draw_line(Vector2(w * 0.67, h * 0.16), Vector2(w * 0.67, h * 0.90), Color(0.39,0.16,0.13,0.18), 1.0, true)
