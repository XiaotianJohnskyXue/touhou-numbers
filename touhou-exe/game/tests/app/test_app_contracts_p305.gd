extends SceneTree
## Pure clock/service and threaded bridge contracts; no Main, UI or user saves.
const Service = preload("res://core/tn_battle_service.gd")
var failures: Array = []
var checks: int = 0
var source: String = "res://app/"
var report_path: String = ""
var Worker: Script
var Clock: Script

func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--app-source="): source = arg.trim_prefix("--app-source=")
		elif arg.begins_with("--report="): report_path = arg.trim_prefix("--report=")
		elif not arg.begins_with("--"): report_path = arg
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label)

func test_clock() -> void:
	var clock: RefCounted = Clock.new()
	check(clock.advance(179) == 0.0 and clock.now_ms == 0, "clock fractional elapsed is retained")
	check(is_equal_approx(clock.advance(1), .00018) and clock.now_ms == 1 and clock.remainder_usec == 0, "clock fractional elapsed accumulates exactly")
	clock.now_ms = 1000
	check(is_equal_approx(clock.advance(180000, 1050), .009) and clock.now_ms == 1050, "clock interpolation stops at rule boundary")
	clock.advance(180000, 1040)
	check(clock.now_ms == 1050, "clock stale boundary cannot rewind")
	clock.advance(180)
	check(clock.now_ms == 1051, "clock bounded wait creates no catch-up debt")
	clock.advance(90)
	clock.reconcile(1000, true, true)
	check(clock.now_ms == 1051 and clock.remainder_usec == 90, "clock quiet reply preserves sampled future and fraction")
	clock.reconcile(1020, true, false, 1200)
	check(clock.now_ms == 1200 and clock.remainder_usec == 0, "clock hit reply retains pending drain horizon")
	clock.reconcile(0, false, false)
	check(clock.now_ms == 0 and clock.remainder_usec == 0, "clock new session accepts authority exactly")
	clock.advance(-180)
	check(clock.now_ms == 0, "clock negative elapsed never rewinds")
	var fragmented: RefCounted = Clock.new()
	var whole: RefCounted = Clock.new()
	for i: int in 1000: fragmented.advance(197)
	whole.advance(197000)
	check(fragmented.now_ms == whole.now_ms and fragmented.remainder_usec == whole.remainder_usec, "clock frame subdivision preserves elapsed time")

func reject_unchanged(worker: RefCounted, service: RefCounted, request: Dictionary, code: String, label: String) -> void:
	var before: Dictionary = service.export_save()
	var reply: Dictionary = worker._perform(service, request)
	check(not reply.ok and reply.get("error", {}).get("code") == code, label + " error")
	check(service.export_save() == before, label + " leaves authority unchanged")

func test_requests(content: Dictionary) -> void:
	var service: RefCounted = Service.new()
	check(service.configure(content).ok, "request service configures")
	check(service.new_practice({"enemyId":"flandre", "spellIndex":15, "practiceMode":"spell", "difficulty":"normal", "seed":305}).ok, "request fate practice starts")
	var worker: RefCounted = Worker.new()
	var phase: String = service.get_snapshot().run.phaseId
	for value: Variant in [null, -1, .5, "0", INF, NAN, 9007199254740992]:
		reject_unchanged(worker, service, {"kind":"interact", "atMs":value, "command":{"kind":"pointer_leave", "phaseId":phase}}, "invalid_time", "request invalid interaction time " + str(value))
		reject_unchanged(worker, service, {"kind":"step", "atMs":value, "command":{"kind":"bomb"}}, "invalid_time", "request invalid step time " + str(value))
	for command: Variant in [null, "pointer_leave", []]:
		reject_unchanged(worker, service, {"kind":"interact", "atMs":0, "command":command}, "invalid_command", "request malformed interaction command " + str(command))
	reject_unchanged(worker, service, {"kind":"interact", "atMs":0, "command":{"kind":"bomb"}}, "invalid_command", "request interaction cannot route battle commands")
	for kind: String in ["pointer_sample", "pointer_samples"]:
		var sample: Dictionary = {"kind":kind, "phaseId":phase, "atMs":20, "x":.5, "y":.5, "dragging":false}
		var command: Dictionary = {"kind":kind, "phaseId":phase, "samples":[sample]} if kind == "pointer_samples" else sample
		reject_unchanged(worker, service, {"kind":"interact", "atMs":0, "command":command}, "invalid_time", "request sample cannot advance past envelope " + kind)
	var accepted: Dictionary = worker._perform(service, {"kind":"interact", "atMs":100.0, "command":{"kind":"pointer_samples", "phaseId":phase, "samples":[{"atMs":100, "x":.5, "y":.5}]}})
	check(accepted.ok and int(accepted.snapshot.timing.nowMs) == 100, "request integral JSON time and valid path accepted")
	check(service.export_save().state.cursorHazards.pointer != null, "request accepted path establishes pointer")
	reject_unchanged(worker, service, {"kind":"interact", "atMs":99, "command":{"kind":"pointer_leave", "phaseId":phase}}, "invalid_time", "request stale leave cannot erase pointer")
	accepted = worker._perform(service, {"kind":"interact", "atMs":100, "command":{"kind":"pointer_leave", "phaseId":phase}})
	check(accepted.ok and service.export_save().state.cursorHazards.pointer == null, "request valid leave clears pointer")

