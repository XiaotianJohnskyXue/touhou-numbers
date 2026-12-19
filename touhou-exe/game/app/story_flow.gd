class_name TnStoryFlow
extends RefCounted
## Runtime ledger; no battle state, no invented combat events.
var scenes: Dictionary = {}
var actors: Dictionary = {}
var directions: Dictionary = {}
var routes: Array = []
var run_id: String = ""
var practice: bool = false
var campaign: String = "main"
var completed: Array = []
var pending: Array = []
var playing: String = ""
var revealed: bool = false
var practice_context: Dictionary = {}

func configure(story: Dictionary, routing: Dictionary, staging: Dictionary) -> void:
	actors = story.get("actors", {}).duplicate(true)
	for scene: Dictionary in story.get("scenes", []):
		scenes[str(scene.id)] = scene.duplicate(true)
	for scene: Dictionary in staging.get("scenes", []):
		directions[str(scene.sceneId)] = scene.duplicate(true)
	routes = routing.get("routes", []).duplicate(true)

func begin(id: String, is_practice: bool, run_campaign: String = "main", context: Dictionary = {}) -> void:
	run_id = id
	practice = is_practice
	campaign = run_campaign
	completed.clear()
	pending.clear()
	playing = ""
	revealed = false
	practice_context = {"stage":int(context.get("stage",0)),"spellIndex":int(context.get("spellIndex",0)),"practiceMode":str(context.get("practiceMode","stage"))} if practice and not context.is_empty() else {}
	if not practice:
		_trigger("root_lifecycle", "new_extra_run_ready" if campaign == "extra" else "new_main_run_ready", {"practice": false})
	elif campaign == "main" and not practice_context.is_empty():
		var stage := int(context.get("stage", 0))
		_enqueue("stage%d_intro" % (stage + 1))
		# A late spell still introduces characters who join during the stage.
		# Other spells' instruction scenes are not prerequisites for this spell.
		if context.get("practiceMode", "stage") == "spell":
			for route: Dictionary in routes:
				var trigger: Dictionary = route.get("trigger", {})
				var match_row: Dictionary = trigger.get("match", {})
				var scene_id := str(route.get("sceneId", ""))
				if route.get("enabled", false) and route.get("flow") == campaign and trigger.get("kind") == "spellStart" and match_row.get("stageIndex") == stage and int(match_row.get("spellIndex", 999)) < int(context.get("spellIndex", 0)) and not scene_id.begins_with("spell_intro_"):
					_enqueue(scene_id)
			_trigger("public_event", "spellStart", {"stageIndex":stage,"spellIndex":int(context.get("spellIndex",0)),"practice":false})

func _enqueue(id: String) -> void:
	if scenes.has(id) and not id in completed and not id in pending and id != playing:
		pending.append(id)

func consume_events(events: Array) -> void:
	if practice and practice_context.is_empty():
		return
	for event: Dictionary in events:
		var run: Dictionary = event.get("snapshot", {}).get("run", {})
		if bool(run.get("practice", true)) != practice or str(run.get("campaign", "main")) != campaign:
			continue
		var stage := int(run.get("stage", -1))
		if int(event.get("details", {}).get("stage", stage)) != stage:
			continue
		if practice and stage != int(practice_context.get("stage", -1)):
			continue
		_trigger("public_event", str(event.get("kind", "")), {"stageIndex":stage,"spellIndex":int(run.get("spellIndex", -1)),"practice":false})
		# The core ends Spell Practice before emitting stageClear. Only the
		# final spell gets that stage's outro; earlier cards do not reveal it.
		if practice and event.get("kind") == "victory" and practice_context.get("practiceMode") == "spell":
			_trigger("public_event", "stageClear", {"stageIndex":stage,"spellIndex":int(run.get("spellIndex", -1)),"practice":false})

func _trigger(source: String, kind: String, context: Dictionary) -> void:
	for route: Dictionary in routes:
		if not bool(route.get("enabled", false)) or route.get("flow", "") != campaign:
			continue
		var trigger: Dictionary = route.get("trigger", {})
		if trigger.get("source", "") != source or trigger.get("kind", "") != kind:
			continue
		var matches := true
		for key: String in trigger.get("match", {}):
			if context.get(key) != trigger.match[key]:
				matches = false
		if matches:
			var id := str(route.get("sceneId", ""))
			_enqueue(id)

func has_story() -> bool:
	return not playing.is_empty() or not pending.is_empty()

func next_scene() -> Dictionary:
	if playing.is_empty() and not pending.is_empty():
		playing = str(pending.pop_front())
	return scenes.get(playing, {}).duplicate(true)

func playback_actors() -> Dictionary:
	var result: Dictionary = actors.duplicate(true)
	for id: String in directions.get(playing, {}).get("actorsForPlayback", {}):
		if result.has(id):
			result[id]["displayName"] = directions[playing].actorsForPlayback[id].get("displayName", result[id].get("displayName", id))
	return result

func finish(id: String) -> bool:
	if id != playing or playing.is_empty():
		return false
	completed.append(id)
	playing = ""
	if id == "stage6_clear":
		revealed = true
	if not practice or id == "stage6_clear":
		_trigger("dialogue_signal", "scene_finished", {"sceneId":id})
	return true

func export_ledger() -> Dictionary:
	return {"runInstanceId":run_id,"practice":practice,"campaign":campaign,"completed":completed.duplicate(),"pending":pending.duplicate(),"playing":playing,"revealed":revealed,"practiceContext":practice_context.duplicate(true)}

func import_ledger(value: Dictionary) -> bool:
	if not value.get("runInstanceId") is String or not value.get("completed") is Array or not value.get("pending") is Array or not value.get("playing") is String or not value.get("practice") is bool or not value.get("revealed") is bool:
		return false
	if value.runInstanceId.is_empty() or value.runInstanceId.length() > 128 or value.revealed != ("stage6_clear" in value.completed):
		return false
	var saved_campaign := str(value.get("campaign", "main"))
	if saved_campaign not in ["main", "extra"] or (saved_campaign == "extra" and value.revealed):
		return false
	var all_ids: Array = value.completed + value.pending
	if not value.playing.is_empty():
		all_ids.append(value.playing)
	var context: Variant = value.get("practiceContext", {})
	if not context is Dictionary: return false
	if value.practice and not all_ids.is_empty():
		if saved_campaign != "main" or context.get("practiceMode", "") not in ["stage", "spell"] or int(context.get("stage", -1)) not in range(6): return false
	var seen: Dictionary = {}
	for id: Variant in all_ids:
		if not id is String or not scenes.has(id) or (id.begins_with("extra_") != (saved_campaign == "extra")) or seen.has(id):
			return false
		seen[id] = true
	run_id = value.runInstanceId
	practice = value.practice
	practice_context = context.duplicate(true)
	campaign = saved_campaign
	completed = value.completed.duplicate()
	pending = value.pending.duplicate()
	if not value.playing.is_empty():
		pending.push_front(value.playing)
	playing = ""
	revealed = value.revealed
	return true
