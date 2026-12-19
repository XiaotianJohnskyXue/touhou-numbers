extends SceneTree
## Fixed-seed differential contract captured from the unmodified P0.30.4 engine.
## Compare complete engine states/events, including RNG and queued-operation state.
const E = preload("res://core/tn_engine.gd")
const D = preload("res://core/tn_p23_content.gd")
const FIXTURE = "res://tests/fixtures/behavior_trace_p304.json"
var failures: Array = []
var checks: int = 0
var ticks: int = 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func digest(value: Variant) -> String:
	return JSON.stringify(value, "", true).sha256_text()

func transition(before: Dictionary, before_digest: String, reply: Dictionary, trace: Array, label: String) -> Dictionary:
	check(digest(before) == before_digest, label + "/input-immutable")
	check(E.state_error(reply.state).is_empty(), label + "/valid-state")
	trace.append(digest(reply))
	ticks += 1
	return reply.state

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var recording: bool = "--record-baseline" in arguments
	if recording and FileAccess.file_exists(FIXTURE):
		push_error("Refusing to overwrite an existing behavior baseline")
		quit(1)
		return
	var begun: int = Time.get_ticks_usec()
	var cases: Dictionary = {}
	for campaign: String in ["main", "extra"]:
		var encounters: Array = D.ENCOUNTERS if campaign == "main" else D.EXTRA_ENCOUNTERS
		for difficulty: String in (["easy", "normal", "hard", "lunatic"] if campaign == "main" else ["hard"]):
			for stage: int in encounters.size():
				for phase: int in encounters[stage].spells.size():
					var definition: Dictionary = encounters[stage].spells[phase]
					var key: String = campaign + "/" + difficulty + "/" + definition.id
					var state: Dictionary = E.create_run({"campaign":campaign, "difficulty":difficulty, "seed":304 + stage * 17 + phase})
					state.practice = true
					state.practiceMode = "spell" if definition.kind != "nonspell" else "stage"
					state.stage = stage
					state.spellIndex = phase
					state.erase("score")
					E.start_spell(state, D.origin(definition.id, (stage + phase) % 8, difficulty))
					check(E.state_error(state).is_empty(), key + "/initial")
					var trace: Array = [digest(state)]
					for step: int in 12:
						if state.phase != "battle": break
						var options: Array = E.operations(state)
						var previous: String = digest(state)
						if step == 8 and phase % 3 == 0 and E.can_bomb(state):
							state = transition(state, previous, E.resolve_action(state, {"type":"bomb"}, {"stopAtRoundEnd":true}), trace, key + "/bomb")
						elif not options.is_empty():
							var action: Dictionary = options[(step * 13 + phase) % options.size()]
							var reply: Dictionary = E.resolve_action(state, action, {"stopAtRoundEnd":true}) if E.ready(state) else E.queue_operation(state, action)
							state = transition(state, previous, reply, trace, key + "/action/" + str(step))
						if state.phase != "battle": break
						if step == 4:
							previous = digest(state)
							state = transition(state, previous, E.resolve_action(state, {"type":"operate", "source":"missing", "target":"missing", "op":"div"}), trace, key + "/reject")
						if step == 6:
							previous = digest(state)
							state = transition(state, previous, E.cancel_queued_operation(state), trace, key + "/cancel")
						previous = digest(state)
						state = transition(state, previous, E.advance_time(state, state.timing.nowMs + 9000), trace, key + "/clock/" + str(step))
					trace.append(digest(E.observe(state)))
					cases[key] = trace
	if recording:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/fixtures"))
		var fixture := FileAccess.open(FIXTURE, FileAccess.WRITE)
		fixture.store_string(JSON.stringify({"baseline":"TN-EXE-P0.30.4", "cases":cases}, "  "))
		fixture.close()
	else:
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
		check(saved is Dictionary and saved.get("cases") is Dictionary, "baseline exists")
		if saved is Dictionary and saved.get("cases") is Dictionary:
			var keys: Array = cases.keys()
			var expected_keys: Array = saved.cases.keys()
			keys.sort()
			expected_keys.sort()
			check(keys == expected_keys, "same phase and difficulty coverage")
			for key: String in cases:
				check(cases[key] == saved.cases.get(key), key + "/exact-P304-trace")
	var report := {"passed":failures.is_empty(), "checks":checks, "failures":failures, "cases":cases.size(), "transitions":ticks, "recording":recording, "seconds":float(Time.get_ticks_usec() - begun) / 1000000.0, "scope":"Fixed-seed engine equivalence, complete result/RNG/event/queue hashes; not human win rates or collision UI coverage."}
	var output := FileAccess.open(arguments[0], FileAccess.WRITE)
	output.store_string(JSON.stringify(report, "  "))
	output.close()
	print(JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
