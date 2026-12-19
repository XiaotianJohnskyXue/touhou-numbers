class_name TnBattleBackdrop
extends Control
## Mount below the game UI. Darkness is atmosphere; hidden numbers stay the UI's job.

var _resolver: Callable
var _image: TextureRect
var _shade: ColorRect
var _missing_label: Label
var _asset_id: String = ""
var _warned: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image = TextureRect.new()
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_image)
	_shade = ColorRect.new()
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.015, 0.025, 0.07, 0.22)
	_shade.visible = false
	add_child(_shade)
	_missing_label = Label.new()
	_missing_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_missing_label.position = Vector2(24, 24)
	_missing_label.add_theme_font_size_override("font_size", 18)
	add_child(_missing_label)

func bind_assets(resolver: Callable) -> void:
	_resolver = resolver
	_warned.clear()
	if not _asset_id.is_empty():
		_load_background(_asset_id)

func show_snapshot(snapshot: Dictionary) -> void:
	var run: Dictionary = snapshot.get("run", {})
	var stage := int(run.get("stage", -1))
	var asset_id := str({0:"bg_rumia",1:"bg_cirno",2:"bg_satori",3:"bg_sakuya",4:"bg_yakumo",5:"bg_flandre"}.get(stage, ""))
	if str(run.get("campaign", "main")) == "extra":
		asset_id = "bg_prologue_shrine" if stage == 0 else "bg_ending"
	if asset_id != _asset_id:
		_asset_id = asset_id
		_load_background(asset_id)
	var spell: Dictionary = snapshot.get("spell", {})
	_shade.visible = bool(spell.get("darkActive", false))

func _load_background(asset_id: String) -> void:
	var resource: Variant = null
	if _resolver.is_valid() and not asset_id.is_empty():
		resource = _resolver.call(asset_id)
	_image.texture = resource if resource is Texture2D else null
	_missing_label.visible = false
	_missing_label.text = ""
	if _image.texture == null and not asset_id.is_empty() and not _warned.has(asset_id):
		_warned[asset_id] = true
		push_warning("TnBattleBackdrop: missing/wrong-type " + asset_id)
