extends Control
## In-world portrait, anatomical attachment points and a bounded orbit of beads.
const ORB = preload("res://ui/hand_orb.gd")
const PORTRAIT_STATES = preload("res://ui/portrait_states.gd")
var portrait: TextureRect
var beads: Dictionary = {}
var anchors: Dictionary = {}
var clock_bar: ProgressBar
var clock_label: Label
var caption: Label
var placeholder_label: Label
var _unit: Dictionary = {}
var orbital_presentation:=false
var _player: bool = false
var _dense: bool = false
var _font: Font
var _resolver: Callable
var _texture_rect: Rect2
var _accent := Color("d9bc84")
var portrait_asset_id: String = ""
var portrait_metrics := {"requests":0,"textureChanges":0}
const CHARACTER_COLORS := {
 "reimu":"e5a89c", "marisa":"ead38c", "nitori":"9acbba", "reimu_true":"e5a89c", "robot_reimu":"c8c9dc", "rumia":"d9b678", "wriggle":"b6d88d", "cirno":"96dbe5", "utsuho":"b7d79d",
 "satori":"dda9cf", "koishi":"a9ceb0", "sakuya":"b6cbdc", "eirin":"c6bce3",
 "chen":"e8bf83", "ran":"e4d299", "yukari":"c8a7e1", "flandre":"eead9e", "mokou":"ffb17b"
}
const ATTACHMENTS := {
	"mokou": {"l":Vector2(0.75,0.51), "r":Vector2(0.18,0.30)},
	"robot_reimu": {"l":Vector2(0.75,0.51), "r":Vector2(0.28,0.31)},
	"reimu_true": {"l":Vector2(0.65,0.52), "r":Vector2(0.34,0.38)},
	"marisa": {"l":Vector2(0.80,0.34), "r":Vector2(0.26,0.47)},
	"nitori": {"l":Vector2(0.78,0.50), "r":Vector2(0.30,0.34)},
	"reimu": {"l":Vector2(0.65,0.52), "r":Vector2(0.34,0.38)},
	"wriggle": {"l":Vector2(0.80,0.52), "r":Vector2(0.19,0.44)},
	"rumia": {"l":Vector2(0.70,0.43), "r":Vector2(0.30,0.43)},
	"cirno": {"l":Vector2(0.78,0.50), "r":Vector2(0.23,0.50)},
	"utsuho": {"l":Vector2(0.68,0.51), "r":Vector2(0.26,0.52)},
	"satori": {"l":Vector2(0.64,0.54), "r":Vector2(0.36,0.23), "eye":Vector2(0.53,0.28)},
	"koishi": {"l":Vector2(0.65,0.47), "r":Vector2(0.36,0.36)},
	"sakuya": {"l":Vector2(0.71,0.49), "r":Vector2(0.30,0.48)},
	"eirin": {"l":Vector2(0.70,0.48), "r":Vector2(0.30,0.48)},
	"chen": {"l":Vector2(0.70,0.47), "r":Vector2(0.29,0.47)},
	"ran": {"l":Vector2(0.64,0.49), "r":Vector2(0.35,0.49)},
	"yukari": {"l":Vector2(0.70,0.48), "r":Vector2(0.30,0.48)},
	"flandre": {"l":Vector2(0.66,0.49), "r":Vector2(0.33,0.49)}
}

func configure(unit: Dictionary, player: bool, width: float, dense: bool, resolver: Callable, font: Font) -> void:
	_unit = unit.duplicate(true)
	_player = player
	_dense = dense
	_resolver = resolver
	_font = font
	_accent = Color(str(CHARACTER_COLORS.get(str(unit.get("character", "")), "d9bc84")))
	custom_minimum_size = Vector2(width, 254 if player else 306)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_SCALE
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	# The caller supplies the campaign before resolving an initial texture;
	# this also prevents a robot-neutral flash in a pre-reveal battle.
	if portrait.texture == null and str(_unit.get("character", "")) not in ["doll", "dream_number"]:
		placeholder_label = Label.new()
		placeholder_label.text = "图像不可用"
		placeholder_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		placeholder_label.add_theme_font_size_override("font_size", 16)
		placeholder_label.add_theme_color_override("font_color", Color("aab8c3"))
		placeholder_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(placeholder_label)
	for hand: Dictionary in unit.get("hands", []):
		var bead = ORB.new()
		bead.name = "Hand_" + str(hand.id)
		bead.configure(118.0 if dense else 140.0 if not player else 148.0, font, _accent)
		add_child(bead)
		beads[str(hand.id)] = bead
	caption = Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 18 if dense else 22)
	caption.add_theme_color_override("font_color", _accent)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	clock_bar = ProgressBar.new()
	clock_bar.show_percentage = false
	clock_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: String in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.17, 0.21, 0.24, 0.75) if key == "background" else _accent
		style.set_corner_radius_all(3)
		clock_bar.add_theme_stylebox_override(key, style)
	add_child(clock_bar)
	clock_label = Label.new()
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.add_theme_font_size_override("font_size", 16)
	clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clock_label)
	resized.connect(_layout)
	show_unit(unit)
	_layout.call_deferred()

