class_name TnFxGlyph
extends Control
## Native vector feedback. Coordinates always belong to the containing FX canvas.
## No gameplay calls, random values, or input capture. ImpactLayer adds major-event feedback.

@export_enum("borrow", "operation", "seal", "bomb", "laser_aim", "laser_fire", "unconscious") var effect_kind: String = "operation"

var spec: Dictionary = {}
var age: float = 0.0
var _caption: Label

const INK := Color("e9f5ff")
const CYAN := Color("8ce1ee")
const GOLD := Color("f6d996")
const ROSE := Color("f4a8ce")
const MINT := Color("b2ead1")
const BEAM := preload("res://vfx/tn_beam_style.gd")
const PORTAL := preload("res://vfx/tn_portal_style.gd")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption = Label.new()
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_color_override("font_color", INK)
	_caption.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.08, 1.0))
	_caption.add_theme_constant_override("shadow_offset_x", 2)
	_caption.add_theme_constant_override("shadow_offset_y", 2)
	_caption.add_theme_font_size_override("font_size", 20)
	var local_font: Font = preload("res://assets/fonts/ui.otf")
	_caption.add_theme_font_override("font", local_font)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_caption)
	resized.connect(_update_caption)
	_update_caption()

func configure(value: Dictionary) -> void:
	spec = value.duplicate(true)
	effect_kind = str(spec.get("kind", effect_kind))
	age = 0.0
	if is_instance_valid(_caption):
		_update_caption()
	queue_redraw()

func update_geometry(value: Dictionary) -> void:
	# Pointer changes do not reset a persistent beam's pulse animation.
	spec = value.duplicate(true)
	effect_kind = str(spec.get("kind", effect_kind))
	if is_instance_valid(_caption):
		_update_caption()
	queue_redraw()

func _process(delta: float) -> void:
	if not bool(spec.get("reduced", false)) and (not bool(spec.get("persistent", false)) or spec.has("points")):
		age += delta
		queue_redraw()

