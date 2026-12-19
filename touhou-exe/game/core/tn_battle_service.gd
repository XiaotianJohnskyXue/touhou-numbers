class_name TnBattleService
extends RefCounted
const SaveShape = preload("tn_save_shape.gd")
## tn-exe-port-1 public boundary. No nodes, UI, wall clock, or file IO.
## Only this object owns live state. All returned DTOs are detached copies.
const MK=preload("tn_mokou.gd")
const E = preload("tn_engine.gd")
const C = preload("tn_content.gd")
const X = preload("tn_extra_content.gd")
const R = preload("tn_p09_content.gd")
const Z = preload("tn_p16_content.gd")
const K = preload("tn_p17_content.gd")
const L = preload("tn_p19_content.gd")
const T = preload("tn_p20_content.gd")
const U = preload("tn_p21_rules.gd")
const D = preload("tn_p23_content.gd")
const Y = preload("tn_p14_rules.gd")
const V = preload("tn_p11_content.gd")
const N = preload("tn_p12_content.gd")
const W = preload("tn_p13_content.gd")
const J = preload("tn_p13_hazards.gd")
const Q = preload("tn_score.gd")
const P = preload("tn_p10_content.gd")
const H = preload("tn_reactor.gd")
const SCHEMA_VERSION: String = "tn-exe-port-1"
const SAVE_SCHEMA: String = "tn-exe-save-1"
const DETAILS: Dictionary = {
	"potionVolley":["volleyId","count","unitId","frozenUntilMs"],"potionCollision":["bottleId","collisionAtMs","changed","invulnerableUntilMs","effect","cutBlockedUntilMs","cutBlockedRemainingMs"],"enemyLineStarted":["pending"],"enemyLineCut":["id","unitId","source","target","op","points","startAtMs","endAtMs","cutAtMs","cutPoint"],"enemyLineCancelled":["id","reason"],
	"openingRelay":["unitId","source"],
	"dreamNumberSpawn":["unitId","handId","value"],
	"fateHit":["scoreDelta","effect","before","count","amount","bulletId","collisionAtMs","blockedUntilMs","position"],"fateCoinCollected":["scoreDelta","effect","count","amount","coinId","collisionAtMs","position"],
	"cursorBulletHit":["mode","effect","phaseId","dragToken","bulletId","position","collisionAtMs","invulnerableUntilMs","blockedUntilMs","changed"],"phaseRestart":["phaseId"],
	"freezeRepair":["previousBlockedOps","blockedOps"],
	"scoreExtend":["amount","thresholds","awarded","currentLives","nextThreshold","interval"],
	"spellResult":["phaseId","kind","capture","reason","baseClearAward","captureAward","awarded","base","elapsedMs","remainingMs","failureReasons","total","bonus","coinCount","coinGained","coinLost","coinAward"],
	"nuclearExtinguish":["source","target","op","cycle","safetyBypass"],
	"reactorQuenched":["cycle","iceId","replacementId","fireHandId"],"reactorCycle":["cycle","fireHandId","deadlineMs","nuclear"],"reactorSafe":["cycle","fireHandId"],
	"nuclearExplosion":["fireHandId","cycle","targets","before","values","cancelled","fireOp","iceSourceId"],
	"lampShift":["sourceId","sourceIds","previousSourceId","previousSourceIds","reason"],"poisonShift":["sourceId","previousSourceId","reason"],"nuclearRefresh":["nuclear"],"poisonApplied":["source","target","before","value","arithmeticValue"],
	"publicOneReady":["sourceId","readyAtMs","periodMs"],
	"playerOperate":["unitId","index","step","activation","source","target","op","before","input","sourceValue","operand","raw","value","formula","sealed","executions","targetOwner","legal","concealed"],
	"enemyOperate":["mode","targetUnitId","deferred","pendingId","unitId","index","step","stepCount","activation","source","target","op","before","input","sourceValue","operand","raw","value","formula","sealed","executions","targetOwner","legal","concealed"],
	"laserAim":["target"],"memoryLaser":["target","before","value","cancelled"],"laevatein":["target","before","value","cancelled"],
	"bombUsed":["beforeBombs","bombs","changed","unitIds","playerSeal","cutBlockCleared"],"unconsciousTakeover":["submitted","action","candidateCount","timed"],"sakuyaForecast":["unitId","forecast"],
	"timeStopStart":["unitId","index","activation","step","stepCount","forecast"],"enemyAbility":["unitId","index","activation","step"],"enemyGrace":["unitId","index","activation","step"],"forecastMiss":["unitId","index","activation","step","stepCount","plan"],
	"timeStopEnd":["unitId"],"enemyPass":["unitId"],"gapSwap":["targets","before","values","cancelled"],"relayAim":["unitId","source"],
	"ripple":["target","before","value","lockedValue","cancelled"],"rippleAim":["target","before","value","lockedValue","cancelled"],
	"spellShift":["actionStep","blockedOps","bonusSources","mechanicMarks"],"darkShift":["darkActive","darknessStep","round"],"beat":["darkActive","darknessStep","round"],
	"lifeLost":["unitId","resetAtMs","index","reason"],"unitReset":["unitId","resetAtMs","index","reason"],"bombRefill":["beforeBombs","bombs","amount"],
	"spellBreak":["phaseKind","stage","limitMs","reason"],"stageClear":["phaseKind","stage","limitMs"],"stageStart":["phaseKind","stage","limitMs"],"draw":["phaseKind","stage","limitMs"]
}
const EXECUTION_KEYS: Array = ["before","input","sourceValue","operand","raw","value","formula","sealed","concealed"]
var _state: Dictionary = {}
var _configured: bool = false
var _revision: int = 0
var _event_serial: int = 0
var _namespace: String = ""
var _content_fingerprint: String = ""
var _extra_content_fingerprint: String = ""
var _p08_content_fingerprint: String = ""
var _p08_extra_fingerprint: String = ""