func show_portrait(asset_id: String) -> void:
	if str(_unit.get("character", "")) == "dream_number":
		portrait.hide()
		if placeholder_label != null: placeholder_label.hide()
		return
	if portrait_asset_id == asset_id: return
	portrait_asset_id = asset_id
	portrait_metrics.requests += 1
	var asset: Variant = _resolver.call(asset_id) if _resolver.is_valid() else null
	if not asset is Texture2D:
		var neutral := PORTRAIT_STATES.neutral_for(asset_id)
		if not neutral.is_empty() and neutral != asset_id and _resolver.is_valid(): asset = _resolver.call(neutral)
	var texture: Texture2D = asset as Texture2D if asset is Texture2D else null
	if portrait.texture != texture:
		portrait.texture = texture
		portrait_metrics.textureChanges += 1
	if placeholder_label != null: placeholder_label.visible = texture == null
	# Texture changes never re-layout numbers, their anatomical anchors, clocks,
	# or the battlefield. AssetCatalog caches shared Flandre clone textures.
	queue_redraw()

func show_unit(unit: Dictionary) -> void:
	_unit = unit.duplicate(true)
	var sealed := 0
	for hand: Dictionary in unit.get("hands", []):
		if hand.get("sealed", false):
			sealed += 1
	caption.text = "%s  ·  封存 %d/%d" % [unit.get("name", ""), sealed, unit.get("hands", []).size()]
	caption.tooltip_text = ""
	if unit.get("presentationOnly",false):caption.text=str(unit.get("name",""))+" · 无意识蓄力"
	if str(unit.get("character", "")) in ["doll", "dream_number"]:
		caption.text = "布娃娃 · 数字可以改写" if unit.character == "doll" else ""
		clock_bar.hide()
		clock_label.hide()
	queue_redraw()

func _layout() -> void:
	# Fuji owns both the portrait and its hands while the group is orbiting.
	# A queued Container resize may run after the last battle tick (including
	# a paused or worker-busy frame); ordinary placement must not overwrite it.
	if portrait == null or orbital_presentation:
		return
	var image_height: float = 224.0 if _player else 280.0
	var image_top: float = -14.0 if _player else -18.0
	var image_width: float = image_height if str(_unit.get("character",""))=="doll" else image_height * 2.0 / 3.0
	_texture_rect = Rect2(Vector2((size.x - image_width) * 0.5, image_top), Vector2(image_width, image_height))
	portrait.position = _texture_rect.position
	portrait.size = _texture_rect.size
	if placeholder_label != null:
		placeholder_label.position = Vector2(size.x * 0.5 - 55, 70)
		placeholder_label.size = Vector2(110, 26)
	var character := str(_unit.get("character", _unit.get("id", "")))
	var positions: Dictionary = ATTACHMENTS.get(character, {"l":Vector2(0.66,0.46), "r":Vector2(0.34,0.46)})
	anchors.clear()
	for hand: Dictionary in _unit.get("hands", []):
		var id := str(hand.id)
		var part := "eye" if id.ends_with("eye") else "l" if id.ends_with("-l") else "r"
		var orb = beads[id]
		var radius: float = orb.size.x * 0.5
		var center: Vector2
		if part == "eye":
			# Above the head, linked to the actual third eye on Satori's chest.
			orb.configure(108.0, _font, Color("d7a5df"))
			radius = orb.size.x * 0.5
			center = Vector2(size.x * 0.5 - 118, 48)
		else:
			var offset := minf(size.x * 0.5 - radius - 6, 184.0 if _player else 168.0)
			var height := 117.0 if _player else 185.0
			# Slight vertical offset follows the arms without changing the enemy/operator/player axis.
			if not _dense:
				height += -9.0 if part == "r" else 7.0
			center = Vector2(size.x * 0.5 + offset * (1 if part == "l" else -1), height)
		orb.position = center - orb.size * 0.5
		anchors[id] = _texture_rect.position + _texture_rect.size * Vector2(positions.get(part, Vector2(0.52,0.31)))
	caption.position = Vector2(0, size.y - 45)
	caption.size = Vector2(size.x, 28)
	clock_bar.position = Vector2(size.x * 0.20, size.y - 20)
	clock_bar.size = Vector2(maxf(1, size.x * 0.60), 4)
	clock_label.position = Vector2(0, size.y - 17)
	clock_label.size = Vector2(size.x, 22)
	queue_redraw()

