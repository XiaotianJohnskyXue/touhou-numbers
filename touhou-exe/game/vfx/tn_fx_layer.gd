class_name TnFxLayer
extends Control
## tn-exe-port-1 event consumer. This node has no reference to the rules service.
## finished means visual completion/cancellation only; callers must never settle again.

signal finished(event_id: String)

const INTENT_LINES=preload("res://vfx/tn_intent_lines.gd")
const GLYPH_SCRIPT := preload("res://vfx/tn_fx_glyph.gd")
const ELEMENT_OVERLAY := preload("res://vfx/tn_element_overlay.gd")
const ELEMENT_BURST := preload("res://vfx/tn_element_burst.gd")
const MECHANIC_OVERLAY := preload("res://vfx/tn_mechanic_overlay.gd")
const EFFECT_IDS := {
	"borrow": "fx_borrow", "operation": "fx_operation", "seal": "fx_seal",
	"bomb": "fx_bomb", "laser_aim": "fx_laser_aim",
	"laser_fire": "fx_laser_fire", "unconscious": "fx_unconscious"
}

var _intent_lines: Control
var _resolver: Callable
var _seen: Dictionary = {}
var _active: Dictionary = {}
var _persistent: Array[Control] = []
var _drag: Control
var _release: Control
var _release_remaining: float = 0.0
var _operator_rects: Dictionary = {}
var _missing: Dictionary = {}
var _public_snapshot: Dictionary = {}
var _rects: Dictionary = {}
var _reduced: bool = false
var _mechanic_overlay: Control
var _element_overlay: Control
var _reactions: Array[Dictionary] = []
var _time_stop_unit: String = ""
var _path_router: Callable
var _operation_router: Callable

func bind_operation_router(router: Callable) -> void:
	_operation_router = router
	if is_instance_valid(_intent_lines): _intent_lines.call("bind_operation_router", router)

func bind_path_router(router: Callable) -> void:
	_path_router = router
	if is_instance_valid(_intent_lines): _intent_lines.call("bind_path_router", router)

func _route_spec(spec: Dictionary) -> void:
	if _operation_router.is_valid() and spec.has("points"):
		var action := {"source":str(spec.get("sourceId", "")), "op":str(spec.get("operatorId", "")), "target":str(spec.get("targetId", ""))}
		var route: Dictionary = _operation_router.call(action, self, bool(spec.get("liveRoute", false)))
		if bool(route.get("active", false)):
			spec["portalRoute"] = true
			spec["paths"] = route.get("segments", [])
			spec["transfers"] = route.get("transfers", [])
			var left := INF
			var center_y := 0.0
			for rect: Rect2 in _operator_rects.values():
				left = minf(left, rect.position.x); center_y = rect.get_center().y
			if is_finite(left): spec["captionAnchor"] = Vector2(maxf(196.0, left-218.0), center_y+70.0)
			return
	if _path_router.is_valid() and spec.has("points"):
		spec["paths"] = _path_router.call(spec.points, self)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = false
	_intent_lines=Control.new()
	_intent_lines.set_script(INTENT_LINES)
	add_child(_intent_lines)
	_mechanic_overlay = Control.new()
	_mechanic_overlay.set_script(MECHANIC_OVERLAY)
	add_child(_mechanic_overlay)
	_element_overlay = Control.new()
	_element_overlay.set_script(ELEMENT_OVERLAY)
	add_child(_element_overlay)

func bind_assets(resolver: Callable) -> void:
	_resolver = resolver
	_missing.clear()

