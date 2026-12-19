class_name TnScore
extends RefCounted
const EX=preload("tn_score_extends.gd")
const W = preload("tn_p23_content.gd")
const C = preload("tn_content.gd")
const DIFFICULTY = {"easy":1,"normal":2,"hard":3,"lunatic":4}
const GRACE_MS = 27778 # 5 effective wall-clock seconds, rounded up to internal milliseconds.

static func stage_number(s: Dictionary) -> int:
	return int(s.stage)+7 if s.get("campaign","main") == "extra" else int(s.stage)+1

static func base(s: Dictionary, phases: Array) -> int:
	if phases[s.spellIndex].kind == "nonspell" or phases[s.spellIndex].get("bonus",false): return 0
	var ordinal: int = 0
	for index in int(s.spellIndex):
		if phases[index].kind != "nonspell": ordinal += 1
	return (1000000+500000*(stage_number(s)-1)+250000*ordinal)*int(DIFFICULTY[s.difficulty])

static func _encounters(s: Dictionary) -> Array:
	return W.EXTRA_ENCOUNTERS if s.get("campaign","main") == "extra" else W.ENCOUNTERS

static func ordinal(s: Dictionary, all_encounters: Array) -> int:
	var value: int = int(s.spellIndex)
	for index in int(s.stage): value += all_encounters[index].spells.size()
	return value

static func begin(s: Dictionary, definition: Dictionary, _limit: int) -> void:
	if not s.has("score"):
		s.score={"total":0,"records":[],"legacyUnscored":false,"firstPhaseOrdinal":ordinal(s,_encounters(s)),"current":{}}
	s.score.erase("currentDifficulty")
	s.score.current={"phaseId":definition.id,"kind":definition.kind,"base":base(s,_encounters(s)[s.stage].spells),"eligible":definition.kind!="nonspell" and not definition.get("bonus",false),"failureReasons":[],"settled":false}

	if definition.get("bonus",false):s.score.liveCoins={"count":0,"gained":0,"lost":0,"score":0}

static func coin_change(s:Dictionary,count:int,gained:int,lost:int)->void:
	var previous:int=int(s.score.get("liveCoins",{}).get("score",0))
	var old_loss:int=int(s.score.get("liveCoins",{}).get("lost",0))
	s.score.liveCoins={"count":count,"gained":gained,"lost":lost,"score":count*10000}
	s.score.total+=count*10000-previous
	s.score.coinLossScore=int(s.score.get("coinLossScore",0))+(lost-old_loss)*10000

static func potential(base_score: int, elapsed: int, limit: int) -> int:
	if base_score <= 0: return 0
	var decay_time: int = clampi(elapsed-GRACE_MS,0,maxi(1,limit-GRACE_MS))
	var denominator: int = maxi(1,limit-GRACE_MS)*10
	var numerator: int = base_score*(denominator-9*decay_time)
	return int(numerator/denominator/10)*10

static func fail(s: Dictionary, reason: String) -> void:
	if not s.has("score") or s.score.current.kind == "nonspell" or s.score.current.settled or _encounters(s)[s.stage].spells[s.spellIndex].get("bonus",false): return
	s.score.current.eligible=false
	if reason not in s.score.current.failureReasons: s.score.current.failureReasons.append(reason)

static func settle(s: Dictionary, reason: String, limit: int) -> Dictionary:
	var current: Dictionary = s.score.current
	if current.settled: return {}
	if reason in ["timeout","defeat"]: fail(s,reason)
	var difficulty: String=s.score.get("currentDifficulty",s.difficulty)
	var survival: bool=bool(_encounters(s)[s.stage].spells[s.spellIndex].get("survival",false))
	var elapsed: int = mini(limit,int(s.timing.nowMs-s.timing.phaseStartMs))
	var is_bonus:bool=bool(_encounters(s)[s.stage].spells[s.spellIndex].get("bonus",false))
	var capture: bool = not is_bonus and current.kind != "nonspell" and current.eligible and (reason=="survival" if survival else reason=="clear")
	var pass_award: int = 0 if reason == "defeat" else 10000*stage_number(s)*int(DIFFICULTY[difficulty])
	var capture_award: int = (int(current.base) if survival else potential(current.base,elapsed,limit)) if capture else 0
	var record: Dictionary = {"phaseId":current.phaseId,"kind":current.kind,"capture":capture,"reason":reason,"baseClearAward":pass_award,"captureAward":capture_award,"awarded":pass_award+capture_award,"base":current.base,"elapsedMs":elapsed,"remainingMs":maxi(0,limit-elapsed),"failureReasons":current.failureReasons.duplicate(),"stage":s.stage,"spellIndex":s.spellIndex,"difficulty":difficulty}
	s.score.total += record.awarded
	if is_bonus:
		var coins:Dictionary=s.score.get("liveCoins",{"count":0,"gained":0,"lost":0,"score":0})
		record.bonus=true;record.coinCount=coins.count;record.coinGained=coins.gained;record.coinLost=coins.lost;record.coinAward=coins.score;record.awarded+=coins.score
		s.score.erase("liveCoins")
	current.settled=true
	record.total=s.score.total
	s.score.records.append(record)
	return record.duplicate(true)

