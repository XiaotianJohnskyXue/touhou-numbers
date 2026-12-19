extends SceneTree
const Writer = preload("res://app/atomic_json.gd")

class FaultWriter extends Writer:
	var fail_stage: String = ""
	var copied: int = 0
	var replaced: int = 0
	func _write_temporary(path: String, serialized: String) -> Error:
		if fail_stage == "write":
			# Simulate a truncated temp file. A completed open is not proof of a completed write.
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_string("{")
				file.close()
			return ERR_FILE_CANT_WRITE
		return super._write_temporary(path, serialized)
	func _copy(from: String, to: String) -> Error:
		copied += 1
		if fail_stage == "backup": return ERR_FILE_CANT_WRITE
		return super._copy(from, to)
	func _replace(from: String, to: String) -> Error:
		replaced += 1
		if fail_stage == "replace": return ERR_FILE_CANT_WRITE
		return super._replace(from, to)

var checks: Array = []
var failures: Array = []

func _initialize() -> void:
	call_deferred("run")

func check(label: String, value: bool) -> void:
	checks.append({"name": label, "passed": value})
	if not value:
		failures.append(label)
		push_error(label)

func run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Provide an absolute isolated output directory")
		quit(2)
		return
	var directory: String = args[0].path_join("atomic-json-" + str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(directory)
	var path: String = directory.path_join("save.json")
	var original: Dictionary = {"message": "中文和UTF-8 ❤", "score": 10}
	var changed: Dictionary = {"message": "新版本", "score": 20}
	var writer = Writer.new()
	check("first write", writer.write_json(path, original).ok)
	var parsed_original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check("valid unicode JSON", parsed_original.message == original.message and int(parsed_original.score) == original.score)
	check("no backup required for first write", not FileAccess.file_exists(path + ".bak"))
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	for stage: String in ["write", "backup", "replace"]:
		var faulty := FaultWriter.new()
		faulty.fail_stage = stage
		var result: Dictionary = faulty.write_json(path, changed)
		check(stage + "/reports failure", not result.ok and result.stage == stage)
		check(stage + "/retains original bytes", FileAccess.get_file_as_bytes(path) == bytes)
		check(stage + "/replacement only attempted after backup", faulty.replaced == (1 if stage == "replace" else 0))
		if stage == "write": check("write failure does not touch backup", faulty.copied == 0)
	check("successful replacement after failed attempt", writer.write_json(path, changed).ok)
	check("backup is exact former file", FileAccess.get_file_as_bytes(path + ".bak") == bytes)
	var parsed_new: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check("new JSON persisted", parsed_new.message == changed.message and int(parsed_new.score) == changed.score)
	check("temporary consumed by rename", not FileAccess.file_exists(path + ".tmp"))
	# Also exercise an actual IO error instead of only simulated errors.
	var missing_parent: String = directory.path_join("not-created/save.json")
	var rejected: Dictionary = writer.write_json(missing_parent, changed)
	check("missing parent rejected", not rejected.ok and rejected.stage == "write")
	check("writer does not create unrequested paths", not FileAccess.file_exists(missing_parent))
	var report := FileAccess.open(args[0].path_join("atomic-json.json"), FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks": checks, "failures": failures, "passed": failures.is_empty()}, "  "))
	report.close()
	print("ATOMIC_JSON_P303: %d checks / %d failures" % [checks.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)