func _init() -> void:
	_namespace = "%x-%x-%x" % [int(Time.get_unix_time_from_system()*1000000.0),Time.get_ticks_usec(),get_instance_id()]
	var content: Dictionary = {"version":C.VERSION,"rules":C.RULES,"pacing":C.PACING,"timing":C.TIMING,"operations":C.OPERATIONS,"bomb":C.BOMB,"difficulties":C.DIFFICULTIES,"encounters":C.ENCOUNTERS}
	content.ruleExtensions = [{"id":E.RULE_EXTENSION,"publicOneCooldownMs":E.PUBLIC_ONE_COOLDOWN_MS}]
	content.ruleExtensions.append({"id":E.FLANDRE_EXTENSION,"encounterId":"flandre","phase0UnitIds":["flandre1"],"laterPhaseUnitIds":["flandre1","flandre2","flandre3","flandre4"],"frequencyNumerator":E.FLANDRE_FREQUENCY_NUMERATOR,"frequencyDenominator":E.FLANDRE_FREQUENCY_DENOMINATOR})
	_content_fingerprint = JSON.stringify(content,"",true).sha256_text()
	_extra_content_fingerprint = JSON.stringify({"main":_content_fingerprint,"extra":X.ENCOUNTERS,"phaseLimitMs":X.PHASE_LIMIT_MS,"turnLimit":X.TURN_LIMIT,"timing":X.TIMING,"extension":X.EXTENSION},"",true).sha256_text()
	_p08_content_fingerprint=_content_fingerprint
	_p08_extra_fingerprint=_extra_content_fingerprint
	var extension: Dictionary={"id":R.EXTENSION,"maxValue":R.MAX_VALUE,"modulus":R.MODULUS,"encounters":R.ENCOUNTERS,"sakuyaPeriodNumerator":R.SAKUYA_PERIOD_NUM,"sakuyaPeriodDenominator":R.SAKUYA_PERIOD_DEN,"wriggleBaseMs":R.WRIGGLE_BASE_MS,"wriggleFirstMs":R.WRIGGLE_FIRST_MS}
	_content_fingerprint=JSON.stringify({"previous":_p08_content_fingerprint,"runtime":extension},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_p08_extra_fingerprint,"numericExtension":{"id":R.EXTENSION,"maxValue":R.MAX_VALUE,"modulus":R.MODULUS}},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p10":{"id":P.EXTENSION,"encounters":P.ENCOUNTERS}},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"publicExtension":P.EXTENSION},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p11":V.fingerprint()},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"p11":V.fingerprint()},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p12":N.fingerprint()},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"p12":N.fingerprint()},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p13":W.fingerprint()},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"p13":W.fingerprint()},"",true).sha256_text()

	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p14":Y.fingerprint()},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"p14":Y.fingerprint()},"",true).sha256_text()
	# Extra is unchanged: preserve its exact P14/P15 fingerprint and extensions.
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p16":Z.fingerprint()},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p17":K.fingerprint()},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p19":L.fingerprint()},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p20":T.fingerprint()},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p21":U.fingerprint()},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"p21":{"id":U.EXTENSION,"bomb":"one-seeded-random-unsealed-player-target-and-seal-global"}},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p23":D.fingerprint()},"",true).sha256_text()
	_content_fingerprint=JSON.stringify({"previous":_content_fingerprint,"p29Score":{"interval":10000000,"coinValue":10000,"lossCoins":5,"bonusNoCapture":true}},"",true).sha256_text()

	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"p26TimedTakeover":D.TAKEOVER_SECONDS,"randomMemoryAim":true,"encounters":D.EXTRA_ENCOUNTERS},"",true).sha256_text()
	_extra_content_fingerprint=JSON.stringify({"previous":_extra_content_fingerprint,"p29ScoreExtends":10000000},"",true).sha256_text()

