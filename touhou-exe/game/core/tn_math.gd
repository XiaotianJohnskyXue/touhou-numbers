class_name TnMath
extends RefCounted

const C = preload("tn_content.gd")
const R = preload("tn_p09_content.gd")
const S = preload("tn_mechanics.gd")

static func copy(value: Variant) -> Variant:
	return value.duplicate(true) if value is Dictionary or value is Array else value

static func list_units(board: Dictionary, owner: String) -> Array:
	return board.playerUnits if owner == "player" else board.enemyUnits

static func goal_of(unit: Dictionary, hand: Dictionary) -> int:
	return int(hand.get("goal", unit.goal))

static func find_hand(board: Dictionary, id: Variant) -> Variant:
	if not id is String and not id is StringName:
		return null
	for owner: String in ["player", "enemy"]:
		for unit: Dictionary in list_units(board, owner):
			for hand: Dictionary in unit.hands:
				if hand.id == id:
					return {"owner": owner, "unit": unit, "hand": hand}
	return null

static func source_list(board: Dictionary, owner: String, extra: Array = [], unit_id: Variant = null) -> Array:
	var one: Dictionary = {"id": "one", "value": 1, "label": "公共1"}
	var mechanics: Array = board.get("mechanics", [])
	var unit: Variant = null
	for row: Dictionary in list_units(board, owner):
		if row.id == unit_id:
			unit = row
			break
	var character: Variant = unit.get("character", unit.id) if unit != null else null
	if owner == "enemy":
		var forced: Variant = S.enemy_source_override(board, unit_id)
		if forced != null:
			return forced
	if owner == "enemy" and character == "koishi" and mechanics.has("instinct"):
		return [one]
	var opponents: Array = list_units(board, "enemy" if owner == "player" else "player").duplicate()
	if owner == "enemy" and mechanics.has("shikigami"):
		var ally_id: Variant = {"chen": "ran", "ran": "yukari"}.get(character, null)
		if ally_id != null:
			for ally: Dictionary in board.enemyUnits:
				if ally.get("character", ally.id) == ally_id:
					opponents.append(ally)
					break
	var sources: Array = [one]
	for opponent: Dictionary in opponents:
		for hand: Dictionary in opponent.hands:
			if not hand.sealed:
				sources.append({"id": hand.id, "value": hand.value, "label": str(opponent.name) + "·" + str(hand.label)})
	sources.append_array(extra)
	return sources

static func raw_result(op: String, value: Variant, operand: Variant) -> Variant:
	if not _integer(value) or not _integer(operand):
		return NAN
	var a: int = int(value)
	var b: int = int(operand)
	match op:
		"add": return a + b
		"sub": return absi(a - b)
		"mul": return a * b
		"div":
			var low: int = mini(a, b)
			var high: int = maxi(a, b)
			return int(float(high) / float(low)) if low > 0 and high % low == 0 else NAN
	return NAN

static func op_result(op: String, value: Variant, operand: Variant) -> Variant:
	var raw: Variant = raw_result(op,value,operand)
	return int(raw) % R.MODULUS if _integer(raw) else NAN

static func action_value(board: Dictionary, owner: String, op: String, before: int, operand: int, source_id: String) -> Variant:
	return S.operation_value(board,owner,op,before,operand,source_id)

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floor(float(value)) == float(value)

static func valid_result(before: Variant, value: Variant) -> bool:
	return _integer(value) and value >= 0 and value <= R.MAX_VALUE and value != before

static func legal_operations(board: Dictionary, owner: String, unit_id: Variant = null, extra: Array = []) -> Array:
	var out: Array = []
	for unit: Dictionary in list_units(board, owner):
		if unit_id != null and unit.id != unit_id:
			continue
		var available: Array = source_list(board, owner, extra, unit.id)
		for hand: Dictionary in unit.hands:
			if hand.sealed:
				continue
			for op: String in C.OPERATIONS:
				for source: Dictionary in available:
					if valid_result(hand.value, action_value(board,owner,op,hand.value,source.value,source.id)):
						out.append({"type": "operate", "op": op, "source": source.id, "target": hand.id})
	return out

static func apply_operation(board: Dictionary, action: Dictionary, owner: String, extra: Array = []) -> Dictionary:
	var target: Variant = find_hand(board, action.get("target"))
	var source: Variant = null
	for row: Dictionary in source_list(board, owner, extra, target.unit.id if target != null else null):
		if row.id == action.get("source"):
			source = row
			break
	if action.get("type") != "operate" or target == null or target.owner != owner or target.hand.sealed or source == null:
		push_error("Illegal numeric operation")
		return {}
	var value: Variant = action_value(board,owner,str(action.get("op", "")),target.hand.value,source.value,source.id)
	if not valid_result(target.hand.value, value):
		push_error("Illegal numeric result")
		return {}
	var next: Dictionary = copy(board)
	var entry: Dictionary = find_hand(next, action.target)
	entry.hand.value = int(value)
	entry.hand.sealed = int(value) == goal_of(entry.unit, entry.hand)
	S.repair_lamp(next)
	return next

static func progress(board: Dictionary, owner: String) -> Dictionary:
	var sealed_count: int = 0
	var total: int = 0
	for unit: Dictionary in list_units(board, owner):
		for hand: Dictionary in unit.hands:
			total += 1
			if hand.sealed:
				sealed_count += 1
	return {"sealed": sealed_count, "total": total}

static func is_complete(board: Dictionary, owner: String) -> bool:
	var value: Dictionary = progress(board, owner)
	return value.total > 0 and value.sealed == value.total
