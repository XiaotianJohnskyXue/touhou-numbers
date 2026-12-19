extends SceneTree
const EngineRules = preload("res://core/tn_engine.gd")

func _initialize() -> void:
	var output := OS.get_cmdline_user_args()[0]
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file == null: quit(1); return
	file.store_string(JSON.stringify({
		"version":ProjectSettings.get_setting("application/config/version"),
		"ruleExtensions":EngineRules.extensions({"campaign":"main"}),
		"extraRuleExtensions":EngineRules.extensions({"campaign":"extra"}),
		"engineSha256":FileAccess.get_sha256("res://core/tn_engine.gd")
	}, "  "))
	file.close()
	quit()
