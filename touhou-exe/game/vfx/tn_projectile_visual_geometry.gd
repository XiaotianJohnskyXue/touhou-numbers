extends RefCounted
## Relative drawing geometry only; the core still supplies all collision hulls.
## A projectile translates for its lifetime, so its feathers/wing rings are fixed.
const MAX_ENTRIES := 32
var _entries: Dictionary = {}
var builds := 0

func clear() -> void:
	_entries.clear()

func retain(projectiles: Array) -> void:
	var active: Dictionary = {}
	for row: Dictionary in projectiles:
		active[str(row.get("id", ""))] = true
	for id: String in _entries.keys():
		if not active.has(id): _entries.erase(id)

func size() -> int:
	return _entries.size()

func geometry(row: Dictionary, height: float, bonus: bool, phoenix_shapes: Array) -> Dictionary:
	var id := str(row.get("id", ""))
	var kind := str(row.get("kind", ""))
	var angle := float(row.get("angle", 0))
	var cached: Dictionary = _entries.get(id, {})
	if not cached.is_empty() and cached.kind == kind and cached.angle == angle and cached.height == height and cached.bonus == bonus:
		return cached
	var result := {"kind": kind, "angle": angle, "height": height, "bonus": bonus}
	if kind == "butterfly":
		var wings: Array[Dictionary] = []
		var scale: float = 2.0 if bonus else 1.0
		for side: int in [-1, 1]:
			for upper: bool in [true, false]:
				var offset := Vector2(side * (.032 if upper else .022), -.010 if upper else .018)
				var radii := Vector2(.014, .017) if upper else Vector2(.012, .010)
				var rings: Array[PackedVector2Array] = []
				for factor: float in [1.0, .77, .43]:
					var points := PackedVector2Array()
					var radius := radii * factor
					for i: int in 24:
						var a: float = i * TAU / 24
						points.append((offset + Vector2(cos(a) * radius.x, sin(a) * radius.y)).rotated(angle) * scale * height)
					rings.append(points)
				wings.append({"rings": rings, "tip": offset.rotated(angle) * height * scale, "upper": upper})
		result.wings = wings
	elif kind == "phoenix":
		var feathers: Array[Dictionary] = []
		for shape: Dictionary in phoenix_shapes:
			var points: PackedVector2Array = shape.points.duplicate()
			for i: int in points.size(): points[i] = points[i].rotated(angle) * height
			feathers.append({"points": points, "color": shape.color})
		result.feathers = feathers
		var forward := Vector2.UP.rotated(angle)
		var side := forward.orthogonal()
		var unit := height * .055
		var body := PackedVector2Array()
		for i: int in 24:
			var a: float = i * TAU / 24
			body.append(-forward * unit * .12 + forward * cos(a) * unit * .48 + side * sin(a) * unit * .18)
		result.body = body
	if not _entries.has(id) and _entries.size() >= MAX_ENTRIES:
		_entries.erase(_entries.keys()[0])
	_entries[id] = result
	builds += 1
	return result
