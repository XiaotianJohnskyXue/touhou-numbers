extends SceneTree
## Single-action validation must agree with the independent, exhaustive action list.
## Public results and rejected commands must never alias or mutate live state.
const E = preload("res://core/tn_engine.gd")
const S = preload("res://core/tn_battle_service.gd")
const C = preload("res://core/tn_content.gd")
const D = preload("res://core/tn_p23_content.gd")
var checks: int = 0
var failures: Array = []
var boards: int = 0
var actions: int = 0
var queued_snapshots: int = 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func configured() -> RefCounted:
	var service = S.new()
	check(service.configure({"version":C.VERSION,"rules":C.RULES,"pacing":C.PACING,"timing":C.TIMING,"operations":C.OPERATIONS,"bomb":C.BOMB,"difficulties":C.DIFFICULTIES,"encounters":C.ENCOUNTERS}).ok,"configure")
	return service

func poison(value: Variant) -> void:
	if value is Dictionary:
		for key: Variant in value:
			poison(value[key])
		value["__mutation_probe__"] = true
	elif value is Array:
		for item: Variant in value:
			poison(item)
		value.append(null)

func verify_actions(state: Dictionary, label: String) -> void:
	var before: Dictionary = state.duplicate(true)
	var expected: Dictionary = {}
	for action: Dictionary in E.legal_actions(state):
		expected[E.action_key(action)] = true
	var ids: Array = ["one","boundary","missing"]
	for owner: String in ["player","enemy"]:
		for unit: Dictionary in state.battle[owner+"Units"]:
			for hand: Dictionary in unit.hands:
				ids.append(hand.id)
	for source: String in ids:
		for target: String in ids:
			for op: String in ["add","sub","mul","div"]:
				var action: Dictionary = {"type":"operate","source":source,"target":target,"op":op}
				check(E.action_legal(state,action)==expected.has(E.action_key(action)),label+" "+str(action))
				actions += 1
	var malformed: Array = [{},{"type":null},{"type":0},{"type":"pass"},{"type":"bomb"},{"type":"bomb","extra":true},{"type":"operate"},{"type":"operate","source":[],"target":"one","op":"add"},{"type":"operate","source":"one","target":null,"op":"add"},{"type":"operate","source":"one","target":ids[-1],"op":"pow"},{"type":"operate","source":"one","target":ids[-1],"op":"add","extra":true}]
	for action: Dictionary in malformed:
		check(E.action_legal(state,action)==expected.has(E.action_key(action)),label+" malformed "+str(action))
	check(state==before,label+" legality is read-only")
	boards += 1

func verify_boundary(service: RefCounted, state: Dictionary, label: String) -> void:
	service._state = state.duplicate(true)
	var before: Dictionary = service.export_save()
	var snapshot: Dictionary = service.get_snapshot()
	var expected: Dictionary = snapshot.duplicate(true)
	poison(snapshot)
	check(service.export_save()==before,label+" detached snapshot")
	check(service.get_snapshot()==expected,label+" fresh snapshot unaffected")
	var saved: Dictionary = service.export_save()
	poison(saved)
	check(service.export_save()==before,label+" detached save")
	for command: Dictionary in [{"kind":"missing"},{"kind":"submit_operation","action":{}},{"kind":"submit_operation","action":{"type":"operate","source":"missing","target":"missing","op":"add"}}]:
		var rejected: Dictionary = service.dispatch(command)
		check(not rejected.ok,label+" rejected command")
		poison(rejected)
		check(service.export_save()==before,label+" rejection preserves state and cursors")
	var rejected_time: Dictionary = service.advance_to(-1)
	check(not rejected_time.ok and service.export_save()==before,label+" rejected time is atomic")
	var candidates: Array = E.legal_actions(state)
	if not candidates.is_empty():
		var action: Dictionary = candidates[0]
		if action.type=="operate":
			var preview: Dictionary = service.public_preview(action)
			poison(preview)
			check(service.export_save()==before,label+" detached preview")
		var result: Dictionary = service.dispatch({"kind":"bomb"} if action.type=="bomb" else {"kind":"submit_operation","action":action})
		check(result.ok,label+" accepted action")
		var after: Dictionary = service.export_save()
		poison(result)
		check(service.export_save()==after,label+" detached command result and intermediate events")
		if action.type=="operate" and service._state.phase=="battle":
			var queued: Dictionary = service.dispatch({"kind":"submit_operation","action":action})
			var after_queue: Dictionary = service.export_save()
			if queued.ok and queued.snapshot.queuedOperation!=null:
				queued_snapshots += 1
				var timing_queue: Dictionary = queued.snapshot.timing.queuedOperation.duplicate(true)
				poison(queued.snapshot.queuedOperation)
				check(queued.snapshot.timing.queuedOperation==timing_queue,label+" queue DTO fields detached from each other")
			poison(queued)
			check(service.export_save()==after_queue,label+" detached queue result")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var begun: int = Time.get_ticks_usec()
	var service: RefCounted = configured()
	check(service._content_fingerprint=="51b3ebc899dab5cc7d5bd6e4c00c06766c3a33da90bbb41fe8d421008131306a","main fingerprint")
	check(service._extra_content_fingerprint=="5d6f483df15bf3077538ebae1ede0aa986092c8e6ffabd60a9de944d3659800b","Extra fingerprint")
	for campaign: String in ["main","extra"]:
		for difficulty: String in (["easy","normal","hard","lunatic"] if campaign=="main" else ["hard"]):
			var encounters: Array = E.encounters({"campaign":campaign})
			for stage: int in encounters.size():
				for phase: int in encounters[stage].spells.size():
					var definition: Dictionary = encounters[stage].spells[phase]
					var label: String = campaign+"/"+difficulty+"/"+definition.id
					var state: Dictionary = E.create_run({"campaign":campaign,"difficulty":difficulty,"seed":305})
					state.practice=true
					state.practiceMode="stage"
					state.stage=stage
					state.spellIndex=phase
					state.erase("score")
					E.start_spell(state)
					check(state.phaseId==definition.id,label+" fixture phase identity")
					verify_actions(state,label+" ready")
					verify_boundary(service,state,label)
					var cooling: Dictionary = state.duplicate(true)
					cooling.timing.playerReadyAtMs=state.timing.nowMs+1000
					cooling.battle.basicLeft=0
					verify_actions(cooling,label+" player cooldown")
					var public_cooling: Dictionary = state.duplicate(true)
					public_cooling.timing.publicOneReadyAtMs=state.timing.nowMs+1000
					verify_actions(public_cooling,label+" public-one cooldown")
	check(queued_snapshots>0,"queue DTO mutation probes ran")
	var report: Dictionary = {"passed":failures.is_empty(),"checks":checks,"failures":failures,"boards":boards,"actionComparisons":actions,"queuedSnapshots":queued_snapshots,"durationSeconds":float(Time.get_ticks_usec()-begun)/1000000.0,"scope":"Every main phase at all difficulties and every retained Extra phase: direct legality vs exhaustive action membership on ready/player-cooldown/public-one-cooldown boards; detached snapshot/save/preview/command/queue/event results and rejected command/time invariance. Cooldown fixtures isolate readiness predicates; they do not claim full playable save validity."}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		var file := FileAccess.open(args[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(report,"  "))
		file.close()
	print(JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