func play_event(public_event: Dictionary, hand_rects: Dictionary, reduced_motion: bool, operator_rects: Dictionary = {}) -> void:
	var event_id := str(public_event.get("id", ""))
	if event_id.is_empty():
		push_warning("TnFxLayer: event without public ID ignored")
		return
	if _seen.has(event_id):
		return
	_seen[event_id] = true
	_operator_rects = _copy_rects(operator_rects)
	# Reject a raw engine event. Never read event.state, logs, seed or private timing.
	var snapshot: Dictionary = public_event.get("snapshot", {})
	if not snapshot.is_empty():
		show_snapshot(snapshot, hand_rects, reduced_motion, operator_rects)
	else:
		_rects = _copy_rects(hand_rects)
		_reduced = reduced_motion
	var details: Dictionary = public_event.get("details", {})
	var extra: bool = str(snapshot.get("run", {}).get("campaign", "main")) == "extra"
	var specs: Array[Dictionary] = []
	match str(public_event.get("kind", "")):
		"queueCancelled":
			if is_instance_valid(_intent_lines):_intent_lines.call("play_cancel",snapshot)
		"timeStopStart":
			_time_stop_unit = str(details.get("unitId", ""))
		"timeStopEnd":
			_time_stop_unit = ""
		"playerOperate", "enemyOperate":
			if details.get("legal") == false:
				finished.emit(event_id)
				return
			_clear_release_feedback()
			var operation := _target_spec("operation", str(details.get("target", "")), _operation_caption(details))
			_add_path(operation, str(details.get("source", "")), str(details.get("op", "")))
			# Deferred survival beams were already drawn while cuttable; do not replay.
			var deferred_line: bool=bool(details.get("deferred",false)) or details.has("pendingId") or details.has("lineId")
			# Impact's time-stop foreground owns this one actual path and large formula.
			# Keep seal feedback below, but never draw a duplicate path/caption.
			if not deferred_line and (_time_stop_unit.is_empty() or str(public_event.get("kind", "")) != "enemyOperate" or str(details.get("unitId", "")) != _time_stop_unit):
				specs.append(operation)
			# null is deliberately NOT false/0/true. A concealed result cannot imply a seal.
			if details.get("sealed") == true and not bool(details.get("concealed", false)) and (_time_stop_unit.is_empty() or str(details.get("unitId",""))!=_time_stop_unit):
				specs.append(_target_spec("seal", str(details.get("target", "")), "达标 · 已封存"))
		"bombUsed":
			pass # Impact owns the paper volley and its delayed reset presentation.
		"memoryLaser":
			# Main/Impact owns the full Marisa cannon; keep Extra human Reimu's seal.
			if extra and int(snapshot.get("run",{}).get("stage",-1))==0:
				var laser:=_target_spec("laser_fire",str(details.get("target","")),"梦想封印")
				laser["cancelled"]=bool(details.get("cancelled",false))
				specs.append(laser)
		"laserAim":
			# The persistent mark/remaining-count text comes from its public snapshot.
			# No timer or locally guessed two-operation counter exists here.
			if _public_snapshot.is_empty():
				specs.append(_target_spec("laser_aim", str(details.get("target", "")), "激光瞄准 · 等待公开预告"))
		"unconsciousTakeover":
			# This event's intermediate snapshot can still say pending=true. The actual
			# replacement is now public, so hide that one stale presentation banner.
			for index: int in range(_persistent.size() - 1, -1, -1):
				var marker: Control = _persistent[index]
				if str(marker.get("spec").get("kind", "")) == "unconscious":
					marker.queue_free()
					_persistent.remove_at(index)
			var actual: Dictionary = details.get("action", {})
			var takeover := _target_spec("unconscious", str(actual.get("target", "")), ("机器人接管 · 本式已替换 · " if extra else "恋接管 · 本式已替换 · ") + _symbol(str(actual.get("op", ""))))
			_add_origin(takeover, str(actual.get("source", "")))
			specs.append(takeover)
		"nuclearExtinguish", "nuclearExplosion", "poisonApplied":
			_react(str(public_event.get("kind", "")), details, reduced_motion)
		_:
			pass # Other public events may update marks but never invent rules/events.
	var nodes: Array[Control] = []
	var duration := 0.72 if bool(snapshot.get("spell", {}).get("portals", {}).get("active", false)) else 0.46
	for spec: Dictionary in specs:
		# A missing layout rect omits the geometry, never guesses a hand position.
		if spec.get("targets", []).is_empty():
			continue
		spec["reduced"] = reduced_motion
		spec["duration"] = duration
		nodes.append(_spawn(spec))
	if nodes.is_empty():
		finished.emit(event_id)
		return
	_active[event_id] = {"remaining": duration, "nodes": nodes, "specs": specs.duplicate(true)}

