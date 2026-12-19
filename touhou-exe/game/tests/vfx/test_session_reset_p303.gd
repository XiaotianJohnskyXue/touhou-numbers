extends SceneTree
var checks := 0
var failures: Array = []
var counts: Array = []
var output := ""
var payload := ""

func _initialize() -> void:
	payload = OS.get_cmdline_user_args()[0]
	output = OS.get_cmdline_user_args()[1]
	call_deferred("run")

func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures.append(name)
		push_error(name)

func candidate(relative: String) -> GDScript:
	var source := FileAccess.get_file_as_string(payload.path_join(relative))
	var lines := PackedStringArray()
	for line: String in source.split("\n"):
		if not line.begins_with("class_name "): lines.append(line)
	var script := GDScript.new()
	script.source_code = '@warning_ignore_start("inference_on_variant")\n' + "\n".join(lines)
	check(script.reload() == OK, relative + " compiles")
	return script

func run() -> void:
	var original_fx = load("res://vfx/tn_fx_layer.gd").new()
	var original_view = load("res://ui/game_view.gd").new()
	for session in 4:
		for number in 1000:
			var event := {"id":"test-%s:%s" % [session,number], "kind":"auditNoop"}
			original_fx.play_event(event, {}, true)
			original_view.play_events([event])
		original_fx.cancel_all()
		counts.append({"afterSession":session+1,"fx":original_fx._seen.size(),"view":original_view._seen_events.size()})
	check(original_fx._seen.size()==4000 and original_view._seen_events.size()==4000, "baseline retains all four sessions")
	original_fx.free(); original_view.free()
	var fx = candidate("vfx/tn_fx_layer.gd").new()
	var view = candidate("ui/game_view.gd").new()
	for session in 4:
		for number in 1000:
			var event := {"id":"test-%s:%s" % [session,number], "kind":"auditNoop"}
			fx.play_event(event, {}, true); view.play_events([event])
		check(fx._seen.size()==1000 and view._seen_events.size()==1000, "current session only")
		fx.cancel_all()
		check(fx._seen.size()==1000, "ordinary cancellation preserves dedupe")
		fx.reset_session(); view.reset_session()
		check(fx._seen.is_empty() and view._seen_events.is_empty(), "session reset clears dedupe")
	fx.free();view.free()
	var impact = candidate("vfx/tn_impact_layer.gd").new()
	var children: Array = []
	for rel: String in ["vfx/tn_bomb_stage.gd","vfx/tn_memory_spark.gd","vfx/tn_time_stop_stage.gd"]:
		var layer = candidate(rel).new()
		layer._seen["test"] = true
		layer.cancel_all()
		check(layer._seen.size()==1, rel + " cancel retains dedupe")
		children.append(layer)
	impact._bomb=children[0];impact._memory=children[1];impact._time_stop=children[2]
	impact._last_event={"id":"old-snapshot"}
	impact.reset_session()
	for child in children:
		check(child._seen.is_empty(), "Impact propagates session reset")
		child.free()
	check(impact._last_event.is_empty(), "old debug snapshot released")
	impact.free()
	var f := FileAccess.open(output,FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":failures,"passed":failures.is_empty(),"baselineCounts":counts,"scope":"Standalone presentation components only; Main not started."},"  "))
	f.close()
	print("SESSION_RESET: %s checks / %s failures" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
