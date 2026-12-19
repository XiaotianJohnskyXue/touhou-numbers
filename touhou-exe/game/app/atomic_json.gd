extends RefCounted
## Checked same-directory JSON replacement shared by save/settings/results.
## No directories, backup rotation or migration policies are inferred here.

func write_json(path: String, data: Dictionary) -> Dictionary:
	var temporary: String = path + ".tmp"
	var serialized: String = JSON.stringify(data)
	var code: Error = _write_temporary(temporary, serialized)
	if code != OK:
		return _failure("write", code, "写入失败，原文件保持。")
	if FileAccess.file_exists(path):
		code = _copy(path, path + ".bak")
		if code != OK:
			return _failure("backup", code, "备份失败，原文件保持。")
	code = _replace(temporary, path)
	if code != OK:
		return _failure("replace", code, "替换失败，原文件保持。")
	return {"ok": true, "stage": "complete", "code": OK, "message": ""}

func _write_temporary(path: String, serialized: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(serialized)
	file.flush()
	var code: Error = file.get_error()
	var expected_bytes: int = serialized.to_utf8_buffer().size()
	if code == OK and file.get_length() != expected_bytes:
		code = ERR_FILE_CANT_WRITE
	file.close()
	return code

func _copy(from: String, to: String) -> Error:
	return DirAccess.copy_absolute(from, to)

func _replace(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)

func _failure(stage: String, code: Error, message: String) -> Dictionary:
	return {"ok": false, "stage": stage, "code": code, "message": message}