## Requires the complete frozen concept-v22.json object. Reconfiguration validates
## the same immutable data and never rewrites a running board or cultural starts.
func configure(content: Dictionary) -> Dictionary:
	if not content.get("version") is String or content.version != C.VERSION: return {"ok":false,"error":{"code":"content_version","message":"需要TN-0.22.0冻结数据"}}
	var expected: Dictionary = {"rules":C.RULES,"pacing":C.PACING,"timing":C.TIMING,"operations":C.OPERATIONS,"bomb":C.BOMB,"difficulties":C.DIFFICULTIES,"encounters":C.ENCOUNTERS}
	for key in expected:
		if not content.has(key) or not same_json(content[key],expected[key]): return {"ok":false,"error":{"code":"content_mismatch","message":"冻结数据不一致："+key}}
	_configured = true
	return {"ok":true,"error":null}

func new_run(options: Dictionary) -> Dictionary:
	return _new(options,false)

func new_extra(options: Dictionary = {}) -> Dictionary:
	var extra: Dictionary = options.duplicate(true)
	extra.campaign = "extra"
	return _new(extra,false)

func new_extra_practice(options: Dictionary = {}) -> Dictionary:
	var extra: Dictionary = options.duplicate(true)
	extra.campaign = "extra"
	if not extra.has("enemyId"): extra.enemyId = "extra_robot"
	return _new(extra,true)

func new_practice(options: Dictionary) -> Dictionary:
	return _new(options,true)

