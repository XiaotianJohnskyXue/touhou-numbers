class_name TnBattleWorker
extends RefCounted
## One request / one reply bridge. Only _thread_main owns the battle service.
## The root consumes save privately; only result and previews belong in the UI.
const BattleService = preload("res://core/tn_battle_service.gd")
const OPERATIONS: Array = ["add", "sub", "mul", "div"]
const TRANSITION_EVENTS: Array = ["stageClear", "stageStart", "victory", "spellStart", "phaseRestart"]

var _mutex: Mutex = Mutex.new()
var _wake: Semaphore = Semaphore.new()
var _thread: Thread
var _running: bool = false
var _stopping: bool = false
var _busy: bool = false
var _pending: Dictionary = {}
var _completed: Dictionary = {}

## Main-thread lifecycle calls must be serialized by the root.
## Configuration happens inside the worker before its first request. A configure
## error is returned with that request, never as an unsolicited ready response.
func start(content: Dictionary) -> void:
	stop()
	_mutex.lock()
	_wake = Semaphore.new()
	_stopping = false
	_running = true
	_busy = false
	_pending = {}
	_completed = {}
	_mutex.unlock()
	_thread = Thread.new()
	var copied_content: Dictionary = content.duplicate(true)
	var status: Error = _thread.start(_thread_main.bind(copied_content))
	if status != OK:
		_mutex.lock()
		_running = false
		_mutex.unlock()
		push_error("TnBattleWorker could not start: " + error_string(status))
		_thread = null

## Completed-but-unpolled work is still busy, so no reply can be overwritten.
func is_busy() -> bool:
	_mutex.lock()
	var value: bool = _busy
	_mutex.unlock()
	return value

func submit(request: Dictionary) -> bool:
	_mutex.lock()
	if not _running or _stopping or _busy:
		_mutex.unlock()
		return false
	_pending = request.duplicate(true)
	_busy = true
	_mutex.unlock()
	_wake.post()
	return true

func poll() -> Dictionary:
	_mutex.lock()
	if _completed.is_empty():
		_mutex.unlock()
		return {}
	var completed: Dictionary = _completed
	_completed = {}
	_busy = false
	_mutex.unlock()
	return completed

## A running AI search is allowed to finish; it is never killed mid-mutation.
## Root must call stop before dropping its last worker reference / exiting.
func stop() -> void:
	_mutex.lock()
	_stopping = true
	_running = false
	_mutex.unlock()
	if _thread != null and _thread.is_started():
		_wake.post()
		_thread.wait_to_finish()
	_thread = null
	_mutex.lock()
	_pending = {}
	_completed = {}
	_busy = false
	_mutex.unlock()

func _thread_main(content: Dictionary) -> void:
	var service = BattleService.new()
	var configured: Dictionary = service.configure(content)
	var cached_key: String = ""
	var cached_previews: Dictionary = {}
	while true:
		_wake.wait()
		_mutex.lock()
		if _stopping:
			_mutex.unlock()
			break
		var request: Dictionary = _pending
		_pending = {}
		_mutex.unlock()
		var started: int = Time.get_ticks_usec()
		var result: Dictionary
		if not configured.ok:
			result = _failure(service, configured.error.code, configured.error.message)
		else:
			result = _perform(service, request)
		var save: Dictionary = service.export_save()
		# The cache key uses private board data ONLY within this thread. A public
		# snapshot is insufficient: darkness can hide a changed operand.
		var quiet:bool=request.get("kind")=="interact" and result.get("ok",false) and result.get("events",[]).is_empty()
		if not quiet or cached_key.is_empty():
			var cache_key: String = _preview_key(save, result.snapshot)
			if cache_key != cached_key:
				cached_key = cache_key
				cached_previews = _make_previews(service, result.snapshot)
		var response: Dictionary = {
			"request": request,
			"result": result,
			"save": save,
			"previews": cached_previews.duplicate(true),
			"elapsedUsec": Time.get_ticks_usec() - started,
		}
		_mutex.lock()
		if not _stopping:
			_completed = response
		_mutex.unlock()

func _perform(service, request: Dictionary) -> Dictionary:
	if not request.get("kind") is String:
		return _failure(service, "invalid_request", "工作请求须包含kind")
	match request.kind:
		"new_run", "new_practice", "new_extra", "new_extra_practice":
			var options = request.get("options", request.get("payload", {}))
			if not options is Dictionary:
				return _failure(service, "invalid_options", "options须为字典")
			match request.kind:
				"new_extra": return service.new_extra(options)
				"new_extra_practice": return service.new_extra_practice(options)
			return service.new_run(options) if request.kind == "new_run" else service.new_practice(options)
		"import_save":
			if not request.get("payload") is Dictionary:
				return _failure(service, "invalid_save", "payload须为存档字典")
			return service.import_save(request.payload)
		"step":
			return _step(service, request)
		"interact":
			return _interact(service, request)
		_:
			return _failure(service, "unknown_request", "未知工作请求")

