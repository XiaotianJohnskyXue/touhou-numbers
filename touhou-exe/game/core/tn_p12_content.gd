class_name TnP12Content
extends RefCounted
const POOLS = preload("tn_start_pools.gd")
const W = preload("tn_p13_content.gd")
const EXTENSION = "tn-random-origin-bomb-intent-1"

static func fingerprint() -> Dictionary:
	return {"id":EXTENSION,"originPools":POOLS.POOLS,"bomb":"all-enemy-phase-origin-no-cooldown","intents":"current-board-next-activation-first-action"}

static func origin(phase_id: String, index: int) -> Dictionary:
	var row: Dictionary=W.START_POOLS[phase_id][index].duplicate(true)
	row.phaseId=phase_id
	row.poolIndex=index
	row.mode="pool"
	return row

static func valid_origin(value: Variant, phase_id: String, fixed: Dictionary) -> bool:
	if not value is Dictionary or value.size()!=5 or not value.has_all(["phaseId","poolIndex","mode","playerStarts","enemyStarts"]): return false
	if value.phaseId!=phase_id or not value.mode is String: return false
	if not value.poolIndex is int and not value.poolIndex is float: return false
	if not is_finite(float(value.poolIndex)) or floor(float(value.poolIndex))!=float(value.poolIndex): return false
	if value.mode=="legacy-fixed": return value.poolIndex==-1 and value.playerStarts==fixed.playerStarts and value.enemyStarts==fixed.enemyStarts
	if value.mode!="pool" or not W.START_POOLS.has(phase_id) or value.poolIndex<0 or value.poolIndex>=W.START_POOLS[phase_id].size(): return false
	var expected: Dictionary=W.START_POOLS[phase_id][int(value.poolIndex)]
	return value.playerStarts==expected.playerStarts and value.enemyStarts==expected.enemyStarts
