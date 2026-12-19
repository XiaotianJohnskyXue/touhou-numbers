extends Control
## Moves existing character controls only. No rule state, auto clock or tween.
signal completed(cancelled: bool)
var _actors: Array[Dictionary] = []
var _elapsed := 0.0
var _duration := 1.25
var _reduced := false
var _active := false
var _caption: Label
var position_updates := 0
var reparent_count := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 12
	_caption = Label.new()
	_caption.text = "式神参战"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 38)
	_caption.add_theme_color_override("font_color", Color("ffe7b4"))
	_caption.add_theme_color_override("font_shadow_color", Color("402a60"))
	_caption.add_theme_constant_override("shadow_offset_x", 2)
	_caption.add_theme_constant_override("shadow_offset_y", 3)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	hide()

func begin(groups: Array[Control], origins: Dictionary, reduced: bool) -> bool:
	if _active or groups.size() != 2: return false
	_reduced = reduced
	_duration = 0.8 if reduced else 1.25
	_elapsed = 0
	position_updates = 0
	var inverse := get_global_transform_with_canvas().affine_inverse()
	for group: Control in groups:
		var parent: Node = group.get_parent()
		var placeholder := Control.new()
		placeholder.name = "ArrivalSlot_" + group.name
		placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placeholder.custom_minimum_size = group.custom_minimum_size
		placeholder.size = group.size
		placeholder.size_flags_horizontal = group.size_flags_horizontal
		placeholder.size_flags_vertical = group.size_flags_vertical
		var index := group.get_index()
		var destination := inverse * group.get_global_transform_with_canvas() * Vector2.ZERO
		var bead_local := Vector2.ZERO
		for bead: Control in group.beads.values(): bead_local += bead.position + bead.size * 0.5
		bead_local /= maxf(1, group.beads.size())
		var start: Vector2 = origins.get(group.get_instance_id(), destination + bead_local) - bead_local
		var original_size := group.size
		parent.add_child(placeholder)
		parent.move_child(placeholder, index)
		var actor := {"node": group, "parent": parent, "slot": placeholder, "from": start, "to": destination,
			"scale": group.scale, "modulate": group.modulate, "size": original_size}
		group.reparent(self, false)
		group.size = original_size
		group.position = start
		_actors.append(actor)
		reparent_count += 1
	_active = true
	# GameView's fixed feedback slot names the arrival; do not cover the moving
	# characters with a second floating caption.
	_caption.hide()
	show()
	return true

func advance(delta: float) -> bool:
	if not _active or delta <= 0: return false
	_elapsed = minf(_duration, _elapsed + delta)
	var t := clampf(_elapsed / _duration, 0, 1)
	for index: int in _actors.size():
		var actor: Dictionary = _actors[index]
		# Ran leads by a fraction of a second. They cross the same horizontal
		# span at different heights instead of stacking both pairs of beads.
		var local_t := clampf((t - 0.18 * index) / 0.82, 0, 1)
		var ease := local_t * local_t * (3 - 2 * local_t)
		var group: Control = actor.node
		var point: Vector2 = Vector2(actor.from).lerp(actor.to, ease)
		if not _reduced: point.y -= sin(local_t * PI) * 36.0
		group.position = point
	_caption.modulate.a = minf(1, (1 - t) * 5)
	position_updates += 1
	if t >= 1: _finish(false)
	return true

func refresh_destinations() -> void:
	if not _active: return
	var inverse := get_global_transform_with_canvas().affine_inverse()
	for actor: Dictionary in _actors:
		actor.to = inverse * actor.slot.get_global_transform_with_canvas() * Vector2.ZERO

func cancel() -> void:
	if _active: _finish(true)

func _finish(cancelled: bool) -> void:
	if not _active: return
	_active = false
	for actor: Dictionary in _actors:
		var group: Control = actor.node
		var slot: Control = actor.slot
		if is_instance_valid(group) and is_instance_valid(actor.parent):
			group.reparent(actor.parent, false)
			actor.parent.move_child(group, slot.get_index())
			group.scale = actor.scale
			group.modulate = actor.modulate
			group.size = actor.size
			group.position = slot.position
			reparent_count += 1
		if is_instance_valid(slot): slot.get_parent().remove_child(slot); slot.queue_free()
	_actors.clear()
	hide()
	completed.emit(cancelled)

func state() -> Dictionary:
	var actors: Array = []
	for actor: Dictionary in _actors:
		actors.append({"nodeId": actor.node.get_instance_id(), "from": actor.from, "to": actor.to, "position": actor.node.position})
	return {"active": _active, "elapsed": _elapsed, "duration": _duration, "actors": actors, "positionUpdates": position_updates, "reparents": reparent_count}