func _step(service, request: Dictionary) -> Dictionary:
	var arguments: Dictionary = request
	if request.has("payload"):
		if not request.payload is Dictionary:
			return _failure(service, "invalid_request", "step payload须为字典")
		arguments = request.payload
	var at = arguments.get("atMs")
	if not _valid_time(at):
		return _failure(service, "invalid_time", "atMs须为非负安全整数")
	var command = arguments.get("command")
	if command != null and not command is Dictionary:
		return _failure(service, "invalid_command", "command须为字典")
	var before: Dictionary = service.get_snapshot()
	var result: Dictionary = service.advance_to(int(at))
	if not result.ok or command == null:
		return result
	var reason: String = ""
	var after_run: Dictionary = result.snapshot.get("run", {})
	var before_run: Dictionary = before.get("run", {})
	if after_run.get("phase") != "battle":
		reason = "not_battle"
	elif after_run.get("stage") != before_run.get("stage") or after_run.get("spellIndex") != before_run.get("spellIndex"):
		reason = "phase_changed"
	else:
		for event in result.events:
			if event.kind in TRANSITION_EVENTS:
				reason = "phase_transition"
				break
	if not reason.is_empty():
		result.discardedCommand = {
			"command": command.duplicate(true),
			"reason": reason,
			"from": _phase_identity(before_run),
			"to": _phase_identity(after_run),
		}
		return result
	var events: Array = result.events
	var dispatched: Dictionary = service.dispatch(command)
	events.append_array(dispatched.events)
	dispatched.events = events
	return dispatched

func _interact(service, request: Dictionary) -> Dictionary:
	var command_value: Variant = request.get("command")
	if not command_value is Dictionary:
		return _failure(service, "invalid_command", "command须为字典")
	var command: Dictionary = command_value
	if command.get("kind") not in ["interaction_tick", "interaction_layout", "pointer_leave", "pointer_sample", "pointer_samples"]:
		return _failure(service, "invalid_command", "interact只接受互动命令")
	var before: Dictionary = service.get_snapshot()
	var prior: Dictionary = before.get("run", {})
	var at: Variant = request.get("atMs")
	if not _valid_time(at) or int(at) < int(before.get("timing", {}).get("nowMs", 0)):
		return _failure(service, "invalid_time", "atMs须为单调非负安全整数")
	# Dispatch samples advances authority. Validate their upper bound first,
	# otherwise dispatch can commit a hit before advance_to rejects a rewind.
	var samples: Variant = command.get("samples", []) if command.get("kind") == "pointer_samples" else [command] if command.get("kind") == "pointer_sample" else []
	if samples is Array:
		for sample: Variant in samples:
			if sample is Dictionary and _valid_time(sample.get("atMs")) and sample.atMs > at:
				return _failure(service, "invalid_time", "鼠标路径不能超过请求时刻")
	if command.get("kind") == "interaction_tick":
		if command.get("phaseId") != prior.get("phaseId") or prior.get("phase") != "battle":
			return _failure(service, "phase_changed", "互动阶段已经变化")
		return service.advance_to(int(at))
	# Sample timestamps carry the actual swept mouse path. Dispatch before
	# advancing to the latest clock so historical points are not discarded.
	var result: Dictionary = service.dispatch(command)
	if not result.get("ok", false): return result
	var after: Dictionary = result.snapshot.get("run", {})
	if command.get("kind") == "pointer_leave" or after.get("phase") != "battle" or after.get("phaseId") != prior.get("phaseId"): return result
	var events: Array = result.get("events", []).duplicate(true)
	var advanced: Dictionary = service.advance_to(int(at))
	events.append_array(advanced.get("events", []))
	advanced.events = events
	return advanced

static func _valid_time(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value == floor(float(value)) and value >= 0 and value <= 9007199254740991

func _phase_identity(run: Dictionary) -> Dictionary:
	return {"stage": run.get("stage"), "spellIndex": run.get("spellIndex"), "phase": run.get("phase")}

func _failure(service, code: String, message: String) -> Dictionary:
	return {"ok": false, "snapshot": service.get_snapshot(), "events": [], "error": {"code": code, "message": message}}

func _preview_key(save: Dictionary, snapshot: Dictionary) -> String:
	if save.is_empty():
		return "empty"
	var state: Dictionary = save.state
	# Spell status also captures timer-driven public notices (e.g. Sakuya's
	# next double operation) even when an enemy activation changed no hand.
	var battle: Dictionary = state.battle.duplicate(true)
	# Pointer geometry and flying particles do not change arithmetic legality.
	for key: String in ["interaction", "potions", "eternity", "cursorBullets"]: battle.erase(key)
	var spell: Dictionary = {}
	for key:String in snapshot.get("spell",{}):
		if key not in ["potions","eternity","cursorBullets"]:spell[key]=snapshot.spell[key]
	return JSON.stringify({"battle": battle, "phase": state.phase, "stage": state.stage, "spellIndex": state.spellIndex, "difficulty": state.difficulty, "campaign": state.get("campaign", "main"), "spell": spell}, "", true)

func _make_previews(service, snapshot: Dictionary) -> Dictionary:
	var output: Dictionary = {}
	if snapshot.is_empty() or snapshot.get("spell", {}).get("eternity", {}).get("active", false):
		return output
	var source_ids: Dictionary = {}
	var target_ids: Array = []
	for source in snapshot.sources:
		source_ids[source.id] = true
	for unit in snapshot.playerUnits + snapshot.enemyUnits:
		for hand in unit.hands:
			# Include unavailable hands too: after an animation / seal, a stale
			# pointer receives the service's public rejection instead of no reply.
			source_ids[hand.id] = true
			target_ids.append(hand.id)
	for source in source_ids:
		for target in target_ids:
			for operation in OPERATIONS:
				var action: Dictionary = {"type": "operate", "source": source, "target": target, "op": operation}
				output[source + "|" + target + "|" + operation] = service.public_preview(action)
	return output