func wait_completed(worker: RefCounted) -> bool:
	var limit: int = Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < limit:
		worker._mutex.lock()
		var ready: bool = not worker._completed.is_empty()
		worker._mutex.unlock()
		if ready: return true
		OS.delay_msec(2)
	return false

func test_worker(content: Dictionary) -> void:
	var worker: RefCounted = Worker.new()
	check(not worker.submit({"kind":"new_run"}), "worker rejects before start")
	worker.start(content)
	var request: Dictionary = {"kind":"new_run", "options":{"difficulty":"normal", "seed":305}}
	check(worker.submit(request), "worker accepts first request")
	request.options.seed = 999
	check(wait_completed(worker), "worker completes first request")
	check(worker.is_busy() and not worker.submit({"kind":"new_run"}), "worker unpolled response stays busy")
	var reply: Dictionary = worker.poll()
	check(not reply.is_empty() and reply.result.ok and reply.save.state.seed == 305, "worker copies submitted request")
	check(not worker.is_busy() and worker.poll().is_empty(), "worker poll consumes response exactly once")
	if not reply.is_empty(): reply.save.state.seed = 888
	check(worker.submit({"kind":"step", "atMs":0}), "worker accepts after poll")
	check(wait_completed(worker), "worker completes followup")
	reply = worker.poll()
	check(not reply.is_empty() and reply.result.ok and reply.save.state.seed == 305, "worker response is detached from authority")
	worker.stop()
	worker.stop()
	check(not worker.is_busy() and worker.poll().is_empty() and not worker.submit({"kind":"step", "atMs":0}), "worker stop is idempotent and rejects requests")
	worker.start(content)
	check(worker.submit({"kind":"new_run", "options":{"seed":306}}) and wait_completed(worker), "worker restarts after stop")
	reply = worker.poll()
	check(not reply.is_empty() and reply.result.ok and reply.save.state.seed == 306, "worker restart has a fresh service")
	worker.stop()

func run() -> void:
	# Candidate source lives outside res:// during isolated review. Avoid
	# colliding with the production global class while compiling the same code.
	Worker = GDScript.new()
	Worker.source_code = FileAccess.get_file_as_string(source + "battle_worker.gd").replace("class_name TnBattleWorker", "")
	var status: Error = Worker.reload()
	check(status == OK, "worker source compiles")
	if status != OK: quit(1); return
	Clock = load(source + "battle_clock.gd")
	check(Clock != null and Clock.can_instantiate(), "clock source compiles")
	if Clock == null or not Clock.can_instantiate(): quit(1); return
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/concept-v22.json"))
	test_clock()
	test_requests(content)
	test_worker(content)
	var report: Dictionary = {"passed":failures.is_empty(), "checks":checks, "failures":failures}
	if not report_path.is_empty():
		var file := FileAccess.open(report_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  ")); file.close()
	print(JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
