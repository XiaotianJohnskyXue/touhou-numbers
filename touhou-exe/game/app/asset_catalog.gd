class_name TnAssetCatalog
extends RefCounted
## Main-owned stable ID resolver. Planned assets never masquerade as completed art.
## Same-character expression fallback and explicit temporary stage sharing only.

var _entries: Dictionary = {}
var _aliases: Dictionary = {}
var _cache: Dictionary = {}
var _warned: Dictionary = {}


func load_catalog(path: String = "res://data/assets-manifest.json") -> Dictionary:
	_entries.clear()
	_aliases.clear()
	_cache.clear()
	if not FileAccess.file_exists(path):
		_warn_once("catalog:" + path, "Asset catalog missing: " + path)
		return {"ok": false, "error": "catalog_missing", "path": path}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.get("assets", null) is Array:
		_warn_once("catalog-format:" + path, "Invalid asset catalog: " + path)
		return {"ok": false, "error": "catalog_invalid", "path": path}
	var data: Dictionary = parsed
	for item: Variant in data["assets"]:
		if not item is Dictionary or str(item.get("id", "")).is_empty():
			return {"ok": false, "error": "asset_invalid", "path": path}
		var entry: Dictionary = item
		var asset_id: String = str(entry["id"])
		if _entries.has(asset_id):
			return {"ok": false, "error": "duplicate_asset", "id": asset_id}
		_entries[asset_id] = entry.duplicate(true)
	var raw_aliases: Variant = data.get("runtimeAliases", {})
	if raw_aliases is Dictionary:
		_aliases = raw_aliases.duplicate(true)
	return {"ok": true, "path": path, "assetCount": _entries.size(), "summary": data.get("summary", {}).duplicate(true)}


func resolve_asset(id: String) -> Resource:
	if id.is_empty():
		return null
	if _cache.has(id):
		return _cache[id] as Resource
	var resource: Resource = _resolve(id, [])
	_cache[id] = resource
	if resource == null:
		_warn_once("missing:" + id, "Asset unavailable; keeping explicit placeholder: " + id)
	return resource


func _resolve(id: String, visited: Array[String]) -> Resource:
	if visited.has(id) or visited.size() >= 5:
		return null
	visited.append(id)
	if _aliases.has(id):
		return _resolve(str(_aliases[id]), visited)
	var entry: Dictionary = _entries.get(id, {})
	if entry.is_empty():
		return null
	var status: String = str(entry.get("status", "planned"))
	var file: String = str(entry.get("file", ""))
	if status in ["ready", "temporary"] and not file.is_empty() and not file.contains("..") and not file.contains(":") and not file.begins_with("/"):
		var path: String = "res://" + file
		if ResourceLoader.exists(path):
			var loaded: Resource = ResourceLoader.load(path)
			if _matches_type(loaded, str(entry.get("type", ""))):
				return loaded
			_warn_once("type:" + id, "Asset has unexpected resource type: " + id)
	var fallback: String = str(entry.get("runtimeFallback", ""))
	if not fallback.is_empty():
		return _resolve(fallback, visited)
	if str(entry.get("type", "")) == "portrait":
		var character: String = str(entry.get("character", ""))
		var neutral_id: String = "portrait_" + character + "_neutral"
		if not character.is_empty() and id != neutral_id:
			return _resolve(neutral_id, visited)
	return null


func _matches_type(resource: Resource, kind: String) -> bool:
	if resource == null:
		return false
	match kind:
		"portrait", "prop", "background", "cutin", "ui_icon", "ui_panel", "ui_button":
			return resource is Texture2D
		"music", "sound":
			return resource is AudioStream
		"effect":
			return resource is PackedScene
		"font":
			return resource is Font
		"ui_theme":
			return resource is Theme
	return false


func _warn_once(key: String, message: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning("TnAssetCatalog: " + message)