func _draw() -> void:
	if portrait == null:
		return
	if str(_unit.get("character", "")) == "dream_number": return
	if str(_unit.get("character", "")) == "doll" and portrait.texture == null: _draw_doll()
	var halo := _texture_rect.get_center() if orbital_presentation else Vector2(size.x * 0.5, 123.0 if _player else 135.0)
	var radius := _texture_rect.size.y*.44 if orbital_presentation else 108.0 if _player else 126.0
	draw_circle(halo, radius, Color(_accent, 0.045), true)
	draw_arc(halo, radius, PI * 0.10, PI * 0.90, 80, Color(_accent, 0.20), 1.0, true)
	draw_arc(halo, radius, PI * 1.10, PI * 1.90, 80, Color(_accent, 0.20), 1.0, true)
	for id: String in anchors:
		var bead: Control = beads[id]
		var center := bead.position + bead.size * 0.5
		var anchor: Vector2 = anchors[id]
		var direction := (anchor - center).normalized()
		var edge := center + direction * (bead.size.x * 0.5 - 5)
		draw_line(anchor, edge, Color(_accent, 0.20), 5.0, true)
		draw_line(anchor, edge, Color(_accent, 0.80), 1.2, true)
		draw_circle(anchor, 3.0, _accent, true)
	if portrait_asset_id.begins_with("portrait_robot_reimu_"):
		# A distinct robot portrait; circuit brackets remain presentation only.
		var robot_rect := _texture_rect.grow(7.0)
		for corner: Vector2 in [robot_rect.position, Vector2(robot_rect.end.x, robot_rect.position.y), robot_rect.end, Vector2(robot_rect.position.x, robot_rect.end.y)]:
			var direction := (robot_rect.get_center() - corner).sign()
			draw_line(corner,corner + Vector2(17.0 * direction.x,0),Color("aacdde"),1.5,true)
			draw_line(corner,corner + Vector2(0,17.0 * direction.y),Color("aacdde"),1.5,true)
	if portrait.texture == null and str(_unit.get("character", "")) not in ["doll", "dream_number"]:
		# Explicitly unfinished art: an abstract figure, never another character's face.
		var center := _texture_rect.get_center()
		draw_circle(Vector2(center.x, _texture_rect.position.y + 35), 20, Color(0.6,0.7,0.8,0.25))
		draw_line(Vector2(center.x, _texture_rect.position.y + 60), Vector2(center.x, _texture_rect.end.y - 15), Color(0.6,0.7,0.8,0.25), 26, true)

func _draw_doll() -> void:
	# Soft cloth silhouette and stitched seams, drawn once per state/size change.
	var c := Vector2(size.x * .5, 110)
	var cloth := Color("dec8a3")
	draw_circle(c + Vector2(-48,-46),23,Color("a88872"))
	draw_circle(c + Vector2(48,-46),23,Color("a88872"))
	draw_circle(c + Vector2(0,70),49,cloth)
	draw_circle(c + Vector2(-51,67),24,cloth)
	draw_circle(c + Vector2(51,67),24,cloth)
	draw_circle(c + Vector2(-26,114),26,Color("aa826b"))
	draw_circle(c + Vector2(26,114),26,Color("aa826b"))
	draw_circle(c,59,cloth)
	for x: float in [-22,22]:
		draw_circle(c+Vector2(x,-6),9,Color("3f353b"))
		draw_line(c+Vector2(x-3,-9),c+Vector2(x+3,-3),Color("dfcfbc"),2,true)
		draw_line(c+Vector2(x+3,-9),c+Vector2(x-3,-3),Color("dfcfbc"),2,true)
	draw_arc(c+Vector2(0,12),17,.2,PI-.2,20,Color("755441"),3,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,48),c+Vector2(-27,36),c+Vector2(-27,61)]),Color("b25269"))
	draw_colored_polygon(PackedVector2Array([c+Vector2(0,48),c+Vector2(27,36),c+Vector2(27,61)]),Color("b25269"))
	for i: int in 7: draw_line(c+Vector2(-4,68+i*7),c+Vector2(4,68+i*7),Color("95765d"),2,true)