func show_snapshot(snapshot: Dictionary, hand_rects: Dictionary, reduced_motion: bool = false, operator_rects: Dictionary = {}) -> void:
	## Additive presentation hook for initial/loaded snapshots and resize; see INTERFACE_REQUEST.
	_public_snapshot = snapshot.duplicate(true)
	_rects = _copy_rects(hand_rects)
	_reduced = reduced_motion
	_operator_rects = _copy_rects(operator_rects)
	_clear_persistent()
	if is_instance_valid(_intent_lines):_intent_lines.call("show_snapshot",snapshot,_rects,_operator_rects,_reduced)
	var spell: Dictionary = snapshot.get("spell", {})
	if is_instance_valid(_element_overlay):
		_element_overlay.call("show_spell", spell, _rects, _operator_rects, _reduced)
	if is_instance_valid(_mechanic_overlay):
		_mechanic_overlay.call("show_spell", spell, _rects)
	# Native darkness affects only the surrounding atmosphere, never reveals hidden values.
	for mark: Variant in spell.get("mechanicMarks", []):
		if not mark is Dictionary or str(mark.get("kind", "")) != "laser":
			continue
		var spec := _target_spec("laser_aim", str(mark.get("handId", "")), str(mark.get("description", mark.get("label", "激光瞄准"))))
		if not spec["targets"].is_empty():
			spec["persistent"] = true
			spec["reduced"] = reduced_motion
			_persistent.append(_spawn(spec))
		# memoryLaser locks exactly one hand. Ignore malformed extra laser marks.
		break
	if bool(spell.get("takeoverPending", false)):
		var pending := {"kind": "unconscious", "targets": [], "caption": str(spell.get("notice", "下一式由恋接管 · 结果未定")), "persistent": true, "reduced": true}
		_persistent.append(_spawn(pending))

func advance_timing(now_ms: float) -> void:
	if is_instance_valid(_intent_lines):_intent_lines.call("advance_timing",now_ms)

func refresh_operation_geometry(moving:bool=false) -> void:
	# Layout changes relocate existing feedback without replaying its animation.
	if not moving and is_instance_valid(_intent_lines):_intent_lines.call("refresh_geometry",_rects,_operator_rects,true)
	for entry: Dictionary in _active.values():
		if entry.specs.size() != entry.nodes.size(): continue
		for i: int in entry.specs.size():
			var spec: Dictionary = entry.specs[i]
			if _relayout_operation(spec) and is_instance_valid(entry.nodes[i]):
				entry.nodes[i].call("update_geometry", spec)
	if is_instance_valid(_release):
		var spec: Dictionary = _release.get("spec").duplicate(true)
		if _relayout_operation(spec): _release.call("update_geometry", spec)

func refresh_moving_anchors(hand_rects:Dictionary,operator_rects:Dictionary)->void:
	# Pure geometry refresh: no snapshot copy, particle respawn or animation reset.
	# Main calls only when the four-body position revision changes.
	_rects=_copy_rects(hand_rects)
	_operator_rects=_copy_rects(operator_rects)
	refresh_operation_geometry(true)
	if is_instance_valid(_intent_lines):_intent_lines.call("refresh_geometry",_rects,_operator_rects)

func _relayout_operation(spec: Dictionary) -> bool:
	var target := str(spec.get("targetId", ""))
	if not spec.has("sourceId") or not _rects.has(target): return false
	spec.targets = [_rects[target]]
	_add_path(spec, str(spec.sourceId), str(spec.get("operatorId", "")))
	_route_spec(spec)
	return true