func _update_caption() -> void:
	_caption.text = str(spec.get("caption", ""))
	# The battle notice and hand marker already show the persistent forecast.
	# Keep the targeting frame, without placing duplicate prose over cooldowns.
	_caption.visible = false # Paths / endpoint bursts carry ordinary feedback.
	var targets: Array = spec.get("targets", [])
	var anchor := Vector2(size.x * 0.5, size.y * 0.48)
	if not targets.is_empty():
		var first: Rect2 = targets[0]
		anchor = Vector2(first.get_center().x, first.end.y + 20.0)
		if effect_kind == "laser_aim":
			anchor.y = first.position.y - 86.0
		elif effect_kind == "seal":
			anchor.y = first.end.y + 53.0
	var caption_width: float = minf(520.0, maxf(180.0, size.x - 32.0))
	var points: PackedVector2Array = spec.get("points", PackedVector2Array())
	if points.size() == 3:
		# The target's lower edge often contains its cooldown. Use the operator gap instead.
		anchor = points[1] + Vector2(0, 58)
		caption_width = minf(360.0, maxf(180.0, size.x - 32.0))
	if spec.get("captionAnchor") is Vector2:
		anchor = spec.captionAnchor
		caption_width = minf(360.0, maxf(180.0, size.x - 32.0))
	_caption.position = Vector2(clampf(anchor.x - caption_width * 0.5, 16.0, maxf(16.0, size.x - caption_width - 16.0)), clampf(anchor.y, 12.0, maxf(12.0, size.y - 88.0)))
	_caption.size = Vector2(caption_width, 72.0)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _draw() -> void:
	var targets: Array = spec.get("targets", [])
	var reduced := bool(spec.get("reduced", false))
	var persistent := bool(spec.get("persistent", false))
	var duration: float = maxf(float(spec.get("duration", 0.45)), 0.01)
	var progress := clampf(age / duration, 0.0, 1.0)
	var fade := 1.0 if reduced or persistent else 1.0 - progress * 0.55
	var color := _color()
	color.a = fade
	var beam_points: PackedVector2Array = spec.get("points", PackedVector2Array())
	var has_beam: bool = effect_kind in ["borrow", "operation"] and beam_points.size() >= 2
	for target_value: Variant in targets:
		var target: Rect2 = target_value
		var frame := target.grow(12.0)
		if effect_kind == "seal":
			_draw_corners(frame, color, 24.0)
			draw_rect(frame.grow(6.0), Color(color, 0.45), false, 1.5)
			_draw_diamond(Vector2(frame.end.x, frame.position.y), 9.0, color)
		elif effect_kind == "bomb":
			_draw_corners(frame.grow(0.0 if reduced else 16.0 * progress), color, 18.0)
			_draw_diamond(Vector2(frame.position.x, frame.position.y), 8.0, color)
		elif effect_kind == "laser_aim":
			_draw_corners(frame, color, 22.0)
			for side: float in [-1.0, 1.0]:
				var marker := target.get_center() + Vector2(side * (target.size.x * 0.5 + 27.0), 0.0)
				draw_line(marker + Vector2(-6, -9), marker, color, 2.0, true)
				draw_line(marker, marker + Vector2(-6, 9), color, 2.0, true)
		elif effect_kind == "laser_fire":
			_draw_corners(frame, color, 30.0)
			if not bool(spec.get("cancelled", false)) and not reduced:
				var end_point := Vector2(target.get_center().x, target.position.y - 14.0)
				var start_point: Vector2 = spec.get("origin", end_point + Vector2(0, -180))
				# Stop outside the card. Never sweep across the other hand or fill the digits.
				draw_line(start_point, end_point, Color(color, 0.17 * fade), 18.0, true)
				draw_line(start_point, end_point, color, 3.0, true)
			elif bool(spec.get("cancelled", false)):
				var cross := frame.position + Vector2(-10, -10)
				draw_line(cross + Vector2(-7, -7), cross + Vector2(7, 7), color, 2.0, true)
				draw_line(cross + Vector2(-7, 7), cross + Vector2(7, -7), color, 2.0, true)
		elif effect_kind == "unconscious":
			_draw_corners(frame, color, 16.0)
			_draw_diamond(Vector2(frame.get_center().x, frame.position.y - 14), 10.0, color)
		elif not has_beam:
			var radius := minf(target.size.x, target.size.y) * 0.48
			draw_arc(target.get_center(), radius + 6.0, 0, TAU, 48, color, 2.8, true)
	if has_beam:
		var source: Rect2 = spec.get("sourceRect", Rect2(0, 0, 64, 64))
		var target: Rect2 = targets[0] if not targets.is_empty() else Rect2(0, 0, 32, 32)
		if not bool(spec.get("portalRoute",false)) or not spec.get("paths",[]).is_empty():
			BEAM.paint_paths(self, spec.get("paths", []), beam_points, color, age * 0.85 if persistent else progress, {
				"reduced":reduced, "queued":bool(spec.get("queued", false)), "intensity":fade,
				"sourceRadius":minf(source.size.x, source.size.y) * 0.46,
				"targetRadius":minf(target.size.x, target.size.y) * 0.46})
		PORTAL.paint(self,spec.get("transfers",[]),age,persistent,reduced,bool(spec.get("queued",false)),fade)
	# Koishi's three-point path is owned by ImpactLayer for its full 1.10 s hold.
	# This glyph supplies only the target mark/caption, never a second connection.

func _color() -> Color:
	if bool(spec.get("queued", false)):
		return GOLD
	match effect_kind:
		"seal", "bomb": return GOLD
		"laser_aim", "laser_fire": return ROSE
		"unconscious": return MINT
		_: return CYAN

func _draw_corners(rect: Rect2, color: Color, length: float) -> void:
	var corner_length := minf(length, minf(rect.size.x, rect.size.y) * 0.28)
	for horizontal: int in [0, 1]:
		for vertical: int in [0, 1]:
			var point := rect.position + Vector2(rect.size.x * horizontal, rect.size.y * vertical)
			var dx := corner_length if horizontal == 0 else -corner_length
			var dy := corner_length if vertical == 0 else -corner_length
			draw_polyline(PackedVector2Array([point + Vector2(dx, 0), point, point + Vector2(0, dy)]), color, 2.5, true)

func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	draw_polyline(PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0), center + Vector2(0, -radius)]), color, 2.0, true)
