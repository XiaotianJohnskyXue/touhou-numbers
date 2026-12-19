extends RefCounted
## The portal is a UI permutation. Numeric values and owners never change places.
const PRIOR = preload("tn_p17_content.gd")
const POOLS = preload("tn_p13_content.gd")
const EXTENSION = "tn-paired-portals-1"
const NOTICE = "神隐 · 同色门户两端互换所指；四个数字与两个算符开场随机配对，本符固定，公共1不入门"
const NEW_POOLS: Dictionary = {"yakumo-n4": [{"playerStarts": [[6, 7]], "enemyStarts": [[5, 10], [6, 15], [6, 14]]}, {"playerStarts": [[3, 8]], "enemyStarts": [[4, 11], [5, 14], [9, 17]]}, {"playerStarts": [[4, 4]], "enemyStarts": [[2, 11], [5, 13], [9, 17]]}, {"playerStarts": [[5, 8]], "enemyStarts": [[1, 10], [4, 12], [6, 13]]}, {"playerStarts": [[4, 4]], "enemyStarts": [[3, 11], [5, 12], [7, 13]]}, {"playerStarts": [[6, 6]], "enemyStarts": [[5, 9], [5, 13], [6, 17]]}, {"playerStarts": [[3, 3]], "enemyStarts": [[4, 9], [5, 14], [9, 17]]}, {"playerStarts": [[4, 8]], "enemyStarts": [[1, 10], [4, 15], [5, 13]]}], "yakumo-s4": [{"playerStarts": [[4, 4]], "enemyStarts": [[3, 11], [9, 15], [11, 15]]}, {"playerStarts": [[3, 6]], "enemyStarts": [[6, 10], [6, 15], [11, 19]]}, {"playerStarts": [[2, 4]], "enemyStarts": [[3, 10], [7, 13], [10, 17]]}, {"playerStarts": [[5, 4]], "enemyStarts": [[4, 10], [7, 17], [11, 17]]}, {"playerStarts": [[6, 4]], "enemyStarts": [[5, 11], [5, 17], [9, 17]]}, {"playerStarts": [[2, 4]], "enemyStarts": [[4, 13], [7, 15], [9, 15]]}, {"playerStarts": [[4, 6]], "enemyStarts": [[5, 9], [9, 15], [9, 19]]}, {"playerStarts": [[6, 7]], "enemyStarts": [[7, 10], [6, 14], [11, 19]]}]}
static var ENCOUNTERS: Array = _encounters()
static var EXTRA_ENCOUNTERS: Array = PRIOR.EXTRA_ENCOUNTERS.duplicate(true)
static var START_POOLS: Dictionary = _pools()
static func _encounters() -> Array:
	var rows: Array=PRIOR.ENCOUNTERS.duplicate(true)
	var nonspell: Dictionary=rows[4].spells[4].duplicate(true)
	nonspell.id="yakumo-n4";nonspell.purpose="撤去方向结界，在新一组起点上准备辨认门户。"
	var spell: Dictionary=rows[4].spells[5].duplicate(true)
	spell.id="yakumo-s4";spell.name="罔两「八云紫的神隐」"
	spell.originalName="罔両「八雲紫の神隠し」";spell.sourceWork="东方妖妖梦（Phantasm）"
	spell.sourceTitle="THBWiki · 八云紫的神隐";spell.sourceUrl="https://thwiki.cc/八云紫的神隐"
	spell.mechanic="portals";spell.mechanics=["portals"]
	spell.description="开场选四个不同数字位置（敌我均可，不含公共1）与两个不同算符，随机组成橙、蓝、紫三对门户。操作任意一端，实际指向同色另一端；数字可以与算符配对。整个符卡配对固定，封存、复位与BOMB不重配。按门户另一端的内容选择来源、算符、落点；实际运算、所属阵营和目标保持。门户玩法为本作改编。"
	spell.purpose="先认同色另一端，再决定从哪里起手、经过哪里运算、把数写给谁。"
	rows[4].spells.append_array([nonspell,spell])
	return rows
static func _pools() -> Dictionary:
	var rows: Dictionary=POOLS.START_POOLS.duplicate(true)
	rows["yakumo-n4"]=NEW_POOLS["yakumo-n4"].duplicate(true)
	rows["yakumo-s4"]=NEW_POOLS["yakumo-s4"].duplicate(true)
	return rows
static func origin(phase_id: String,index: int) -> Dictionary:
	var row: Dictionary=START_POOLS[phase_id][index].duplicate(true)
	row.phaseId=phase_id;row.poolIndex=index;row.mode="pool"
	return row
static func valid_origin(value: Variant,phase_id: String,fixed: Dictionary) -> bool:
	if not value is Dictionary or value.size()!=5 or not value.has_all(["phaseId","poolIndex","mode","playerStarts","enemyStarts"]):return false
	if value.phaseId!=phase_id or not value.mode is String or not (value.poolIndex is int or value.poolIndex is float):return false
	if not is_finite(float(value.poolIndex)) or floor(float(value.poolIndex))!=float(value.poolIndex):return false
	if value.mode=="legacy-fixed":return value.poolIndex==-1 and value.playerStarts==fixed.playerStarts and value.enemyStarts==fixed.enemyStarts
	if value.mode!="pool" or not START_POOLS.has(phase_id) or value.poolIndex<0 or value.poolIndex>=START_POOLS[phase_id].size():return false
	var expected: Dictionary=START_POOLS[phase_id][int(value.poolIndex)]
	return value.playerStarts==expected.playerStarts and value.enemyStarts==expected.enemyStarts
static func fingerprint() -> Dictionary:
	return {"id":EXTENSION,"newPhases":ENCOUNTERS[4].spells.slice(6),"newPools":{"yakumo-n4":START_POOLS["yakumo-n4"],"yakumo-s4":START_POOLS["yakumo-s4"]},"portals":"seeded-involution-4-hands-2-ops-fixed-v1"}