static func status(s: Dictionary, limit: int) -> Dictionary:
	var score: Dictionary = s.score
	var current: Dictionary = score.current.duplicate(true)
	current.bonus=bool(_encounters(s)[s.stage].spells[s.spellIndex].get("bonus",false))
	current.coinValue=10000 if current.bonus else 0
	current.survival=bool(_encounters(s)[s.stage].spells[s.spellIndex].get("survival",false))
	current.current=(int(current.base) if current.survival else potential(current.base,s.timing.nowMs-s.timing.phaseStartMs,limit)) if current.eligible and not current.settled else 0
	current.clearAward=10000*stage_number(s)*int(DIFFICULTY[score.get("currentDifficulty",s.difficulty)])
	current.phaseStartMs=s.timing.phaseStartMs
	current.limitMs=limit
	var stats: Dictionary = {"captured":0,"failed":0,"timeClears":0}
	var history: Array=history_records(score)
	for row in history:
		if row.kind != "nonspell" and not row.get("bonus",false): stats["captured" if row.capture else "failed"] += 1
		if row.reason == "timeout": stats.timeClears += 1
	return {"total":score.total,"extends":EX.status(s),"spell":current,"stats":stats,"lastResult":null if history.is_empty() else history.back().duplicate(true),"legacyUnscored":score.legacyUnscored}

## Pure display interpolation; the scoring ledger is still mutated only by settle().
static func display_bonus(spell: Dictionary, now_ms: int) -> int:
	if not spell.get("eligible",false) or spell.get("settled",false): return 0
	if spell.get("survival",false):return int(spell.get("base",0))
	return potential(int(spell.get("base",0)),maxi(0,now_ms-int(spell.get("phaseStartMs",now_ms))),int(spell.get("limitMs",360000)))

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floor(float(value)) and abs(float(value))<=9007199254740991.0