func show_drag_feedback(source_id: String, pointer: Vector2, target_id: String, hand_rects: Dictionary, reduced_motion: bool = false, operator_id: String = "", operator_rects: Dictionary = {}) -> void:
	## Public UI intent only, never an invented engine event or an operation preview.
	var rects := _copy_rects(hand_rects)
	if not rects.has(source_id):
		clear_drag_feedback()
		return
	var source: Rect2 = rects[source_id]
	var destination: Rect2 = rects.get(target_id, Rect2(pointer - Vector2(16, 16), Vector2(32, 32)))
	var points := PackedVector2Array([source.get_center()])
	var operators := _copy_rects(operator_rects)
	if operators.has(operator_id):
		points.append(operators[operator_id].get_center())
	points.append(destination.get_center())
	var spec := {"kind":"borrow", "sourceId":source_id, "operatorId":operator_id, "targetId":target_id,
		"targets":[destination], "sourceRect":source, "origin":source.get_center(), "points":points,
		"caption":"借数 · 来源保留", "persistent":true, "liveRoute":true, "reduced":reduced_motion}
	# Retain the same node while updating the pointer so particles do not restart every tick.
	_route_spec(spec)
	if is_instance_valid(_drag) and _drag.has_method("update_geometry"):
		_drag.call("update_geometry", spec)
	else:
		clear_drag_feedback()
		_drag = _spawn(spec)

func release_feedback(source_id: String, operator_id: String, target_id: String, hand_rects: Dictionary, operator_rects: Dictionary, queued: bool = false, reduced_motion: bool = false) -> bool:
	## Call only AFTER accepted submission. This is acknowledgement, never settlement.
	## Actual success beams are exclusively driven by public playerOperate/enemyOperate.
	var rects := _copy_rects(hand_rects)
	var operators := _copy_rects(operator_rects)
	if source_id == target_id or not rects.has(source_id) or not rects.has(target_id) or not operators.has(operator_id):
		return false
	clear_drag_feedback()
	_clear_release_feedback()
	var source: Rect2 = rects[source_id]
	var target: Rect2 = rects[target_id]
	var points := PackedVector2Array([source.get_center(), operators[operator_id].get_center(), target.get_center()])
	var spec := {"kind":"borrow", "sourceId":source_id, "operatorId":operator_id, "targetId":target_id,
		"targets":[target], "sourceRect":source, "origin":source.get_center(), "points":points,
		"caption":"暂存 · 等待冷却" if queued else "已提交 · 等待执行", "queued":true,
		"acknowledgement":true, "duration":0.60, "reduced":reduced_motion}
	_release = _spawn(spec)
	_release_remaining = 0.60
	return true

func clear_drag_feedback() -> void:
	if is_instance_valid(_drag):
		_drag.hide()
		_drag.queue_free()
	_drag = null

func _clear_release_feedback() -> void:
	if is_instance_valid(_release):
		_release.hide()
		_release.queue_free()
	_release = null
	_release_remaining = 0.0

func clear_transients() -> void:
	## Enter a new presentation beat without erasing public mechanism/history state.
	## Main calls this before timeStopStart; no rules, clocks or snapshots are changed.
	var previous := _active
	_active = {}
	var reactions := _reactions
	_reactions = []
	clear_drag_feedback()
	_clear_release_feedback()
	for reaction: Dictionary in reactions:
		if is_instance_valid(reaction.node):
			reaction.node.hide()
			reaction.node.queue_free()
	# Remove all bookkeeping before emitting: hosts may synchronously start new FX.
	for event_id: Variant in previous:
		for node: Variant in previous[event_id].get("nodes", []):
			if is_instance_valid(node):
				node.hide()
				node.queue_free()
		finished.emit(str(event_id))