func _new(options: Dictionary, practice: bool) -> Dictionary:
	if not _configured: return _failure("not_configured","请先configure冻结数据")
	if not E.is_extra(options) and (not options.get("difficulty","normal") is String or not C.DIFFICULTIES.has(options.get("difficulty","normal"))): return _failure("invalid_difficulty","未知难度")
	if not E.integer(options.get("seed",1)): return _failure("invalid_seed","seed须为安全整数")
	if practice and (not options.get("enemyId","flandre") is String or not E.integer(options.get("spellIndex",0))): return _failure("invalid_practice","练习参数无效")
	var candidate: Dictionary = E.create_practice(options) if practice else E.create_run(options)
	if candidate.is_empty(): return _failure("invalid_options","未知关卡、模式或阶段")
	var events: Array=[]
	E.emit_initial_forecast(candidate,events)
	return _accept({"state":candidate,"events":events})

func dispatch(command: Dictionary) -> Dictionary:
	if _state.is_empty(): return _failure("no_run","尚未开始对局")
	if not command.get("kind") is String: return _failure("unknown_command","未知命令")
	match command.get("kind"):
		"interaction_layout","pointer_sample","pointer_samples","pointer_leave":return _accept(E.interaction(_state,command))
		"submit_operation":
			var action = command.get("action")
			if not action is Dictionary or not E.exact_keys(action,["type","source","target","op"]) or not action.type is String or action.type != "operate" or not action.source is String or not action.target is String or not action.op is String:
				return _failure("invalid_action","运算须包含type/source/target/op")
			var public_result: Dictionary = E.public_calculation(_state,action)
			if not public_result.legal: return _failure(public_result.get("code","illegal_action"),public_result.get("reason","运算无效"))
			if _state.phase != "battle": return _failure("not_battle","本段对局已经结束")
			return _accept(E.resolve_action(_state,action) if E.action_ready(_state,action) else E.queue_operation(_state,action))
		"cool_reactor":
			var reason: String=H.quench_error(_state,command.get("iceId"),command.get("cycle"))
			if not reason.is_empty(): return _failure("reactor_unavailable",reason)
			return _accept(E.cool_reactor(_state,command.iceId,int(command.cycle)))
		"bomb":
			if not E.can_bomb(_state): return _failure("bomb_unavailable","当前不能使用BOMB")
			return _accept(E.resolve_action(_state,{"type":"bomb"}))
		"cancel_queue": return _accept(E.cancel_queued_operation(_state))
		_: return _failure("unknown_command","未知命令")

func advance_to(internal_ms: int, inclusive: bool = true) -> Dictionary:
	if _state.is_empty(): return _failure("no_run","尚未开始对局")
	if internal_ms<_state.timing.nowMs or internal_ms>9007199254740991: return _failure("invalid_time","时钟须为单调安全整数")
	return _accept(E.advance_time(_state,internal_ms,inclusive))

func get_snapshot() -> Dictionary:
	return {} if _state.is_empty() else _snapshot(_state,_revision)

func public_preview(action: Dictionary) -> Dictionary:
	if _state.is_empty(): return E.reject("no_run","尚未开始对局")
	if not action.get("type") is String or action.type != "operate" or not action.get("source") is String or not action.get("target") is String or not action.get("op") is String: return E.reject("invalid_action","请选择完整运算")
	if _state.phase != "battle": return E.reject("not_battle","本段对局已经结束")
	return E.public_calculation(_state,action).duplicate(true)

## Private save: never hand this object to UI, AI, analytics, or event callbacks.
func export_save() -> Dictionary:
	if _state.is_empty(): return {}
	return {"schemaVersion":SAVE_SCHEMA,"contractVersion":SCHEMA_VERSION,"version":C.VERSION,"ruleExtensions":E.extensions(_state),"contentFingerprint":_extra_content_fingerprint if E.is_extra(_state) else _content_fingerprint,"eventNamespace":_namespace,"eventSerial":_event_serial,"revision":_revision,"state":_state.duplicate(true)}