static func valid(s: Dictionary, all_encounters: Array, limit: int) -> bool:
	var score = s.get("score")
	if not score is Dictionary or not score.has_all(["total","records","legacyUnscored","firstPhaseOrdinal","current"]): return false
	if not _integer(score.total) or score.total<0 or not score.records is Array or not score.legacyUnscored is bool or not _integer(score.firstPhaseOrdinal): return false
	if score.has("legacyLedger") or score.has("currentDifficulty") or score.legacyUnscored: return false
	var current = score.current
	if not current is Dictionary or not current.has_all(["phaseId","kind","base","eligible","failureReasons","settled"]): return false
	var phase: Dictionary = all_encounters[s.stage].spells[s.spellIndex]
	var current_ctx: Dictionary=s.duplicate(false)
	current_ctx.difficulty=score.get("currentDifficulty",s.difficulty)
	if not DIFFICULTY.has(current_ctx.difficulty):return false
	if current.phaseId!=phase.id or current.kind!=phase.kind or current.base!=base(current_ctx,all_encounters[s.stage].spells) or not current.eligible is bool or not current.settled is bool or not current.failureReasons is Array: return false
	var failures: Array=[]
	for reason in current.failureReasons:
		if reason not in ["lifeLost","bombUsed","timeout","defeat"] or reason in failures: return false
		failures.append(reason)
	if current.eligible != (phase.kind!="nonspell" and not phase.get("bonus",false) and failures.is_empty()): return false
	var rows: Array=[]
	for stage in all_encounters.size():
		for spell in all_encounters[stage].spells.size(): rows.append([stage,spell])
	var current_ordinal: int=ordinal(s,all_encounters)
	if score.firstPhaseOrdinal<0 or score.firstPhaseOrdinal>current_ordinal: return false
	if not s.get("practice",false) and score.firstPhaseOrdinal!=0: return false
	var total: int=0
	for index in score.records.size():
		var row = score.records[index]
		var expected_index: int=int(score.firstPhaseOrdinal)+index
		if expected_index>=rows.size() or expected_index>current_ordinal or not row is Dictionary: return false
		if not row.has_all(["phaseId","kind","capture","reason","baseClearAward","captureAward","awarded","base","elapsedMs","remainingMs","failureReasons","stage","spellIndex","total"]): return false
		var position: Array=rows[expected_index]
		var def: Dictionary=all_encounters[position[0]].spells[position[1]]
		if row.phaseId!=def.id or row.kind!=def.kind or row.stage!=position[0] or row.spellIndex!=position[1] or not row.capture is bool or row.reason not in ["clear","timeout","defeat","survival","bonus"] or not row.failureReasons is Array: return false
		var row_difficulty: String=s.difficulty

		if row.get("difficulty")!=row_difficulty:return false
		var ctx: Dictionary={"stage":position[0],"spellIndex":position[1],"campaign":s.get("campaign","main"),"difficulty":row_difficulty}
		var row_limit:int=int(def.get("durationMs",1000000 if s.get("campaign","main")=="extra" else C.TIMING.phaseLimitMs))
		if s.get("campaign","main")!="extra":row_limit=W.limit_ms(def.id,row_difficulty,row_limit)

		var survival: bool=bool(def.get("survival",false))
		if not _integer(row.elapsedMs) or row.elapsedMs<0 or row.elapsedMs>row_limit or row.remainingMs!=row_limit-row.elapsedMs or (row.reason in ["timeout","survival","bonus"] and row.elapsedMs!=row_limit): return false
		var seen: Array=[]
		for reason in row.failureReasons:
			if reason not in ["lifeLost","bombUsed","timeout","defeat"] or reason in seen: return false
			seen.append(reason)
		if row.reason=="survival" and not survival:return false
		var captured: bool=not def.get("bonus",false) and def.kind!="nonspell" and seen.is_empty() and (row.reason=="survival" if survival else row.reason=="clear")
		var clear_award: int=0 if row.reason=="defeat" else 10000*stage_number(ctx)*int(DIFFICULTY[row_difficulty])
		var expected_base: int=base(ctx,all_encounters[position[0]].spells)
		var bonus: int=(expected_base if survival else potential(expected_base,row.elapsedMs,row_limit)) if captured else 0
		var coins:int=0
		if def.get("bonus",false):
			if row.get("bonus")!=true or row.reason not in ["bonus","defeat"] or not row.failureReasons.is_empty() or not _valid_coins({"count":row.get("coinCount"),"gained":row.get("coinGained"),"lost":row.get("coinLost"),"score":row.get("coinAward")}):return false
			coins=int(row.coinAward)
			if row.phaseId==s.phaseId and (row.coinCount!=s.get("fateCoins",{}).get("count") or row.coinGained!=s.get("fateCoins",{}).get("collectedTotal") or row.coinLost!=s.get("fateCoins",{}).get("lostTotal")):return false
		elif row.has("bonus") or row.has("coinAward"):return false
		if row.base!=expected_base or row.capture!=captured or row.baseClearAward!=clear_award or row.captureAward!=bonus or row.awarded!=clear_award+bonus+coins: return false
		total += row.awarded
		if row.total!=total: return false
		if row.reason=="defeat" and index!=score.records.size()-1: return false
	var live:Variant=score.get("liveCoins")
	if live!=null:
		if not phase.get("bonus",false) or current.settled or not _valid_coins(live):return false
		var f:Dictionary=s.get("fateCoins",{})
		if f.get("count")!=live.count or f.get("collectedTotal")!=live.gained or f.get("lostTotal")!=live.lost:return false
		total+=int(live.score)
	elif phase.get("bonus",false) and not current.settled:return false
	var lost_score:int=0 if live==null else int(live.lost)*10000
	for record:Dictionary in score.records:lost_score+=int(record.get("coinLost",0))*10000
	if score.get("coinLossScore",0)!=lost_score:return false
	if score.total!=total: return false
	var settled_count: int=current_ordinal-int(score.firstPhaseOrdinal)+(1 if current.settled else 0)

	if score.records.size()!=settled_count: return false
	if s.phase=="battle" and current.settled: return false
	if current.settled and not score.records.is_empty():
		var latest: Dictionary=score.records.back()
		if latest.phaseId!=current.phaseId or latest.failureReasons!=current.failureReasons: return false
		if s.phase=="lost" and latest.reason!="defeat": return false
		if s.phase in ["won","spellEnd","stageEnd"] and latest.reason=="defeat": return false
	if s.has("phaseClearReason") and s.phaseClearReason not in ["clear","timeout","survival","bonus"]: return false
	return true

static func history_records(score: Dictionary) -> Array:
	var result: Array=[]
	result.append_array(score.get("records",[]))
	return result

static func _valid_coins(value:Variant)->bool:
	if not value is Dictionary or value.size()!=4:return false
	for key:String in ["count","gained","lost","score"]:
		if not _integer(value.get(key)) or value[key]<0:return false
	return value.count==value.gained-value.lost and value.score==value.count*10000 and value.gained<=2000