func cancel_all() -> void:
	if is_instance_valid(_intent_lines):_intent_lines.call("cancel_all")
	_time_stop_unit = ""
	if is_instance_valid(_element_overlay):
		_element_overlay.call("clear_marks")
	for reaction: Dictionary in _reactions:
		if is_instance_valid(reaction.node):
			reaction.node.queue_free()
	_reactions.clear()
	if is_instance_valid(_mechanic_overlay):
		_mechanic_overlay.call("clear_marks")
	# Clear bookkeeping before emitting: a host may synchronously start a new effect.
	var pending: Array = _active.keys()
	var previous := _active
	_active = {}
	_clear_persistent()
	clear_drag_feedback()
	_clear_release_feedback()
	_public_snapshot = {}
	for event_id: Variant in pending:
		_free_nodes(previous[event_id]["nodes"])
		finished.emit(str(event_id))
	# _seen intentionally survives cancellation: skipped events cannot replay on resume.

func _process(delta: float) -> void:
	if is_instance_valid(_intent_lines):_intent_lines.call("advance_visual",delta)
	if is_instance_valid(_element_overlay):
		_element_overlay.call("advance", delta)
	for index in range(_reactions.size() - 1, -1, -1):
		var reaction: Dictionary = _reactions[index]
		reaction.remaining -= delta
		if is_instance_valid(reaction.node):
			reaction.node.call("advance", delta)
		if float(reaction.remaining) <= 0:
			if is_instance_valid(reaction.node):reaction.node.queue_free()
			_reactions.remove_at(index)
	if is_instance_valid(_release):
		_release_remaining -= delta
		if _release_remaining <= 0.0:
			_clear_release_feedback()
	var completed: Array[String] = []
	for event_id: Variant in _active:
		_active[event_id]["remaining"] = float(_active[event_id]["remaining"]) - delta
		if float(_active[event_id]["remaining"]) <= 0.0:
			completed.append(str(event_id))
	for event_id: String in completed:
		if _active.has(event_id):
			var entry: Dictionary = _active[event_id]
			_active.erase(event_id)
			_free_nodes(entry["nodes"])
			finished.emit(event_id)

func _react(kind: String, details: Dictionary, reduced: bool) -> void:
	if bool(details.get("cancelled", false)) or bool(details.get("safetyBypass", false)):return
	var centers: Array[Vector2] = []
	var style := ""
	match kind:
		"nuclearExtinguish":
			style = "steam"
			var source := str(details.get("source", ""))
			var op := str(details.get("op", ""))
			if is_instance_valid(_element_overlay):_element_overlay.call("show_extinguished", int(details.get("cycle", -1)))
			if _rects.has(source):centers.append(_rects[source].get_center())
			if _operator_rects.has(op):centers.append(_operator_rects[op].get_center())
		"nuclearExplosion":
			style = "explosion"
			for id: Variant in details.get("targets", []):
				if _rects.has(str(id)):centers.append(_rects[str(id)].get_center())
		"poisonApplied":
			style = "poison"
			var target := str(details.get("target", ""))
			if _rects.has(target):centers.append(_rects[target].get_center())
	if centers.is_empty():return
	var node := Control.new()
	node.set_script(ELEMENT_BURST)
	add_child(node)
	node.call("configure", {"kind":style,"centers":centers,"duration":0.8,"reduced":reduced})
	_reactions.append({"node":node,"remaining":0.8,"kind":style})

func _target_spec(kind: String, target_id: String, caption: String) -> Dictionary:
	var targets: Array[Rect2] = []
	if _rects.has(target_id):
		targets.append(_rects[target_id])
	return {"kind": kind, "targetId": target_id, "targets": targets, "caption": caption}

func _add_origin(spec: Dictionary, source_id: String) -> void:
	if _rects.has(source_id):
		var rect: Rect2 = _rects[source_id]
		spec["origin"] = rect.get_center()
		spec["sourceRect"] = rect

