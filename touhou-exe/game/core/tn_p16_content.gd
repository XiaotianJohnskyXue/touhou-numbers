extends RefCounted
## Main fifth-stage first spell only. Mouse geometry is enforced by the client.
const PRIOR = preload("tn_p13_content.gd")
const EXTENSION = "tn-periodic-boundary-1"
const PHASE_ID = "yakumo-s1"
const NOTICE = "境界 · 中线不能穿越；移到左右外缘，从另一侧同高位置继续连线"
static var ENCOUNTERS: Array = _encounters()
static var EXTRA_ENCOUNTERS: Array = PRIOR.EXTRA_ENCOUNTERS.duplicate(true)

static func _encounters() -> Array:
	var rows: Array = PRIOR.ENCOUNTERS.duplicate(true)
	var spell: Dictionary = rows[4].spells[1]
	assert(spell.id == PHASE_ID)
	spell.mechanic = "periodicBoundary"
	spell.mechanics = ["periodicBoundary"]
	spell.description = "中央境界隔开左右：灵梦左右手分居两侧，橙与紫各居一侧，蓝的两只手跨居两侧。鼠标不能穿越中央境界；拖到左右外缘会从另一侧同高处继续连线。双方仍按原目标与冷却运算；本符不再提供境界借数或交换数字。"
	spell.purpose = "绕行相连的左右外缘选择来源、算符与目标，学会保持拖拽穿过境界。"
	return rows

static func fingerprint() -> Dictionary:
	return {"id":EXTENSION,"phase":ENCOUNTERS[4].spells[1],"topology":"horizontal-periodic-center-wall","mouseState":"client-only"}

static func upgrade(state: Dictionary) -> bool:
	# Already validated against an exact frozen fingerprint before entering here.
	if state.get("campaign","main") == "extra" or state.get("stage") != 4 or state.get("spellIndex") != 1: return false
	state.battle.mechanics = ["periodicBoundary"]
	state.battle.spellState.erase("gap")
	var removed_queue: bool = state.queuedOperation != null and state.queuedOperation.action.source == "boundary"
	if removed_queue: state.queuedOperation = null
	return removed_queue
