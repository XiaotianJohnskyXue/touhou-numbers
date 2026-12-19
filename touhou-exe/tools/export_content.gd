extends SceneTree
const E = preload("res://core/tn_engine.gd")
const D = preload("res://core/tn_p23_content.gd")
const C = preload("res://core/tn_content.gd")
const S = preload("res://core/tn_battle_service.gd")

func _initialize() -> void:
	var service := S.new()
	var campaigns: Dictionary = {}
	for campaign: String in ["main", "extra"]:
		var stages: Array = D.ENCOUNTERS if campaign == "main" else D.EXTRA_ENCOUNTERS
		var timings: Array = []
		for difficulty: String in (["easy", "normal", "hard", "lunatic"] if campaign == "main" else ["hard"]):
			for stage: int in stages.size():
				for phase: int in stages[stage].spells.size():
					var state: Dictionary = E.create_run({"campaign":campaign, "difficulty":difficulty, "seed":304})
					state.stage = stage
					state.spellIndex = phase
					state.erase("score")
					E.start_spell(state)
					var enemies: Array = []
					for unit: Dictionary in E.phase_units(state):
						var timing: Dictionary = E.enemy_timing(state, unit)
						enemies.append({"id":unit.id, "periodWallMs":C.to_wall_ms(timing.periodMs), "firstDelayWallMs":C.to_wall_ms(timing.firstDelayMs)})
					timings.append({"phaseId":stages[stage].spells[phase].id, "difficulty":difficulty, "limitWallMs":C.to_wall_ms(E.phase_limit(state)), "enemies":enemies})
		campaigns[campaign] = {"publicEntryEnabled":campaign == "main", "encounters":stages, "timings":timings, "extensions":E.extensions({"campaign":campaign})}
	var result := {"schema":"tn-current-content-1", "version":ProjectSettings.get_setting("application/config/version"), "mainFingerprint":service._content_fingerprint, "extraFingerprint":service._extra_content_fingerprint, "campaigns":campaigns, "startPools":D.START_POOLS, "note":"Generated from current engine. Timings use wall milliseconds. No historical runtime snapshot."}
	var output: String = OS.get_cmdline_user_args()[0]
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write current content: " + output)
		quit(1)
		return
	file.store_string(JSON.stringify(result, "  "))
	file.close()
	quit()