func import_save(payload: Dictionary) -> Dictionary:
	if not _configured: return _failure("not_configured","请先configure冻结数据")
	if not SaveShape.valid(payload.get("state")): return _failure("invalid_save", "存档字段类型无效")
	if E.has_legacy_save_data(payload.get("state")): return _failure("unsupported_save_version","此存档包含旧版迁移账本，请使用归档版本读取；当前工程不再迁移旧存档。")
	for key in ["schemaVersion","contractVersion","version","contentFingerprint"]:
		if not payload.get(key) is String: return _failure("save_version","存档或数据版本不匹配")
	if payload.schemaVersion!=SAVE_SCHEMA or payload.contractVersion!=SCHEMA_VERSION or payload.version!=C.VERSION: return _failure("save_version","存档或数据版本不匹配")
	if not payload.get("eventNamespace") is String or payload.eventNamespace.is_empty() or payload.eventNamespace.length()>128 or not E.nonnegative_integer(payload.get("eventSerial")) or not E.nonnegative_integer(payload.get("revision")): return _failure("invalid_save","存档事件游标无效")
	var extra: bool=payload.get("state") is Dictionary and E.is_extra(payload.state)
	var expected: String=_extra_content_fingerprint if extra else _content_fingerprint
	var restored: Variant=null
	if payload.contentFingerprint==expected:
		if not payload.get("state") is Dictionary or not payload.get("ruleExtensions") is Array or payload.ruleExtensions!=E.extensions(payload.state): return _failure("save_version","规则扩展标记不匹配")
		restored=E.migrate_save(payload.get("state"))
		if restored==null and payload.state.get("phase") in ["spellEnd","stageEnd"]:
			var transition: Dictionary=E.normalize_json_numbers(payload.state)
			if _valid_transition(transition,E): restored=transition
	else:
		return _failure("unsupported_save_version","此存档使用旧版规则，请使用归档版本读取；当前工程仅支持当前规则存档。")

	if restored==null or not E.assert_state(restored): return _failure("invalid_save","存档未通过当前规则完整状态校验"+("："+E.state_error(restored) if restored!=null else ""))
	_event_serial=maxi(_event_serial,int(payload.eventSerial))
	_revision=maxi(_revision,int(payload.revision))
	if _state.is_empty(): _namespace=payload.eventNamespace
	_state=restored
	_revision+=1
	var result: Dictionary={"ok":true,"snapshot":get_snapshot(),"events":[],"error":null}
	return result

static func _valid_transition(state: Dictionary, engine: GDScript) -> bool:
	return state.get("log") is Array and state.log.all(func(line:Variant)->bool:return line is String) and E.nonnegative_integer(state.get("seed")) and state.seed<=4294967295 and engine.assert_state(state)

func _failure(code: String, message: String) -> Dictionary:
	return {"ok":false,"snapshot":get_snapshot(),"events":[],"error":{"code":code,"message":message}}

func _accept(result: Dictionary) -> Dictionary:
	if result.has("error"): return _failure("illegal_action",result.error)
	# The final state is committed before any consumer receives intermediate DTOs.
	_state = result.state
	var events: Array = []
	for raw in result.events:
		_event_serial += 1
		_revision += 1
		events.append({"id":_namespace+":"+str(_event_serial),"kind":raw.kind,"label":raw.label,"atMs":raw.atMs,"details":_event_details(raw),"snapshot":_snapshot(raw.state,_revision)})
	_revision += 1
	return {"ok":true,"snapshot":get_snapshot(),"events":events,"error":null}

