extends RefCounted
## P17 changes only the first spell's name and the last main Yakumo spell.
## Pointer transforms are presentation state, never part of numeric simulation.
const PRIOR = preload("tn_p16_content.gd")
const EXTENSION = "tn-nested-boundary-1"
const PHASE_ID = "yakumo-s3"
const NOTICE = "四重结界 · 外层内方向反转180°，进入内层恢复正常；框外也正常，可保持拖线穿过结界"
static var ENCOUNTERS: Array = _encounters()
static var EXTRA_ENCOUNTERS: Array = PRIOR.EXTRA_ENCOUNTERS.duplicate(true)

static func _encounters() -> Array:
	var rows: Array = PRIOR.ENCOUNTERS.duplicate(true)
	var first: Dictionary = rows[4].spells[1]
	assert(first.id == "yakumo-s1")
	first.name = "境符「二次元与三次元的界线」"
	first.originalName = "境符「二次元と三次元の境界」"
	first.sourceWork = "东方萃梦想／东方绯想天"
	first.sourceTitle = "THBWiki · 二次元与三次元的界线"
	first.sourceUrl = "https://thwiki.cc/二次元与三次元的界线"
	var spell: Dictionary = rows[4].spells[5]
	assert(spell.id == PHASE_ID)
	spell.name = "境符「四重结界」"
	spell.originalName = "境符「四重結界」"
	spell.spellOwner = "八云紫"
	spell.sourceWork = "东方永夜抄（自机符卡）"
	spell.sourceTitle = "THBWiki · 四重结界"
	spell.sourceUrl = "https://thwiki.cc/四重结界"
	spell.mechanic = "nestedBoundary"
	spell.mechanics = ["nestedBoundary"]
	spell.description = "两层回字形结界围住操作区：框外正常，进入外框后鼠标移动方向反转180°，进入内框后恢复正常；穿出各框时按当前所在区域切换。边框可穿越，拖动中的数式保持连接。本符不叠加中线阻挡、左右传送、境界借数、数字交换或式神传令；人物目标、起点、运算与冷却保持。鼠标机制为本作改编。"
	spell.purpose = "在正常与反向的两个区域之间控制拖线，用清楚的框线和光标反馈辨认当前方向。"
	return rows

static func fingerprint() -> Dictionary:
	return {"id":EXTENSION,"firstSpell":ENCOUNTERS[4].spells[1],"nestedSpell":ENCOUNTERS[4].spells[5],"pointerModes":["normal","inverted-180","normal"],"mouseState":"client-only"}

static func upgrade(state: Dictionary) -> bool:
	# Caller first validates through the exact frozen P16 migration chain.
	if state.get("campaign","main") == "extra" or state.get("stage") != 4 or state.get("spellIndex") != 5: return false
	state.battle.mechanics = ["nestedBoundary"]
	state.battle.spellState.erase("gap")
	state.battle.spellState.erase("relay")
	var removed_queue: bool = state.queuedOperation != null and state.queuedOperation.action.source == "boundary"
	if removed_queue: state.queuedOperation = null
	return removed_queue