func _add_path(spec: Dictionary, source_id: String, operator_id: String) -> void:
	_add_origin(spec, source_id)
	spec["sourceId"] = source_id
	spec["operatorId"] = operator_id
	var targets: Array = spec.get("targets", [])
	if not spec.has("origin") or not _operator_rects.has(operator_id) or targets.is_empty() or source_id == str(spec.get("targetId", "")):
		return # Missing layout never invents an operator or an alternate route.
	var target: Rect2 = targets[0]
	spec["points"] = PackedVector2Array([spec.origin, _operator_rects[operator_id].get_center(), target.get_center()])

func _operation_caption(details: Dictionary) -> String:
	if bool(details.get("concealed", false)):
		return "暗数参与 " + _symbol(str(details.get("op", ""))) + " · 结果？"
	# Only the audited formula. Never reconstruct from another snapshot or label.
	if details.get("formula") is String:
		return str(details["formula"])
	return "运算 " + _symbol(str(details.get("op", ""))) + " · 结果 " + _public_value(details.get("value"))

func _public_value(value: Variant) -> String:
	if value == null:
		return "？"
	return str(int(value)) if value is int or value is float else str(value)

func _symbol(op: String) -> String:
	return str({"add": "＋", "sub": "−", "mul": "×", "div": "÷"}.get(op, ""))

func _copy_rects(hand_rects: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: Variant in hand_rects:
		if hand_rects[key] is Rect2 and hand_rects[key].has_area():
			result[str(key)] = hand_rects[key]
	return result

func _spawn(spec: Dictionary) -> Control:
	_route_spec(spec)
	var glyph: Control
	var asset_id := str(EFFECT_IDS.get(spec.get("kind", ""), ""))
	if _resolver.is_valid():
		var resource: Variant = _resolver.call(asset_id)
		if resource is PackedScene:
			var instance: Node = resource.instantiate()
			if instance is Control and instance.has_method("configure"):
				glyph = instance as Control
			else:
				instance.free()
		if glyph == null and not _missing.has(asset_id):
			_missing[asset_id] = true
			push_warning("TnFxLayer: missing/wrong-type " + asset_id + "; using native feedback")
	if glyph == null:
		glyph = Control.new()
		glyph.set_script(GLYPH_SCRIPT)
	add_child(glyph)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.call("configure", spec)
	return glyph

func _clear_persistent() -> void:
	_free_nodes(_persistent)
	_persistent.clear()

func _free_nodes(nodes: Array) -> void:
	for node: Variant in nodes:
		if is_instance_valid(node):
			node.queue_free()

func debug_visual_state() -> Dictionary:
	## Read-only diagnostic for tests. Contains only visual specs derived from public DTOs.
	var pending: Array[Dictionary] = []
	for glyph: Control in _persistent:
		if is_instance_valid(glyph):
			pending.append(glyph.get("spec").duplicate(true))
	var drag_spec: Dictionary = _drag.get("spec").duplicate(true) if is_instance_valid(_drag) else {}
	var release_spec: Dictionary = _release.get("spec").duplicate(true) if is_instance_valid(_release) else {}
	return {"intentLines":_intent_lines.call("debug_visual_state") if is_instance_valid(_intent_lines) else {}, "active": _active.duplicate(true), "persistent": pending, "seenCount": _seen.size(), "dragActive": is_instance_valid(_drag), "dragSpec": drag_spec, "releaseActive":is_instance_valid(_release), "releaseSpec":release_spec, "reactionCount":_reactions.size(),"elementOverlay":_element_overlay.call("debug_visual_state") if is_instance_valid(_element_overlay) else {},"mechanicOverlay":_mechanic_overlay.call("debug_visual_state") if is_instance_valid(_mechanic_overlay) else {}}

func reset_session() -> void:
	## A successful new/import request starts a fresh presentation session.
	## Ordinary cancellation keeps dedupe history for the current session.
	cancel_all()
	_seen.clear()