func _snapshot(state: Dictionary, revision: int) -> Dictionary:
	var status: Dictionary = E.spell_status(state)
	var hidden: Array = status.hiddenHands
	var run: Dictionary = pick(state,["version","ruleExtensions","phase","stage","spellIndex","difficulty","lives","bombs"])
	run.practice = bool(state.get("practice",false))
	run.practiceMode=state.get("practiceMode","none")
	run.difficultyLabel="EXTRA" if E.is_extra(state) else str(state.difficulty).to_upper()
	run.difficultyProfile="extra" if E.is_extra(state) else state.difficulty
	# Additive public metadata; the private main save stays byte-compatible.
	run.campaign = state.get("campaign","main")
	run.encounterId = E.encounters(state)[state.stage].id
	run.stageTotal = E.encounters(state).size()
	run.phaseTotal = E.encounters(state).reduce(func(total:int,row:Dictionary)->int:return total+row.spells.size(),0)
	run.phaseId = state.phaseId
	run.numericDomain = {"min":0,"max":99,"modulus":100}
	var timing: Dictionary = E.timing_status(state)
	# Both DTO locations stay independently mutable without recalculating the queue.
	var queued: Variant = timing.queuedOperation
	if queued is Dictionary: queued = queued.duplicate(true)
	var dto: Dictionary = {"schemaVersion":SCHEMA_VERSION,"revision":revision,"run":run,"playerUnits":[],"enemyUnits":[],"sources":[],"spell":status.duplicate(true),"timing":timing,"queuedOperation":queued,"publicLog":E.public_log(state),"canBomb":E.can_bomb(state),"score":Q.status(state,E.phase_limit(state))}
	dto.enemyIntents=[] # P0.13: only actual execution beams are shown; no speculative AI work.
	for owner in ["player","enemy"]:
		for unit in state.battle[owner+"Units"]:
			var row: Dictionary = pick(unit,["id","character","name","resetAtRound"])
			row.hands = []
			for hand in unit.hands:
				var public_hand: Dictionary = pick(hand,["id","label","goal","value","sealed"])
				public_hand.interactionAllowed=hand.id not in status.blockedSources and hand.id not in status.blockedTargets
				if unit.character=="flandre" and "sealedAssistSources" in state.battle.mechanics:public_hand.interactionReason=status.numericBlockedReason
				public_hand.hidden = hand.id in hidden
				if public_hand.hidden: public_hand.value = null
				var illusion:Dictionary=MK.illusion(state,hand.id)
				if not illusion.is_empty():
					public_hand.marks=illusion.marks;public_hand.illusion=illusion.illusion
					if illusion.illusion:public_hand.value=illusion.displayValue
				row.hands.append(public_hand)
			dto[owner+"Units"].append(row)
	for source in E.player_sources(state,status):
		var row: Dictionary = pick(source,["id","label","owner","value"])
		row.hidden = source.id in hidden
		if row.hidden: row.value = null
		var illusion:Dictionary=MK.illusion(state,source.id)
		if not illusion.is_empty() and illusion.illusion:row.value=illusion.displayValue;row.illusion=true
		dto.sources.append(row)
	return dto

static func pick(value: Dictionary, keys: Array) -> Dictionary:
	var out: Dictionary = {}
	for key in keys:
		if value.has(key): out[key] = value[key].duplicate(true) if value[key] is Dictionary or value[key] is Array else value[key]
	return out

static func _event_details(raw: Dictionary) -> Dictionary:
	var details: Dictionary = pick(raw,DETAILS.get(raw.kind,[]))
	if raw.kind == "spellResult": details.kind=raw.phaseKind
	if details.has("executions"):
		var steps: Array = []
		for step in details.executions: steps.append(pick(step,EXECUTION_KEYS))
		details.executions = steps
	if details.has("changed"):
		var changed: Array = []
		for row in details.changed: changed.append(pick(row,["id","before","value"]))
		details.changed = changed
	if raw.kind == "unconsciousTakeover":
		for key in ["submitted","action"]:
			if details.has(key): details[key] = pick(details[key],["type","source","target","op"])
	return details

## Dictionary order is irrelevant in JSON; array order is part of the rules.
static func same_json(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float): return a == b
	if typeof(a) != typeof(b): return false
	if a is Dictionary:
		if a.size() != b.size(): return false
		for key in a:
			if not b.has(key) or not same_json(a[key],b[key]): return false
		return true
	if a is Array:
		if a.size() != b.size(): return false
		for i in a.size():
			if not same_json(a[i],b[i]): return false
		return true
	return a == b
