class_name TnEngine
extends RefCounted
const SaveShape = preload("tn_save_shape.gd")
## TN-0.22.0 cultural data plus explicit public-source and Flandre phase extensions.
## All transitions copy their input; only private helpers mutate their working copy.
const C = preload("tn_content.gd")
const X = preload("tn_extra_content.gd")
const R = preload("tn_p09_content.gd")
const P = preload("tn_p10_content.gd")
const V = preload("tn_p11_content.gd")
const N = preload("tn_p12_content.gd")
const W = preload("tn_p13_content.gd")
const J = preload("tn_p13_hazards.gd")
const Y = preload("tn_p14_rules.gd")
const Z = preload("tn_p16_content.gd")
const K = preload("tn_p17_content.gd")
const L = preload("tn_p19_content.gd")
const T = preload("tn_p20_content.gd")
const U = preload("tn_p21_rules.gd")
const D = preload("tn_p23_content.gd")
const FC=preload("tn_fate_coins.gd")
const MK=preload("tn_mokou.gd")
const B = preload("tn_cursor_bullets.gd")
const Portal = preload("tn_portals.gd")
const Q = preload("tn_score.gd")
const EX=preload("tn_score_extends.gd")
const H = preload("tn_reactor.gd")
const M = preload("tn_math.gd")
const S = preload("tn_mechanics.gd")
const O = preload("tn_opponent.gd")
const SIGN = {"add":"＋", "sub":"−", "mul":"×", "div":"÷"}
const ACTION_MECHANICS = ["darkness","freeze","boundary","time","memoryLaser","unconscious","medicineShield","gapSwap","relayRan","relayFamily","cloneEcho","laevatein","maze","ripple","sakuyaForecast","extraShield","lamp","fog","nuclearHeat","nuclearDisaster","medicinePoison","liveReactor","sakuyaLive","randomFreeze"]
const RULE_EXTENSION: String = "tn-public-one-cd-1"
const PUBLIC_ONE_COOLDOWN_MS: int = 12000
const FLANDRE_EXTENSION: String = "tn-flandre-phase-roster-speed-1"
const RULE_EXTENSIONS: Array = [RULE_EXTENSION, FLANDRE_EXTENSION, R.EXTENSION, P.EXTENSION, V.EXTENSION, N.EXTENSION, W.EXTENSION, Y.EXTENSION]
const FLANDRE_FREQUENCY_NUMERATOR: int = 6
const FLANDRE_FREQUENCY_DENOMINATOR: int = 5

static func is_extra(s: Dictionary) -> bool:
	return s.get("campaign", "main") == "extra"

static func encounters(s: Dictionary) -> Array:
	return D.EXTRA_ENCOUNTERS if is_extra(s) else D.ENCOUNTERS

static func extensions(s: Dictionary) -> Array:
	return (RULE_EXTENSIONS + [X.EXTENSION,U.EXTENSION] if is_extra(s) else RULE_EXTENSIONS + [Z.EXTENSION,K.EXTENSION,L.EXTENSION,T.EXTENSION,U.EXTENSION,D.EXTENSION])+["tn-score-extends-p29-1"]+([] if is_extra(s) else ["tn-sixth-bonus-life-p30-1"])

static func phase_limit(s: Dictionary) -> int:
	var definition:Dictionary=encounters(s)[s.stage].spells[s.spellIndex]
	var fallback:int=int(definition.get("durationMs",X.PHASE_LIMIT_MS if is_extra(s) else C.TIMING.phaseLimitMs))
	return fallback if is_extra(s) else D.limit_ms(definition.id,s.difficulty,fallback)

static func turn_limit(s: Dictionary) -> int:
	return X.TURN_LIMIT if is_extra(s) else maxi(C.RULES.turnLimit,int(ceil(float(phase_limit(s))/C.TIMING.beatMs)))

static func player_definitions(s: Dictionary) -> Array:
	var phase: Dictionary = encounters(s)[s.stage].spells[s.spellIndex]
	return phase.playerUnits if phase.has("playerUnits") else [{"id":"reimu","character":"reimu","name":"博丽灵梦","goal":10,"hands":phase.playerStart}]

static func phase_units(s: Dictionary) -> Array:
	var definition:Dictionary=encounters(s)[s.stage].spells[s.spellIndex]
	var units: Array = definition.get("enemyUnits",encounters(s)[s.stage].units)
	if is_extra(s): return units.slice(0,int(encounters(s)[s.stage].spells[s.spellIndex].unitCount))
	if not is_extra(s) and encounters(s)[s.stage].spells[s.spellIndex].has("unitCount"): return units.slice(0,int(encounters(s)[s.stage].spells[s.spellIndex].unitCount))
	return units.slice(0,1) if encounters(s)[s.stage].id == "flandre" and s.spellIndex == 0 else units

static func flandre_duration(milliseconds: int) -> int:
	return int(floor(float(milliseconds)*FLANDRE_FREQUENCY_DENOMINATOR/FLANDRE_FREQUENCY_NUMERATOR+0.5))

static func enemy_timing(s: Dictionary, unit: Dictionary) -> Dictionary:
	if is_extra(s):
		var extra_timing: Dictionary = X.enemy_timing(s.difficulty,unit,phase_units(s).size())
		extra_timing.periodMs *= V.ENEMY_TIME_MULTIPLIER
		extra_timing.firstDelayMs *= V.ENEMY_TIME_MULTIPLIER
		extra_timing.periodMs=int(round(float(extra_timing.periodMs)*W.EXTRA_SPEED_NUM/W.EXTRA_SPEED_DEN))
		extra_timing.firstDelayMs=int(round(float(extra_timing.firstDelayMs)*W.EXTRA_SPEED_NUM/W.EXTRA_SPEED_DEN))
		return extra_timing
	if unit.get("character","")=="doll":return {"periodMs":1000000,"firstDelayMs":1000000,"openingGrace":0}
	if unit.get("character","")=="dream_number":
		var period:int=int(round(C.to_game_ms(D.DREAM_SECONDS[s.difficulty]*1000)))
		return {"periodMs":period,"firstDelayMs":period+int(unit.id.trim_prefix("dream"))*1111,"openingGrace":0}
	if unit.get("character",unit.id)=="mokou":
		var t:int=MK.ms({"easy":6.8,"normal":5.5,"hard":4.5,"lunatic":3.8}[s.difficulty])
		return {"periodMs":t,"firstDelayMs":t+MK.ms(1.3),"openingGrace":0}
	var result: Dictionary = C.enemy_timing(s.difficulty,unit)
	if unit.get("character",unit.id)=="wriggle":
		var scale: float = C.DIFFICULTIES[s.difficulty].clockScale
		result={"periodMs":int(round(R.WRIGGLE_BASE_MS*scale)),"firstDelayMs":int(round(R.WRIGGLE_FIRST_MS*scale)),"openingGrace":0}
	if unit.get("character",unit.id) in ["sakuya","eirin"]:
		result.periodMs=int(round(float(result.periodMs)*R.SAKUYA_PERIOD_NUM/R.SAKUYA_PERIOD_DEN))
	if unit.get("character",unit.id) == "flandre":
		result.periodMs = flandre_duration(result.periodMs)
		result.firstDelayMs = flandre_duration(result.firstDelayMs)
	result.periodMs *= V.ENEMY_TIME_MULTIPLIER
	result.firstDelayMs *= V.ENEMY_TIME_MULTIPLIER
	if "gentleEternity" in encounters(s)[s.stage].spells[s.spellIndex].get("mechanics",[]):
		result.periodMs=int(round(float(result.periodMs)/Y.ETERNITY_SPEED))
		result.firstDelayMs=int(round(float(result.firstDelayMs)/Y.ETERNITY_SPEED))
		result.periodMs=int(round(float(result.periodMs)/U.PRESSURE_SPEED))
		result.firstDelayMs=int(round(float(result.firstDelayMs)/U.PRESSURE_SPEED))
	if encounters(s)[s.stage].spells[s.spellIndex].id=="flandre-s1":
		result.periodMs=int(round(result.periodMs*.75));result.firstDelayMs=int(round(result.firstDelayMs*.75))
	var phase_id:String=encounters(s)[s.stage].spells[s.spellIndex].id
	if phase_id=="flandre-s1":
		var slot:int=maxi(0,int(str(unit.id).trim_prefix("flandre"))-1)
		result.firstDelayMs+=int(round(C.to_game_ms(float(D.P26_TUNING.fourfoldStaggerSeconds[s.difficulty])*1000)))*slot
		result.firstDelayMs+=int(round(C.to_game_ms(float(D.P26_TUNING.fourfoldOpeningSeconds[s.difficulty])*1000)))
	var enemy_scale:float=1.0
	if s.stage==4 and encounters(s)[s.stage].spells[s.spellIndex].kind=="nonspell":enemy_scale=.65
	if phase_id=="flandre-s1":enemy_scale=.70
	if phase_id=="yakumo-agent":enemy_scale=float(D.P26_TUNING.agentEnemyScale[s.difficulty])
	if phase_id=="flandre-maze":enemy_scale=float(D.P26_TUNING.mazeEnemyScale[s.difficulty])
	result.periodMs=int(round(result.periodMs*enemy_scale));result.firstDelayMs=int(round(result.firstDelayMs*enemy_scale))
	return result

static func action_driven(mechanics: Array) -> bool:
	for mechanic in mechanics:
		if mechanic in ACTION_MECHANICS: return true
	return false

static func note(s: Dictionary, message: String) -> void:
	var definition = encounters(s)[s.stage].spells[s.spellIndex]
	var step: String = "操作" + str(s.battle.playerOperations + 1) if action_driven(s.battle.mechanics) else "第" + str(s.battle.round) + "拍"
	var seconds: String = "%.1f" % (C.to_wall_ms(s.timing.nowMs - s.timing.phaseStartMs) / 1000.0)
	s.log.append("[第" + str(s.stage+1) + "关 · 阶段" + str(s.spellIndex+1) + "/" + str(encounters(s)[s.stage].spells.size()) + " " + ("非符" if definition.kind == "nonspell" else "符卡") + " · " + seconds + "秒 · " + step + "] " + message)

static func period_for(s: Dictionary, unit: Dictionary) -> int:
	return int(enemy_timing(s, unit).periodMs)

static func first_delay_for(s: Dictionary, unit: Dictionary) -> int:
	return int(enemy_timing(s, unit).firstDelayMs)

static func opening_grace_for(s: Dictionary) -> int:
	return 0 if is_extra(s) else int(C.enemy_timing(s.difficulty, encounters(s)[s.stage].units[0]).openingGrace)

static func round_at(s: Dictionary, at: int) -> int:
	return mini(turn_limit(s), int(floor(float(at-s.timing.phaseStartMs)/C.TIMING.beatMs))+1)

static func bump(s: Dictionary) -> void:
	s.timing.revision += 1

static func ready(s: Dictionary) -> bool:
	return s.phase == "battle" and s.timing.nowMs >= s.timing.playerReadyAtMs and s.battle.basicLeft == 1

static func public_one_ready(s: Dictionary) -> bool:
	return s.timing.nowMs >= s.timing.publicOneReadyAtMs

static func action_ready_at(s: Dictionary, action: Dictionary) -> int:
	return maxi(s.timing.playerReadyAtMs,s.timing.publicOneReadyAtMs) if action.get("source") == "one" else int(s.timing.playerReadyAtMs)

static func action_ready(s: Dictionary, action: Dictionary) -> bool:
	return ready(s) and s.timing.nowMs >= action_ready_at(s,action)

static func timing_status(s: Dictionary) -> Dictionary:
	var t: Dictionary = s.timing
	var now: int = t.nowMs
	var limit: int = t.phaseStartMs + phase_limit(s)
	var enemies: Array = []
	var next_event: int = mini(limit, t.phaseStartMs+s.battle.round*C.TIMING.beatMs)
	if not s.battle.basicLeft: next_event = mini(next_event,t.playerReadyAtMs)
	if t.publicOneReadyAtMs > now: next_event = mini(next_event,t.publicOneReadyAtMs)
	for timer in t.enemyTimers:
		var row: Dictionary = timer.duplicate(true)
		row.remainingMs = maxi(0,timer.readyAtMs-now)
		row.resetting = timer.resetAtMs != null
		enemies.append(row)
		next_event = mini(next_event,timer.readyAtMs)
	if J.active(s):
		for pending in s.hazards.pending:next_event=mini(next_event,int(pending.endAtMs))
	var next_rule_event:int=next_event
	if s.has("timedTakeover"):next_event=mini(next_event,int(s.timedTakeover.nextAtMs));next_rule_event=mini(next_rule_event,int(s.timedTakeover.nextAtMs))
	if B.active(s):next_event=mini(next_event,now+278)
	if J.survival(s):
		for ball in s.hazards.bottles:
			if int(ball.expiresAtMs)>now:next_event=mini(next_event,int(ball.expiresAtMs))
	if J.active(s):
		if s.hazards.pointer!=null and not s.hazards.bottles.is_empty():next_event=mini(next_event,now+278) # stationary cursor checks at most 50ms apart
	return {"nowMs":now,"phaseStartMs":t.phaseStartMs,"beatMs":C.TIMING.beatMs,"phaseLimitMs":phase_limit(s),"freezeUntilMs":t.get("freezeUntilMs",now),"elapsedMs":now-t.phaseStartMs,"remainingMs":maxi(0,limit-now),"queuedOperation":public_queued_operation(s),"player":{"unitId":"team" if is_extra(s) else "reimu","readyAtMs":t.playerReadyAtMs,"remainingMs":maxi(0,t.playerReadyAtMs-now),"ready":ready(s),"periodMs":V.PLAYER_COOLDOWN_MS},"publicOne":{"sourceId":"one","readyAtMs":t.publicOneReadyAtMs,"remainingMs":maxi(0,t.publicOneReadyAtMs-now),"periodMs":PUBLIC_ONE_COOLDOWN_MS,"ready":public_one_ready(s)},"enemies":enemies,"nextEventAtMs":next_event if s.phase == "battle" else null,"nextRuleEventAtMs":next_rule_event if s.phase == "battle" else null}

static func hand_id(owner: String, unit_id: String, index: int) -> String:
	return ("p-" if owner == "player" else "e-") + unit_id + ("-l" if index == 0 else "-r" if index == 1 else "-eye" + ("" if index == 2 else str(index)))

static func make_unit(definition: Dictionary, owner: String) -> Dictionary:
	var unit: Dictionary = {"id":definition.id,"character":definition.get("character",definition.id),"name":definition.name,"goal":definition.goal,"resetAtRound":null,"hands":[]}
	for i in definition.hands.size():
		var goal = definition.get("handGoals",[])[i] if i < definition.get("handGoals",[]).size() else definition.goal
		var label: String = definition.get("handLabels",[])[i] if i < definition.get("handLabels",[]).size() else ("左手" if i == 0 else "右手" if i == 1 else "第三眼")
		unit.hands.append({"id":hand_id(owner,definition.id,i),"label":label,"goal":goal,"value":definition.hands[i],"sealed":definition.hands[i] == goal})
	return unit

static func phase_starts(options: Dictionary) -> Dictionary:
	if not C.DIFFICULTIES.has(options.get("difficulty")) or options.get("stage",-1) < 0 or options.get("stage",-1) >= encounters(options).size(): return {}
	var phases: Array = encounters(options)[options.stage].spells
	if options.get("spellIndex",-1) < 0 or options.get("spellIndex",-1) >= phases.size(): return {}
	var phase: Dictionary = phases[options.spellIndex]
	if options.get("phaseOrigin",{}).get("phaseId")==phase.id:
		var origin: Dictionary=options.phaseOrigin
		return {"playerStart":origin.playerStarts[0].duplicate(),"playerStarts":origin.playerStarts.duplicate(true),"enemyStarts":origin.enemyStarts.duplicate(true)}
	return {"playerStart":phase.playerStart.duplicate(),"playerStarts":phase.playerUnits.map(func(unit: Dictionary)->Array:return unit.hands.duplicate()) if phase.has("playerUnits") else [phase.playerStart.duplicate()],"enemyStarts":phase.enemyStarts.slice(0,phase_units(options).size()).duplicate(true)}

static func fixed_origin(s: Dictionary) -> Dictionary:
	var definition: Dictionary=encounters(s)[s.stage].spells[s.spellIndex]
	return {"mode":"legacy-fixed","poolIndex":-1,"phaseId":definition.id,"playerStarts":definition.playerUnits.map(func(unit: Dictionary)->Array:return unit.hands.duplicate()) if definition.has("playerUnits") else [definition.playerStart.duplicate()],"enemyStarts":definition.enemyStarts.slice(0,phase_units(s).size()).duplicate(true)}

static func difficulty_status(s: Dictionary) -> Dictionary:
	var config: Dictionary = C.DIFFICULTIES[s.difficulty].duplicate(true)
	if is_extra(s): config.name="EXTRA"
	var grace: int = opening_grace_for(s)
	var remaining: int = 0
	for timer in s.timing.enemyTimers: remaining = maxi(remaining,grace-timer.activations)
	return {"openingGrace":grace,"graceRemaining":remaining,"openingGraceActive":remaining>0,"notice":config.name + (" · 每名敌人首次到点蓄势，跳过一次行动" if remaining>0 else " · 蓄势结束" if grace>0 else " · 多人错峰出手" if s.battle.enemyUnits.size()>1 else " · 无开场蓄势")}

static func spell_status(s: Dictionary) -> Dictionary:
	var b: Dictionary = s.battle
	var spells: Array = encounters(s)[s.stage].spells
	var definition: Dictionary = spells[s.spellIndex]
	var enemy_hands: Array = []
	var own_hands: Array = []
	for unit in b.enemyUnits:
		for hand in unit.hands:
			if not hand.sealed: enemy_hands.append(hand)
	for unit in b.playerUnits:
		for hand in unit.hands:
			if not hand.sealed: own_hands.append(hand)
	var mechanics: Array = ["none"] if definition.kind == "nonspell" else definition.get("mechanics",[definition.get("mechanic")])
	var spell_number: int = 0
	var spell_total: int = 0
	for i in spells.size():
		if spells[i].kind != "nonspell":
			spell_total += 1
			if i <= s.spellIndex: spell_number += 1
	var status: Dictionary = {"index":s.spellIndex,"total":spells.size(),"kind":definition.get("kind","spell"),"spellNumber":spell_number,"spellTotal":spell_total,"name":definition.name,"description":definition.description,"mechanic":mechanics[0],"mechanics":mechanics.duplicate(),"actionDriven":action_driven(mechanics),"actionStep":b.playerOperations+1,"blockedOps":[],"blockedSources":[],"blockedTargets":[],"hiddenHands":[],"darkActive":false,"frozenHands":[],"immuneHands":[],"bonusSources":[],"notice":""}
	# Presentation correction only: frozen encounter descriptions also identify old saves.
	if not is_extra(s) and definition.get("id", "") == "flandre-alone":
		status.description = str(status.description).replace("中弹只令3秒不能连线", "中弹后1.5秒内无法连线")
	var notices: Array = []
	for mechanic in mechanics:
		match mechanic:
			"darkness":
				var start: int = definition.get("darkStart",2)
				var cycle: int = definition.get("darkCycle",2)
				var step: int = b.playerOperations+1
				status.darknessStep = step
				status.darkActive = step>=start and (step-start)%cycle == 0
				if status.darkActive:
					var index: int = int(floor(float(step-start)/cycle))
					for hands in [own_hands,enemy_hands]:
						if not hands.is_empty(): status.hiddenHands.append(hands[index%hands.size()].id)
					notices.append("暗幕 · 暗：双方各隐藏一只未封存手；灵梦下一次运算完成后转明")
				else: notices.append("暗幕 · 明：全部数字可见；灵梦下一次运算完成后转暗")
			"randomFreeze":
				status.blockedOps.append_array(b.spellState.randomFreeze.ops)
				var frozen_signs: Array = []
				for op in b.spellState.randomFreeze.ops: frozen_signs.append(SIGN[op])
				notices.append("冻结 · 本次随机封"+"、".join(frozen_signs)+"；成功运算后重新抽取两个，允许重复组合")
			"freeze":
				var cycle: Array = definition.get("freezeCycle",[["mul"],["div"]])
				var ops: Array = cycle[b.playerOperations%cycle.size()]
				var next_ops: Array = cycle[(b.playerOperations+1)%cycle.size()]
				status.blockedOps.append_array(ops)
				var signs: Array = []
				var next_signs: Array = []
				for op in ops: signs.append(SIGN[op])
				for op in next_ops: next_signs.append(SIGN[op])
				notices.append("冻结 · 本次封"+"、".join(signs)+"；灵梦运算完成后换为封"+"、".join(next_signs))
			"mind":
				if b.lastOp != null: status.blockedOps.append(b.lastOp)
				notices.append("读心 · 本次操作封"+SIGN[b.lastOp] if b.lastOp != null else "读心 · 下一次操作会封住刚用过的算符")
			"time":
				var every: int = definition.get("timeEvery",3)
				var step: int = status.actionStep
				if step%every == 0 and own_hands.size()>1:
					var locked: Dictionary = own_hands[(int(step/every)-1)%own_hands.size()]
					status.frozenHands.append(locked.id)
					status.blockedTargets.append(locked.id)
					status.blockedSources.append(locked.id)
					notices.append("时停 · 本次"+locked.label+"不能借用或改写")
				else: notices.append("时停 · 每第"+str(every)+"次灵梦运算暂停一手，只剩一手时不锁")
			"portals":
				status.portals=Portal.status(s)
				notices.append(L.NOTICE)
			"periodicBoundary":
				status.periodicBoundary = {"active":true,"axis":"x","wall":"center","wrap":"left-right"}
				notices.append(Z.NOTICE)
			"nestedBoundary":
				status.nestedBoundary = {"active":true,"layers":2,"outerMode":"inverted-180","innerMode":"normal","outsideMode":"normal"}
				notices.append(K.NOTICE)
			"boundary":
				var values: Array = [8,16,24]
				status.bonusSources.append({"id":"boundary","value":values[b.playerOperations%3],"label":"境界借数"})
				notices.append("境界 · 本次额外借"+str(values[b.playerOperations%3])+"；灵梦运算完成后换"+str(values[(b.playerOperations+1)%3]))
			"destruction":
				status.blockedSources.append_array(b.destroyedSources)
				notices.append("破坏 · 借过的敌手在该角色复位前不能再借")
			"sakuyaDouble":
				var activations: int = 0
				for timer in s.timing.enemyTimers:
					for unit in b.enemyUnits:
						if unit.id == timer.unitId and unit.character == "sakuya": activations = timer.activations
				notices.append("时停 · 咲夜下次行动连续演算两次，达标即停" if activations%2 == 1 else "时停 · 咲夜每第二次自己的行动连续演算两次")
			"eternity":
				for unit in b.enemyUnits:
					if unit.character == "eirin":
						for hand in unit.hands:
							status.immuneHands.append(hand.id)
							status.blockedTargets.append(hand.id)
				notices.append("永恒 · 永琳不能被普通反向改写，但仍可借数；BOMB可解除封存")
			"instinct": notices.append("无意识 · 恋只借公共1演算")
			"shikigami": notices.append("式神借数 · 橙可借蓝，蓝可借紫；来源不变")
	var concept: Dictionary = S.status(b,definition)
	for key in ["blockedOps","blockedSources","blockedTargets","immuneHands","bonusSources"]: status[key].append_array(concept[key])
	for key in ["mechanicMarks","links","forecast","takeoverPending"]: status[key] = concept[key]
	for key in ["lamp","fog","nuclear","poison"]:
		if concept.has(key): status[key]=concept[key].duplicate(true)
	if H.active(s): status.nuclear=H.status(s)
	status.merge(J.status(s),true)
	status.merge(B.status(s),true)
	if s.has("timedTakeover"):
		status.unconsciousTimer=s.timedTakeover.duplicate(true);status.unconsciousTimer.remainingMs=maxi(0,s.timedTakeover.nextAtMs-s.timing.nowMs)
		if s.phaseId=="satori-s2":status.unconsciousTimer.actor="koishi";status.unconsciousTimer.presentationOnly=true
		status.takeoverPending=false
		notices.append("无意识 · 恋按固定时间间隔接管，随机执行一次合法操作")
	if "dreamNumbers" in mechanics:
		status.dreamNumbers=dream_status(s)
		for number:Dictionary in status.dreamNumbers.numbers:
			if number.opacity<.1:status.blockedSources.append(number.handId);status.blockedTargets.append(number.handId)
	if s.get("cursorHazards",{}).get("blockedUntilMs",0)>s.timing.nowMs:
		status.blockedOps=["add","sub","mul","div"]
		status.operationBlockedUntilMs=s.cursorHazards.blockedUntilMs
	if "lonelyBullets" in mechanics:notices.append("灵梦双手到4；布娃娃可双向改数，借用累积五档损坏；中弹1.5秒禁连，90秒未完成扣1命后过段")
	if "mazeBullets" in mechanics:notices.append("完整曲线提前预警后同时实化；顺逆无休息交替，下一方向预告与当前曲线重叠；覆盖整屏，拖线光标碰曲线断线，暂存保留")
	if "sealedAssistSources" in mechanics:
		status.numericBlockedReason="芙兰分身仅协助妹红，不能借取或改写"
		for unit:Dictionary in b.enemyUnits:
			if unit.character=="flandre":
				for hand:Dictionary in unit.hands:status.blockedSources.append(hand.id);status.blockedTargets.append(hand.id)
		notices.append(status.numericBlockedReason)
	if FC.active(s):notices.append("BONUS · 收币即时加分，每币10000分；中弹扣1命、不扣币分、2秒禁收；BOMB只清危险弹；到时结算")
	if "agentTeam" in mechanics:notices.append("共同指挥六手 · 灵梦到10，蓝和橙到8；全部封存可提前击破；限时"+str(roundi(C.to_wall_ms(phase_limit(s))/1000))+"秒，未完成也过段，但无符卡奖励")
	if J.survival(s):
		status.blockedOps=["add","sub","mul","div"]
		for hand in own_hands:
			status.blockedSources.append(hand.id);status.blockedTargets.append(hand.id);status.frozenHands.append(hand.id)
		notices.append("耐久16秒 · 切断压力线，避开咲夜向外发射的三十枚蓝色中玉；中弹3秒不能切线；BOMB解除禁切、清压力线，不封自机手，也不跳过耐久")
	elif "eternalPotions" in mechanics:
		notices.append("长生不老药 · 开场只投放一次十瓶药，后续不再时停；避开飞药，碰到仅自机未封存数字变99；封存手与敌方保持")
	if not concept.notice.is_empty(): notices.append(concept.notice)
	var unique: Array = []
	for op in status.blockedOps:
		if op not in unique: unique.append(op)
	status.blockedOps = unique
	if s.get("cursorHazards",{}).get("blockedUntilMs",0)<=s.timing.nowMs and not J.survival(s) and "randomFreeze" not in mechanics and not status.blockedOps.is_empty() and not has_plain_action(s,status):
		status.blockedOps = []
		notices.append("保底 · 无其他基础动作，本次解除算符封印")
	status.notice = "；".join(notices) if not notices.is_empty() else ("非符 · 无特殊效果，双手到10进入符卡" if definition.kind == "nonspell" else "符卡 · 双手到10即可击破")
	if is_extra(s):
		status.notice = status.notice.replace("灵梦", "队伍").replace("双手到10", "全队所有手到10")
		status.description += " 特殊效果：" + status.notice
	if s.has("dollUses"):status.dollDamage={"uses":s.dollUses,"level":mini(4,s.dollUses),"maxLevel":5}
	return status

static func player_sources(s: Dictionary, status: Dictionary) -> Array:
	if FC.active(s):return []
	var out: Array = [] if ("lonelyBullets" in s.battle.mechanics or "dreamNumbers" in s.battle.mechanics) else [{"id":"one","value":1,"label":"公共1","owner":"public"}]
	for owner in ["player","enemy"]:
		for unit in s.battle[owner+"Units"]:
			for hand in unit.hands:
				if not hand.sealed: out.append({"id":hand.id,"value":hand.value,"label":unit.name+"·"+hand.label,"owner":owner})
	for bonus in status.bonusSources:
		var row: Dictionary = bonus.duplicate(true)
		row.owner = "public"
		out.append(row)
	return out.filter(func(row: Dictionary) -> bool: return row.id not in status.blockedSources)

static func has_plain_action(s: Dictionary, status: Dictionary) -> bool:
	var available: Array = player_sources(s,status)
	for owner in ["player","enemy"]:
		for unit in s.battle[owner+"Units"]:
			for hand in unit.hands:
				if hand.sealed or hand.id in status.blockedTargets: continue
				for source in available:
					if source.owner == owner or (source.owner == "public" and owner != "player"): continue
					for op in C.OPERATIONS:
						if op not in status.blockedOps and M.valid_result(hand.value,M.op_result(op,hand.value,source.value)): return true
	return false

static func sources(s: Dictionary, owner: String = "player", unit_id: Variant = null) -> Array:
	return player_sources(s,spell_status(s)) if owner == "player" else M.source_list(s.battle,owner,[],unit_id)

static func display_value(s: Dictionary, id: String) -> String:
	if not MK.balanced(s,id):return "幻象"
	if "fog" in s.battle.mechanics and M.find_hand(s.battle,id)!=null: return "？"
	if id in spell_status(s).hiddenHands: return "？"
	var entry = M.find_hand(s.battle,id)
	if entry != null: return str(entry.hand.value)
	for source in sources(s):
		if source.id == id: return str(source.value)
	return "？"

static func public_log(s: Dictionary) -> Array:
	return s.log.duplicate()

static func conceals_action(s: Dictionary, action: Dictionary) -> bool:
	if MK.marks_active(s):return not MK.balanced(s,action.get("source","")) or not MK.balanced(s,action.get("target","")) or not MK.will_balance(s,action)
	var hidden: Array = spell_status(s).hiddenHands
	if MK.marks_active(s):
		for id:String in s.sisyphusMarks:
			if not MK.balanced(s,id):hidden.append(id)
	if "fog" in s.battle.mechanics: return true
	return action.get("source") in hidden or action.get("target") in hidden

static func progress(s: Dictionary, owner: String = "player") -> Variant:
	return M.progress(s.battle,owner)

static func takeover_period(s:Dictionary)->int:
	return int(round(C.to_game_ms((D.MAIN_TAKEOVER_SECONDS[s.difficulty] if s.phaseId=="satori-s2" and not is_extra(s) else D.TAKEOVER_SECONDS[s.difficulty])*1000)))

static func start_spell(s: Dictionary, origin_override: Dictionary = {}) -> void:
	var encounter: Dictionary = encounters(s)[s.stage]
	var spell: Dictionary = encounter.spells[s.spellIndex]
	var now: int = s.get("timing",{}).get("nowMs",0)
	var revision: int = s.get("timing",{}).get("revision",-1)+1
	s.erase("pendingSpell")
	s.erase("pendingStage")
	s.erase("phaseClearReason")
	s.erase("timedTakeover")
	s.phase = "battle"
	s.battle = {"round":1,"playerOperations":0,"mechanics":["none"] if spell.kind == "nonspell" else spell.get("mechanics",[spell.get("mechanic")]).duplicate(),"lastOp":null,"destroyedSources":[],"playerUnits":[],"enemyUnits":[],"basicLeft":1,"specialLeft":1}
	s.phaseOrigin=origin_override.duplicate(true) if not origin_override.is_empty() else D.origin(spell.id,random_index(s,D.START_POOLS[spell.id].size()),s.difficulty)
	var players: Array=player_definitions(s)
	for i in players.size():
		var player: Dictionary=players[i].duplicate(true)
		player.hands=s.phaseOrigin.playerStarts[i].duplicate()
		s.battle.playerUnits.append(make_unit(player,"player"))
	if is_extra(s): s.battle.extraRules = spell.extraRules.duplicate(true)
	var units: Array = phase_units(s)
	for i in units.size():
		var definition: Dictionary = units[i].duplicate(true)
		definition.hands = phase_starts(s).enemyStarts[i]
		s.battle.enemyUnits.append(make_unit(definition,"enemy"))
	S.initialize(s.battle)
	if "memoryLaser" in s.battle.mechanics:randomize_laser(s)
	refresh_random_freeze(s)
	s.phaseId = spell.id
	Portal.initialize(s)
	refresh_nuclear(s)
	refresh_poison(s)
	s.queuedOperation = null
	s.ruleExtensions = extensions(s)
	s.timing = {"nowMs":now,"phaseStartMs":now,"playerReadyAtMs":now,"publicOneReadyAtMs":now,"publicOneLastUsedAtMs":null,"enemyTimers":[],"revision":revision,"freezeUntilMs":now,"publicOnePauseMs":0}
	for unit in s.battle.enemyUnits: s.timing.enemyTimers.append({"unitId":unit.id,"readyAtMs":now+first_delay_for(s,unit),"periodMs":period_for(s,unit),"activations":0,"resetAtMs":null})
	H.initialize(s)
	J.initialize(s)
	B.initialize(s)
	MK.initialize(s)
	FC.initialize(s)
	s.erase("dollUses")
	if "lonelyBullets" in s.battle.mechanics:s.dollUses=0
	if "unconscious" in s.battle.mechanics:
		var period:int=takeover_period(s)
		s.timedTakeover={"periodMs":period,"nextAtMs":now+period,"count":0}
	if "sakuyaForecast" in s.battle.mechanics:
		for unit in s.battle.enemyUnits:
			if S.forecast_actor(s.battle,unit): S.set_forecast(s.battle,unit.id,S.build_forecast(s.battle,unit.id))
	Q.begin(s,spell,phase_limit(s))
	var encounter_name: String = "芙兰朵露·本体" if encounter.id == "flandre" and s.spellIndex == 0 else encounter.name
	note(s,encounter_name+" · "+spell.name+" · 阶段"+str(s.spellIndex+1)+"/"+str(encounter.spells.size())+" · 生命"+str(s.lives)+" · BOMB "+str(s.bombs))
	if encounter.id == "flandre": note(s,"芙兰阵容 · 四重存在为四体八手；无人符隐藏敌方；恋之迷宫回归本体双手。")
	var starts: Array = []
	for unit in s.battle.playerUnits+s.battle.enemyUnits:
		var values: Array = []
		for hand in unit.hands: values.append(display_value(s,hand.id))
		starts.append(unit.name+" ["+"，".join(values)+"]")
	note(s,"起点 · "+" · ".join(starts))
	note(s,"独立冷却 · BOMB独立即时使用，不占普通冷却；跨边拖拽一次；每次运算后冷却"+str(C.to_wall_ms(V.PLAYER_COOLDOWN_MS)/1000.0)+"秒；公共1实际借用后独立冷却"+str(C.to_wall_ms(PUBLIC_ONE_COOLDOWN_MS)/1000.0)+"秒，可暂存等待 · "+difficulty_status(s).notice+" · "+spell_status(s).notice)

static func freeze_choices(s: Dictionary) -> Array:
	var ops: Array = ["add","sub","mul","div"]
	var choices: Array = []
	for i in ops.size():
		for j in range(i+1,ops.size()):
			var pair: Array = [ops[i],ops[j]]
			if has_plain_action(s,{"blockedOps":pair,"blockedSources":[],"blockedTargets":[],"bonusSources":[]}): choices.append(pair)
	return choices

static func refresh_random_freeze(s: Dictionary) -> void:
	if "randomFreeze" not in s.battle.mechanics: return
	var choices: Array = freeze_choices(s)
	if choices.is_empty(): return # All player hands already sealed; stage completion wins.
	s.battle.spellState.randomFreeze = {"ops":choices[random_index(s,choices.size())].duplicate(),"cycle":s.battle.playerOperations}

static func repair_random_freeze(s: Dictionary, events: Array) -> void:
	if "randomFreeze" not in s.battle.mechanics or M.is_complete(s.battle,"player"): return
	var old_ops: Array = s.battle.spellState.randomFreeze.ops.duplicate()
	if has_plain_action(s,{"blockedOps":old_ops,"blockedSources":[],"blockedTargets":[],"bonusSources":[]}): return
	refresh_random_freeze(s)
	var new_ops: Array = s.battle.spellState.randomFreeze.ops.duplicate()
	if new_ops != old_ops:
		var label: String="敌方改数令当前冻结组合无合法算式 · 重新冻结两个算符"
		bump(s);note(s,label);emit_event(s,events,"freezeRepair",label,{"previousBlockedOps":old_ops,"blockedOps":new_ops})

static func refresh_nuclear(s: Dictionary) -> void:
	if not s.battle.spellState.has("nuclear"): return
	var row: Dictionary={"fireOp":"add","iceSourceId":null,"cycle":s.battle.playerOperations}
	if "nuclearHeat" in s.battle.mechanics:
		row.fireOp = C.OPERATIONS.keys()[random_index(s,4)]
		if "tripleNuclearHeat" in s.battle.mechanics:
			var choices:Array=C.OPERATIONS.keys();choices.erase(s.battle.spellState.nuclear.get("safeOp",""))
			row.safeOp=choices[random_index(s,choices.size())];row.fireOps=C.OPERATIONS.keys().filter(func(op):return op!=row.safeOp);row.fireOp=row.fireOps[0]
	else:
		var choices: Array=S.nuclear_options(s.battle)
		if not choices.is_empty(): row.merge(choices[random_index(s,choices.size())],true)
	s.battle.spellState.nuclear=row

static func refresh_poison(s:Dictionary)->Dictionary:
	if "randomPoison" not in s.battle.mechanics:return {}
	var old:Variant=s.battle.spellState.poison.sourceId;var sources:Array=["one"]
	for unit:Dictionary in s.battle.enemyUnits:
		for hand:Dictionary in unit.hands:
			if not hand.sealed:sources.append(hand.id)
	if sources.size()>1:sources.erase(old)
	var next:String=sources[random_index(s,sources.size())];s.battle.spellState.poison={"sourceId":next,"cycle":s.battle.playerOperations}
	return {"previousSourceId":old,"sourceId":next,"reason":"player_operation"}

static func repair_lamp(s: Dictionary, events: Array) -> void:
	for event in S.repair_lamp(s.battle):
		bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,event)

static func create_run(options: Dictionary = {}) -> Dictionary:
	var difficulty: String = "hard" if is_extra(options) else options.get("difficulty","normal")
	if not C.DIFFICULTIES.has(difficulty): return {}
	var seed_value: int = int(options.get("seed",1)) & 0xffffffff
	var state: Dictionary = {"version":C.VERSION,"seed":seed_value,"randomState":seed_value,"difficulty":difficulty,"stage":0,"spellIndex":0,"lives":C.RULES.maxLives,"bombs":C.BOMB.initial,"phase":"battle","log":[],"battle":null,"practiceMode":"none"}
	if options.get("campaign","main") not in ["main","extra"]: return {}
	if is_extra(options):
		state.campaign = "extra"
		state.difficultyProfile="extra"
	start_spell(state)
	EX.initialize(state)
	return state

static func grant_score_extends(s:Dictionary,events:Array)->void:
	var result:Dictionary=EX.grant(s)
	if result.is_empty():return
	bump(s)
	var label:String="分数奖命 · ＋"+str(result.amount)+"❤ · 当前"+str(s.lives)
	note(s,label);emit_event(s,events,"scoreExtend",label,result)

static func emit_event(s: Dictionary, events: Array, kind: String, label: String, details: Dictionary = {}) -> void:
	var event: Dictionary = {"kind":kind,"label":label}
	event.merge(details,true)
	if kind == "spellResult": event.phaseKind = details.kind
	event.kind = kind
	event.atMs = s.timing.nowMs
	event.state = s.duplicate(true)
	events.append(event)
	if kind == "spellStart": emit_initial_forecast(s,events)

static func emit_initial_forecast(s: Dictionary, events: Array) -> void:
	if "eternalPotions" in s.battle.mechanics and s.hazards.volleyId==0:start_potion_volley(s,events)
	if "sakuyaForecast" not in s.battle.mechanics or s.battle.spellState.get("forecast",[]).is_empty(): return
	for unit in s.battle.enemyUnits:
		if S.forecast_actor(s.battle,unit):
			var label: String="开场时停预告 · 首次行动依序兑现三式；改数或封存仍可令绑定失效"
			note(s,label)
			emit_event(s,events,"sakuyaForecast",label,{"unitId":unit.id,"forecast":s.battle.spellState.forecast.duplicate(true),"opening":true})

static func clear_phase(s: Dictionary, stop_at_round_end: bool, events: Array, reason: String = "clear") -> bool:
	if s.lives <= 0: return false
	if J.active(s):s.hazards.pending=[]
	clear_queue(s,events,"阶段通过，暂存已清空")
	s.phaseClearReason = reason
	var result: Dictionary = Q.settle(s,reason,phase_limit(s))
	grant_score_extends(s,events)
	if not result.is_empty():
		var result_label: String = "符卡获取成功 · +"+str(result.awarded)+"分" if result.capture else ("BONUS结束 · +"+str(result.baseClearAward)+"基础分" if reason=="bonus" else "符卡获取失败 · "+("超时通过" if reason == "timeout" else "本符曾失去生命或使用BOMB") if result.kind != "nonspell" else "非符结算 · +"+str(result.awarded)+"分")
		note(s,result_label)
		emit_event(s,events,"spellResult",result_label,result)
	var status: Dictionary = spell_status(s)
	var label: String = ("时间到 · 存活通过 · " if reason == "timeout" else "") + ("非符通过" if status.kind == "nonspell" else ("BONUS结束 · " if reason=="bonus" else "符卡结束 · " if reason == "timeout" else "符卡击破 · ")+status.name)
	note(s,label)
	emit_event(s,events,"spellBreak",label,{"phaseKind":status.kind,"reason":reason})
	if s.get("practiceMode", "stage" if s.get("practice",false) else "none")=="spell":
		s.phase="won"
		note(s,"单符练习完成")
		emit_event(s,events,"victory","单符练习完成")
		return true
	if s.spellIndex+1 < encounters(s)[s.stage].spells.size():
		if stop_at_round_end:
			s.phase = "spellEnd"
			s.pendingSpell = "advance"
			return true
		s.spellIndex += 1
		start_spell(s)
		emit_event(s,events,"spellStart",("进入非符" if spell_status(s).kind == "nonspell" else "展开符卡 · "+spell_status(s).name)+" · 双方从原定起点出发，BOMB保留")
		return true
	label = "第"+str(s.stage+1)+"关通过 · "+encounters(s)[s.stage].name
	note(s,label)
	emit_event(s,events,"stageClear",label,{"stage":s.stage,"reason":reason})
	if s.get("practice",false) or s.stage == encounters(s).size()-1:
		s.phase = "won"
		note(s,"试炼胜利" if s.get("practice",false) else ("Extra完成 · 三人共同击破机器人灵梦" if is_extra(s) else "六关完成 · 全部非符与符卡通过"))
		emit_event(s,events,"victory","试炼胜利" if s.get("practice",false) else ("Extra通关" if is_extra(s) else "六关通关"))
		return true
	if stop_at_round_end:
		s.phase = "stageEnd"
		s.pendingStage = "advance"
		return true
	s.stage += 1
	s.spellIndex = 0
	start_spell(s)
	emit_event(s,events,"stageStart","进入第"+str(s.stage+1)+"关 · "+encounters(s)[s.stage].name+" · 生命与BOMB保留",{"stage":s.stage,"reason":reason})
	emit_event(s,events,"spellStart","进入非符 · 双方从原定起点出发")
	return true

static func finish(s: Dictionary, stop_at_round_end: bool, events: Array) -> bool:
	if s.lives <= 0: return true
	for unit in s.battle.enemyUnits:
		var timer: Dictionary = {}
		for row in s.timing.enemyTimers:
			if row.unitId == unit.id: timer = row
		if timer.resetAtMs != null or not unit.hands.all(func(hand: Dictionary) -> bool: return hand.sealed): continue
		timer.resetAtMs = s.timing.nowMs+timer.periodMs
		timer.readyAtMs = timer.resetAtMs
		unit.resetAtRound = s.battle.round+1
		H.sync_deadline(s)
		EX.lose_life(s)
		s.lives -= 1
		Q.fail(s,"lifeLost")
		bump(s)
		var label: String = unit.name+"全部"+str(unit.hands.size())+"个目标达成 · 失去一颗❤ · 剩余"+str(s.lives)+( " · "+str(C.to_wall_ms(timer.periodMs)/1000.0)+"秒后该角色回归起点" if s.lives>0 else " · 本次旅程结束")
		note(s,label)
		if s.lives == 0:
			s.phase = "lost"
			if J.survival(s):
				var cancelled:Array=s.hazards.pending.duplicate()
				s.hazards.pending=[]
				for line in cancelled:emit_event(s,events,"enemyLineCancelled","旅程结束 · 压力线消散",{"id":line.id,"reason":"battle_ended"})
			var failed_result: Dictionary = Q.settle(s,"defeat",phase_limit(s))
			if not failed_result.is_empty(): emit_event(s,events,"spellResult","旅程结束 · 本段未获取",failed_result)
		emit_event(s,events,"lifeLost",label,{"unitId":unit.id,"resetAtMs":timer.resetAtMs})
		if s.lives == 0: return true
		var before_bombs: int = s.bombs
		s.bombs = C.BOMB.max
		label = "掉残补给 · BOMB "+str(before_bombs)+"→"+str(s.bombs)+"（补至上限，不累加）"
		note(s,label)
		emit_event(s,events,"bombRefill",label,{"beforeBombs":before_bombs,"bombs":s.bombs,"amount":s.bombs-before_bombs})
	if not J.survival(s) and not FC.active(s) and M.is_complete(s.battle,"player"): return clear_phase(s,stop_at_round_end,events)
	return false

static func write(s: Dictionary, id: String, value: int) -> void:
	var entry = M.find_hand(s.battle,id)
	entry.hand.value = value
	entry.hand.sealed = value == M.goal_of(entry.unit,entry.hand) and MK.balanced(s,id)

static func operation_message(s: Dictionary, action: Dictionary, step: Dictionary, actor: String) -> String:
	if MK.marks_active(s) and conceals_action(s,action):return actor+"运算 · 幻象遮蔽真数，标记等量后揭示"
	var entry = M.find_hand(s.battle,action.target)
	var source = M.find_hand(s.battle,action.source)
	var hidden: Array = spell_status(s).hiddenHands
	if "fog" in s.battle.mechanics:
		for u in s.battle.playerUnits+s.battle.enemyUnits:
			for h in u.hands: hidden.append(h.id)
	var concealed: bool = action.source in hidden or action.target in hidden
	var target_name: String = ("我方" if entry.owner == "player" else "敌方")+"·"+entry.unit.name+"·"+entry.hand.label
	var source_name: String = "借数"
	if source != null: source_name = source.unit.name+"·"+source.hand.label
	else:
		for row in sources(s,"player" if actor == "我方" else "enemy"):
			if row.id == action.source: source_name = row.label
	var before: String = "？" if action.target in hidden else str(step.before)
	var after: String = "？" if action.target in hidden else str(step.value)
	var source_value: String = "？" if action.source in hidden else str(step.sourceValue)
	return actor+"操作：借"+source_name+" "+source_value+"，改"+target_name+" "+before+"→"+after+"；"+("暗数参与 "+SIGN[action.op]+"，算式隐去" if concealed else step.formula)+(" · 达标封存 ✓" if step.sealed else "")

static func reject(code: String, reason: String, formula: String = "") -> Dictionary:
	var out: Dictionary = {"legal":false,"code":code,"reason":reason}
	if not formula.is_empty(): out.formula = formula
	return out

static func explain_with_context(s: Dictionary, action: Dictionary, status: Dictionary, available: Array) -> Dictionary:
	if s.get("cursorHazards",{}).get("blockedUntilMs",0)>s.timing.nowMs:return reject("cursor_blocked","中弹后暂时无法连线")
	if J.survival(s): return reject("survival_locked","永恒的温柔：普通运算锁定，请切断压力线；BOMB可解禁清线，仍须坚持16秒")
	if s.timing.get("freezeUntilMs",0)>s.timing.nowMs: return reject("time_frozen","咲夜正在时停，请等待瓶阵射出")
	if not action.get("type") is String or action.type != "operate" or not action.get("op") is String or not C.OPERATIONS.has(action.op): return reject("invalid_operator","请选择＋、−、×或÷")
	if not action.get("target") is String: return reject("invalid_target","请落到另一方未封存的手上")
	if not action.get("source") is String: return reject("invalid_source","请选择未封存、未被冻结的数字")
	var target = M.find_hand(s.battle,action.get("target",""))
	var source: Variant = null
	for row in available:
		if row.id == action.get("source"): source = row
	if action.op in status.blockedOps: return reject("spell_operator",status.notice)
	if target == null: return reject("invalid_target","请落到另一方未封存的手上")
	if target.hand.sealed: return reject("sealed_target","这只手已经达标封存")
	if action.target in status.immuneHands: return reject("immune_target","蓬莱保护 · 这个位置不能被普通反向改写；仍可借数")
	if action.target in status.blockedTargets: return reject("spell_target",status.notice)
	if action.get("source") in status.blockedSources: return reject("spell_source",status.notice)
	if source == null: return reject("invalid_source","请选择未封存、未被冻结的数字")
	if source.owner == target.owner: return reject("same_side","跨过算符，放到另一方的手上")
	if source.owner == "public" and target.owner != "player": return reject("public_direction","公共借数只用于修改灵梦的手")
	var before: int = target.hand.value
	var operand: int = source.value
	var ordered: Array = [maxi(before,operand),mini(before,operand)] if action.op in ["sub","div"] else [before,operand]
	var expression: String = str(ordered[0])+SIGN[action.op]+str(ordered[1])
	if action.op == "div" and mini(before,operand) == 0: return reject("division_zero","不能除以0",expression)
	if action.op == "div" and maxi(before,operand)%mini(before,operand) != 0: return reject("division_remainder",expression+"不能整除",expression)
	var arithmetic = M.op_result(action.op,before,operand)
	var value = M.action_value(s.battle,"player" if target.owner=="player" else "enemy",action.op,before,operand,source.id)
	var heated: bool = "nuclearHeat" in s.battle.mechanics and S.heat_ops(s.battle).has(action.op)
	var poisoned: bool = target.owner=="player" and "medicinePoison" in s.battle.mechanics and source.id==S.poison_source(s.battle)
	var formula: String = S.formula(action.op,before,operand,int(value),heated,poisoned)
	if not integer(value) or value<0 or value>R.MAX_VALUE: return reject("raw_range","结果必须是0～99的整数（对100取模）",formula)
	if value == before and MK.mark_character(s,action).is_empty(): return reject("no_change",formula+"，落点数字没有变化",formula)
	if MK.action_blocked(s,action):return reject("volcano_blocked","连线穿过富士山，请等待算符转到可绕开的方向")
	var step: Dictionary = {"before":before,"input":before,"sourceValue":source.value,"operand":operand,"raw":M.raw_result(action.op,before,operand),"value":value,"arithmeticValue":arithmetic,"poisoned":poisoned,"formula":formula,"sealed":value == M.goal_of(target.unit,target.hand) and MK.will_balance(s,action)}
	var result: Dictionary = step.duplicate(true)
	result.executions = [step]
	result.targetOwner = target.owner
	result.legal = true
	return result

static func explain_calculation(s: Dictionary, action: Dictionary) -> Dictionary:
	var status: Dictionary = spell_status(s)
	return explain_with_context(s,action,status,player_sources(s,status))

static func calculation(s: Dictionary, action: Dictionary) -> Variant:
	var result: Dictionary = explain_calculation(s,action)
	return result if result.legal else null

static func public_calculation(s: Dictionary, action: Dictionary) -> Dictionary:
	var result: Dictionary = explain_calculation(s,action)
	if MK.marks_active(s) and conceals_action(s,action):
		if not result.legal:return {"legal":false,"concealed":true,"reason":"幻象中的组合无法执行，请换算符或落点","code":"illusion_invalid"}
		var masked:Dictionary=mask_calculation(result,action.op);masked.concealed=true;masked.executions=[];masked.formula="幻象参与运算 · 标记等量时揭示真数";return masked
	if result.legal and S.hijack_due(s.battle):
		return {"legal":true,"takeoverPending":true,"before":null,"input":null,"sourceValue":null,"operand":null,"raw":null,"value":null,"sealed":null,"formula":"恋将接管：随机执行一个合法算式","executions":[]}
	if "fog" in s.battle.mechanics:
		if not result.legal: return {"legal":false,"fogged":true,"code":result.get("code","illegal_action"),"reason":"迷雾中的组合无法执行，请照亮落点后调整"}
		var masked_fog: Dictionary=mask_calculation(result,action.op)
		masked_fog.fogged=true;masked_fog.executions=[]
		return masked_fog
	if action.is_empty() or not conceals_action(s,action): return result
	if not result.legal: return {"legal":false,"concealed":true,"code":"concealed_invalid","reason":"暗幕中的组合无法执行，请换算符或落点"}
	var masked: Dictionary = mask_calculation(result,action.op)
	masked.concealed = true
	masked.executions = []
	for step in result.executions: masked.executions.append(mask_calculation(step,action.op))
	return masked

static func mask_calculation(step: Dictionary, op: String) -> Dictionary:
	var out: Dictionary = step.duplicate(true)
	for key in ["before","input","sourceValue","operand","raw","value","sealed","arithmeticValue"]: out[key] = null
	out.formula = "暗数参与 "+SIGN[op]+" · 结果？"
	return out

static func operations(s: Dictionary) -> Array:
	if FC.active(s):return []
	var out: Array = []
	var status: Dictionary = spell_status(s)
	var available: Array = player_sources(s,status)
	for owner in ["player","enemy"]:
		for unit in s.battle[owner+"Units"]:
			for hand in unit.hands:
				if hand.sealed or hand.id in status.blockedTargets: continue
				for op in C.OPERATIONS:
					if op in status.blockedOps: continue
					for source in available:
						if source.id == "one" and not public_one_ready(s): continue
						if source.owner == owner or (source.owner == "public" and owner != "player"): continue
						var action: Dictionary = {"type":"operate","op":op,"source":source.id,"target":hand.id}
						if explain_with_context(s,action,status,available).legal: out.append(action)
	return out

static func can_bomb(s: Dictionary) -> bool:
	if s.phase!="battle" or s.bombs<=0: return false
	if FC.active(s):return not s.fateCoins.projectiles.is_empty()
	if MK.active(s) and (s.cursorHazards.blockedUntilMs>s.timing.nowMs or not s.mokouHazards.birds.is_empty() or not s.mokouHazards.lasers.is_empty()):return true
	if player_bomb_candidates(s).size()>0:return true
	if J.survival(s) and (not s.hazards.pending.is_empty() or s.hazards.cutBlockedUntilMs>s.timing.nowMs):return true
	var starts: Array=phase_starts(s).enemyStarts
	for i in s.battle.enemyUnits.size():
		var unit: Dictionary=s.battle.enemyUnits[i]
		if unit.resetAtRound!=null: return true
		for j in unit.hands.size():
			if unit.hands[j].sealed or unit.hands[j].value!=starts[i][j]: return true
	return false

static func legal_actions(s: Dictionary) -> Array:
	var out: Array=operations(s) if ready(s) else []
	if can_bomb(s): out.append({"type":"bomb"})
	return out

static func action_key(action: Dictionary) -> String:
	var out: Dictionary = {}
	var keys: Array = action.keys()
	keys.sort()
	for key in keys: out[key] = action[key]
	return JSON.stringify(out,"",false)

static func queue_operand(s: Dictionary, id: String) -> Variant:
	var entry = M.find_hand(s.battle,id)
	if entry != null: return null if entry.hand.sealed else entry.hand.value
	if id == "one": return 1
	for source in spell_status(s).bonusSources:
		if source.id == id: return source.value
	return null

static func queue_binding_valid(s: Dictionary, queued: Variant = null) -> bool:
	var q = s.queuedOperation if queued == null else queued
	return q != null and s.phase == "battle" and q.stage == s.stage and q.spellIndex == s.spellIndex and queue_operand(s,q.action.source) == q.sourceValue and queue_operand(s,q.action.target) == q.targetValue and q.action.source not in s.battle.destroyedSources

static func public_queued_operation(s: Dictionary) -> Variant:
	var q = s.queuedOperation
	if q == null: return null
	var calc: Dictionary = public_calculation(s,q.action)
	var entry = M.find_hand(s.battle,q.action.target)
	var formula: String = calc.get("formula","")
	if formula.is_empty(): formula = "暗数参与 "+SIGN[q.action.op]+" · 结果？" if calc.get("concealed",false) else "到点重新检查符卡限制"
	return {"action":q.action.duplicate(true),"queuedAtMs":q.queuedAtMs,"readyAtMs":action_ready_at(s,q.action),"targetLabel":(entry.unit.name if entry != null else "")+"·"+(entry.hand.label if entry != null else ""),"formula":formula,"concealed":bool(calc.get("concealed",false))}

static func clear_queue(s: Dictionary, events: Array, label: String = "暂存已清空") -> bool:
	if s.queuedOperation == null: return false
	s.queuedOperation = null
	bump(s)
	note(s,label)
	emit_event(s,events,"queueCancelled",label)
	return true

static func invalidate_queue(s: Dictionary, events: Array) -> void:
	if s.queuedOperation != null and not queue_binding_valid(s): clear_queue(s,events,"暂存算式已失效，请重新选择；未消耗冷却。")

static func exact_keys(value: Dictionary, keys: Array) -> bool:
	return value.size() == keys.size() and keys.all(func(key: String) -> bool: return value.has(key))

static func queue_operation(state: Dictionary, action: Dictionary) -> Dictionary:
	if state.phase != "battle" or action_ready(state,action) or action.get("type") != "operate" or not exact_keys(action,["type","source","target","op"]) or calculation(state,action) == null: return {"state":state.duplicate(true),"events":[],"error":"Cannot queue this operation"}
	var s: Dictionary = state.duplicate(true)
	var events: Array = []
	var replacing: bool = s.queuedOperation != null
	s.queuedOperation = {"action":action.duplicate(true),"sourceValue":queue_operand(s,action.source),"targetValue":queue_operand(s,action.target),"queuedAtMs":s.timing.nowMs,"stage":s.stage,"spellIndex":s.spellIndex}
	bump(s)
	var label: String = ("已替换暂存" if replacing else "已暂存一式")+" · "+public_queued_operation(s).formula+" · 冷却完成自动执行"
	note(s,label)
	emit_event(s,events,"queueReplaced" if replacing else "queueStored",label)
	return {"state":s,"events":events}

static func cancel_queued_operation(state: Dictionary) -> Dictionary:
	var s: Dictionary = state.duplicate(true)
	var events: Array = []
	clear_queue(s,events)
	return {"state":s,"events":events}

static func player_bomb_candidates(s:Dictionary)->Array:
	if J.survival(s) or FC.active(s):return []
	var out:Array=[]
	for unit in s.battle.playerUnits:
		for hand in unit.hands:
			if not hand.sealed and MK.balanced(s,hand.id):out.append({"hand":hand,"unit":unit})
	return out

static func use_bomb(s: Dictionary, events: Array) -> void:
	MK.bomb(s)
	FC.bomb(s)
	var before_bombs: int=s.bombs
	var hidden_before:Array=spell_status(s).hiddenHands
	s.bombs-=1
	Q.fail(s,"bombUsed")
	var starts: Array=phase_starts(s).enemyStarts
	var changed: Array=[]
	var unit_ids: Array=[]
	for i in s.battle.enemyUnits.size():
		var unit: Dictionary=s.battle.enemyUnits[i]
		unit_ids.append(unit.id)
		for j in unit.hands.size():
			var hand: Dictionary=unit.hands[j]
			var before: int=hand.value
			var value: int=starts[i][j]
			if hand.sealed or before!=value:
				write(s,hand.id,value)
				changed.append({"id":hand.id,"before":before,"value":value})
		unit.resetAtRound=null
		s.timing.enemyTimers[i].resetAtMs=null
	var cut_block_cleared:bool=J.survival(s) and s.hazards.cutBlockedUntilMs>s.timing.nowMs
	if J.survival(s):s.hazards.cutBlockedUntilMs=s.timing.nowMs
	var player_seal:Variant=null
	var candidates:Array=player_bomb_candidates(s)
	if not candidates.is_empty():
		var picked:Dictionary=candidates[random_index(s,candidates.size())]
		var hand:Dictionary=picked.hand
		var goal:int=M.goal_of(picked.unit,hand)
		player_seal={"id":hand.id,"unitId":picked.unit.id,"before":hand.value,"value":goal,"goal":goal,"sealed":true}
		write(s,hand.id,goal)
	var hidden: Array=spell_status(s).hiddenHands
	if player_seal!=null and (player_seal.id in hidden_before or "fog" in s.battle.mechanics):player_seal.before=null
	for row in changed:
		if row.id in hidden or "fog" in s.battle.mechanics:
			row.before=null
			row.value=null
	var label: String=C.BOMB.name+" · BOMB "+str(before_bombs)+"→"+str(s.bombs)+" · 敌方全部数字恢复本段抽到的起点并解封；随机封存一只自机未封手（若有）；各方冷却不变。"
	if FC.active(s):label=C.BOMB.name+" · 清除危险弹，钱币保留，计数不变"
	if J.survival(s):label=C.BOMB.name+" · BOMB "+str(before_bombs)+"→"+str(s.bombs)+" · 解除禁切，清除压力线，敌方回起点；自机手保持，耐久继续。"
	note(s,label)
	emit_event(s,events,"bombUsed",label,{"beforeBombs":before_bombs,"bombs":s.bombs,"changed":changed,"unitIds":unit_ids,"playerSeal":player_seal,"cutBlockCleared":cut_block_cleared})

static func conceal_details(s: Dictionary, action: Dictionary, details: Dictionary) -> Dictionary:
	if not conceals_action(s,action): return details
	var out: Dictionary = details.duplicate(true)
	out.concealed = true
	for key in ["before","input","sourceValue","operand","raw","value","sealed","arithmeticValue"]:
		if out.has(key): out[key] = null
	if out.has("formula"): out.formula = "暗数参与 "+SIGN[action.op]+" · 结果？"
	if out.has("executions"):
		out.executions = []
		for step in details.executions: out.executions.append(conceal_details(s,action,step))
	return out

static func complete_activation(s: Dictionary, b: Dictionary, unit: Dictionary, timer: Dictionary, stopped: bool, forecast: bool, events: Array) -> void:
	if stopped:
		S.set_forecast(b,unit.id,[])
		var label: String = ("机器人时停结束 · 时钟恢复" if is_extra(s) else "咲夜时停结束 · 时钟恢复")
		note(s,label)
		emit_event(s,events,"timeStopEnd",label,{"unitId":unit.id})
	elif forecast and s.phase == "battle" and timer.resetAtMs == null:
		S.set_forecast(b,unit.id,S.build_forecast(b,unit.id))
		var formulas: Array = []
		for row in b.spellState.forecast: formulas.append(row.formula)
		var label: String = ("机器人预告下次时停 · " if is_extra(s) else "咲夜预告下次时停 · ")+" → ".join(formulas)
		note(s,label)
		emit_event(s,events,"sakuyaForecast",label,{"unitId":unit.id,"forecast":b.spellState.forecast.duplicate(true)})
	if H.active(s) and unit.id=="utsuho" and s.phase=="battle":
		var event: Dictionary=H.new_cycle(s)
		var details: Dictionary=event.duplicate(true)
		details.nuclear=H.status(s)
		bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,details)
	repair_random_freeze(s,events)
	for event in S.after_enemy(b,unit.id):
		note(s,event.label)
		emit_event(s,events,event.kind,event.label,event)

static func choose_enemy_action(s: Dictionary,index: int,step: int,count: int,stopped: bool,forecast: bool,live: bool) -> Variant:
	var b: Dictionary=s.battle
	var unit: Dictionary=b.enemyUnits[index]
	var timer: Dictionary=s.timing.enemyTimers[index]
	var definition: Dictionary = encounters(s)[s.stage].spells[s.spellIndex]
	var ai_board: Dictionary = {"round":b.round,"playerOperations":b.playerOperations,"mechanics":b.mechanics,"spellState":b.spellState.duplicate(true),"playerUnits":b.playerUnits,"enemyUnits":b.enemyUnits}
	if b.has("extraRules"): ai_board.extraRules = b.extraRules.duplicate(true)
	var timing: Dictionary = s.timing.duplicate(true)
	timing.merge({"beatMs":C.TIMING.beatMs,"phaseLimitMs":phase_limit(s),"playerCooldownMs":V.PLAYER_COOLDOWN_MS},true)
	var context: Dictionary = {"lives":s.lives,"bombs":s.bombs,"specialLeft":b.specialLeft,"playerOperations":b.playerOperations,"maxBombs":C.BOMB.max,"turnLimit":turn_limit(s),"unitIndex":index,"stepIndex":step,"count":count,"stepsThisResponse":count,"enemyStarts":phase_starts(s).enemyStarts,"lastOp":b.lastOp,"destroyedSources":b.destroyedSources.duplicate(),"openingGrace":opening_grace_for(s),"timing":timing,"phase":{"kind":definition.kind,"mechanics":definition.get("mechanics",[definition.get("mechanic")]).duplicate(),"darkStart":definition.get("darkStart",2),"darkCycle":definition.get("darkCycle",2),"freezeCycle":definition.get("freezeCycle",[["mul"],["div"]]),"timeEvery":definition.get("timeEvery",3)}}
	var action = S.planned_action(b,unit.id,timer.activations,step) if stopped and forecast else O.choose_timed(ai_board,unit.id,C.DIFFICULTIES[s.difficulty].get("opponentPolicy",s.difficulty),context)
	if live and stopped: action=S.live_action(b,unit.id,action,step==0)
	return action

static func start_potion_volley(s:Dictionary,events:Array)->void:
	if s.hazards.volleyId!=0:return
	var b:Dictionary=s.battle
	var hazard_event: Dictionary=J.volley(s)
	s.timing.freezeUntilMs=s.hazards.frozenUntilMs
	s.timing.playerReadyAtMs=maxi(s.timing.playerReadyAtMs,s.timing.nowMs)+J.FREEZE_MS
	b.basicLeft=0;b.specialLeft=0
	if s.timing.publicOneReadyAtMs>s.timing.nowMs:
		s.timing.publicOneReadyAtMs+=J.FREEZE_MS
		s.timing.publicOnePauseMs+=J.FREEZE_MS
	for other in s.timing.enemyTimers:
		other.readyAtMs+=J.FREEZE_MS
		if other.resetAtMs!=null:other.resetAtMs=other.readyAtMs
	note(s,hazard_event.label);emit_event(s,events,hazard_event.kind,hazard_event.label,hazard_event)

static func enemy_activation(s: Dictionary, index: int, events: Array, opening_demo: bool = false) -> void:
	var b: Dictionary = s.battle
	var unit: Dictionary = b.enemyUnits[index]
	var timer: Dictionary = s.timing.enemyTimers[index]
	if not opening_demo:
		timer.activations += 1
		timer.readyAtMs = s.timing.nowMs+timer.periodMs
	bump(s)
	if "mokouAssist" in b.mechanics and unit.character=="flandre":
		mokou_assist(s,index,events);return
	if unit.character=="doll":return
	if unit.character=="dream_number":
		dream_activation(s,index,events);return
	if not opening_demo and timer.activations <= opening_grace_for(s):
		H.sync_deadline(s)
		var label: String = unit.name+"首次冷却到点蓄势，跳过一次行动"
		note(s,label)
		emit_event(s,events,"enemyGrace",label,{"unitId":unit.id,"index":index,"activation":timer.activations})
		return
	if H.active(s) and unit.id=="utsuho":
		var hazard: Dictionary=H.expire(s)
		bump(s);note(s,hazard.label);emit_event(s,events,hazard.kind,hazard.label,hazard)
		invalidate_queue(s,events)
	if "eternalPotions" in b.mechanics and unit.character=="sakuya" and s.hazards.volleyId==0:
		start_potion_volley(s,events)
		return
	if J.survival(s):
		begin_enemy_line(s,index,events)
		return
	var live: bool = "sakuyaLive" in b.mechanics and unit.character=="sakuya"
	var forecast: bool = "sakuyaForecast" in b.mechanics and S.forecast_actor(b,unit)
	var stopped: bool = (forecast or live) and int(timer.activations)%2 == 1
	var count: int = 2 if live and stopped else S.forecast_count(b) if forecast and stopped else 2 if "sakuyaDouble" in b.mechanics and unit.character == "sakuya" and int(timer.activations)%2 == 1 else 1
	if count > 1:
		var label: String = ("机器人第" if is_extra(s) else "咲夜第")+str(timer.activations)+("次行动发动时停 · 连续执行两次当前合法运算" if live else "次行动发动时停 · 逐条兑现预告，失效空放，达标即停")
		note(s,label)
		emit_event(s,events,"timeStopStart" if stopped else "enemyAbility",label,{"unitId":unit.id,"index":index,"activation":timer.activations,"stepCount":count,"forecast":b.spellState.get("forecast",[]).duplicate(true)})
	for step in count:
		var action = choose_enemy_action(s,index,step,count,stopped,forecast,live)
		if stopped and forecast and action == null:
			var label: String = ("机器人时停第" if is_extra(s) else "咲夜时停第")+str(step+1)+"式 · 预告数字已改变或封存，空放"
			note(s,label)
			emit_event(s,events,"forecastMiss",label,{"unitId":unit.id,"step":step,"activation":timer.activations,"stepCount":count,"plan":b.spellState.get("forecast",[])[step].duplicate(true) if step < b.spellState.get("forecast",[]).size() else {}})
			continue
		var legal: Array = M.legal_operations(b,"enemy",unit.id)
		if action == null and legal.is_empty():
			var label: String = unit.name+" · 当前强制借数没有合法算式，跳过本次行动"
			note(s,label)
			emit_event(s,events,"enemyPass",label,{"unitId":unit.id})
			break
		if action == null or not legal.any(func(row: Dictionary) -> bool: return action_key(row) == action_key(action)):
			push_error("TN22 opponent returned an illegal or missing action")
			return
		var source: Dictionary = {}
		for row in sources(s,"enemy",unit.id):
			if row.id == action.source: source = row
		var entry = M.find_hand(b,action.target)
		var before: int = entry.hand.value
		var value: int = int(M.action_value(b,"enemy",action.op,before,source.value,source.id))
		var ordered: Array = [maxi(before,source.value),mini(before,source.value)] if action.op in ["sub","div"] else [before,source.value]
		var formula: String = S.formula(action.op,before,source.value,value,"nuclearHeat" in b.mechanics and S.heat_ops(b).has(action.op))
		var label: String = operation_message(s,action,{"before":before,"value":value,"formula":formula,"sourceValue":source.value,"sealed":value == M.goal_of(entry.unit,entry.hand)},"敌方")
		var details: Dictionary = conceal_details(s,action,{"unitId":unit.id,"index":index,"step":step,"stepCount":count,"activation":timer.activations,"source":action.source,"target":action.target,"op":action.op,"before":before,"raw":value,"value":value,"formula":formula,"sealed":value == M.goal_of(entry.unit,entry.hand),"sourceValue":source.value,"operand":source.value})
		note(s,label)
		write(s,action.target,value)
		repair_lamp(s,events)
		bump(s)
		emit_event(s,events,"enemyOperate",label,details)
		invalidate_queue(s,events)
		if finish(s,false,events) or timer.resetAtMs != null:
			if s.phase != "battle": clear_queue(s,events,"本次旅程结束，暂存已清空")
			complete_activation(s,b,unit,timer,stopped,forecast,events)
			return
	complete_activation(s,b,unit,timer,stopped,forecast,events)

static func move_clock(s: Dictionary, to_ms: int, events: Array) -> void:
	var old_ms: int = s.timing.nowMs
	var old_round: int = s.battle.round
	s.timing.nowMs = to_ms
	s.battle.round = round_at(s,to_ms)
	for event:Dictionary in B.sweep(s,old_ms,to_ms):
		apply_cursor_event(s,event,events)
		if s.phase != "battle":return
	for hazard_event in J.advance(s,old_ms,to_ms):
		invalidate_queue(s,events)
		bump(s);note(s,hazard_event.label);emit_event(s,events,hazard_event.kind,hazard_event.label,hazard_event)
	s.battle.round = round_at(s,to_ms)
	if old_round != s.battle.round:
		bump(s)
		var status: Dictionary = spell_status(s)
		if not status.actionDriven:
			var label: String = "第"+str(s.battle.round)+"拍 · "+status.notice
			note(s,label)
			emit_event(s,events,"beat",label,{"round":s.battle.round})
	for index in s.timing.enemyTimers.size():
		var timer: Dictionary = s.timing.enemyTimers[index]
		var old: Dictionary = s.battle.enemyUnits[index]
		if timer.resetAtMs != null and timer.resetAtMs <= to_ms:
			var ids: Array = []
			for hand in old.hands: ids.append(hand.id)
			var definition: Dictionary = phase_units(s)[index].duplicate(true)
			definition.hands = phase_starts(s).enemyStarts[index]
			s.battle.enemyUnits[index] = make_unit(definition,"enemy")
			s.battle.destroyedSources = s.battle.destroyedSources.filter(func(id: String) -> bool: return id not in ids)
			timer.resetAtMs = null
			repair_lamp(s,events)
			repair_random_freeze(s,events)
			bump(s)
			var values: Array = []
			for hand in s.battle.enemyUnits[index].hands: values.append(display_value(s,hand.id))
			var label: String = old.name+"冷却结束，回归本阶段起点 ["+"，".join(values)+"]"
			note(s,label)
			emit_event(s,events,"unitReset",label,{"unitId":old.id,"index":index})
		elif timer.resetAtMs != null: old.resetAtRound = s.battle.round+1
	if not s.battle.basicLeft and to_ms >= s.timing.playerReadyAtMs:
		s.battle.basicLeft = 1
		s.battle.specialLeft = 1
		bump(s)
		emit_event(s,events,"playerReady","灵梦冷却完成 · 可先用BOMB，再拖拽一次")
	if old_ms < s.timing.publicOneReadyAtMs and to_ms >= s.timing.publicOneReadyAtMs:
		bump(s)
		emit_event(s,events,"publicOneReady","公共1冷却完成 · 可借用或执行已暂存的一式",{"sourceId":"one","readyAtMs":s.timing.publicOneReadyAtMs,"periodMs":PUBLIC_ONE_COOLDOWN_MS})

static func advance_time(state: Dictionary, to_ms: int, inclusive: bool = true) -> Dictionary:
	if to_ms < state.timing.nowMs or to_ms > 9007199254740991: return {"state":state.duplicate(true),"events":[],"error":"Time must be a monotone safe integer"}
	var result: Dictionary=_advance_owned(state.duplicate(true),to_ms,inclusive)
	if result.has("error"):return {"state":state.duplicate(true),"events":[],"error":result.error}
	return result

## Private transaction helper: caller owns s; pointer batches copy only once.
## Intermediate event snapshots remain detached and every sampled segment is processed.
static func _advance_owned(s: Dictionary, to_ms: int, inclusive: bool = true) -> Dictionary:
	var events: Array = []
	if s.phase != "battle": return {"state":s,"events":events}
	while s.phase == "battle":
		var limit: int = s.timing.phaseStartMs+phase_limit(s)
		var now: int = s.timing.nowMs
		var next_enemy: int = 9007199254740991
		var next_reset: int = 9007199254740991
		for timer in s.timing.enemyTimers:
			if (timer.readyAtMs <= to_ms if inclusive else timer.readyAtMs < to_ms): next_enemy = mini(next_enemy,timer.readyAtMs)
			if timer.resetAtMs != null: next_reset = mini(next_reset,timer.resetAtMs)
		var next_ready: int = 9007199254740991 if s.battle.basicLeft else s.timing.playerReadyAtMs
		var next_one: int = s.timing.publicOneReadyAtMs if s.timing.publicOneReadyAtMs > now else 9007199254740991
		var next_beat: int = s.timing.phaseStartMs+s.battle.round*C.TIMING.beatMs
		var next: int = mini(mini(mini(mini(mini(limit,next_enemy),next_reset),next_ready),next_one),next_beat)
		if s.has("timedTakeover"):next=mini(next,int(s.timedTakeover.nextAtMs))
		if MK.active(s) and MK.mode(s)!="volcano":next=mini(next,int(s.mokouHazards.nextAtMs))
		if FC.active(s):next=mini(next,int(s.fateCoins.nextAtMs))
		if J.survival(s):
			for pending in s.hazards.pending:next=mini(next,int(pending.endAtMs))
		if next > to_ms:
			move_clock(s,to_ms,events)
			invalidate_queue(s,events)
			break
		if next < now: return {"state":s,"events":[],"error":"Clock queue contains a past event"}
		move_clock(s,next,events)
		if s.phase != "battle":break
		invalidate_queue(s,events)
		if next >= limit:
			# The doll spell charges one life only on unresolved timeout, then advances.
			if "lonelyBullets" in s.battle.mechanics and not M.is_complete(s.battle,"player"):
				cursor_life_lost(s,events,"90秒内未封存双手")
				if s.phase=="lost":break
			# Survival at the deadline advances the phase; no new attack starts at that exact instant.
			if not finish(s,false,events) and s.phase == "battle": clear_phase(s,false,events,"survival" if J.survival(s) else ("bonus" if FC.active(s) else "timeout"))
			break
		if s.has("timedTakeover") and s.timedTakeover.nextAtMs<=next:
			timed_takeover(s,events)
			if s.phase!="battle":break
		if J.survival(s):
			commit_enemy_lines(s,events)
			if s.phase!="battle":break
		if s.queuedOperation != null and action_ready(s,s.queuedOperation.action):
			var action: Dictionary = s.queuedOperation.action.duplicate(true)
			if calculation(s,action) == null: clear_queue(s,events,"暂存算式已失效，请重新选择；未消耗冷却。")
			else:
				var phase: String = str(s.stage)+":"+str(s.spellIndex)
				s.queuedOperation = null
				bump(s)
				emit_event(s,events,"queueExecuted","暂存算式到点执行")
				perform_action(s,action,{},events)
				if s.phase != "battle": break
				if phase != str(s.stage)+":"+str(s.spellIndex):
					if next == to_ms: break
					continue
		if inclusive or next < to_ms:
			for i in s.timing.enemyTimers.size():
				if s.timing.enemyTimers[i].readyAtMs <= next:
					enemy_activation(s,i,events)
					if s.phase != "battle": break
		if next == to_ms: break
	return {"state":s,"events":events}

static func advance_wall_time(state: Dictionary, to_ms: float, inclusive: bool = true) -> Dictionary:
	if not is_finite(to_ms) or to_ms < 0: return {"state":state.duplicate(true),"events":[],"error":"Wall time must be finite and monotone"}
	var game_ms: float = C.to_game_ms(to_ms)
	var nearest: float = floor(game_ms+0.5)
	var at: int = int(nearest if absf(game_ms-nearest) <= 2.0*2.220446049250313e-16*maxf(1,absf(game_ms)) else floor(game_ms))
	return advance_time(state,at,inclusive)

## Math.imul low 32 bits without overflowing signed int64 for two uint32 inputs.
static func imul32(a: int, b: int) -> int:
	var low: int = (a & 0xffff)*(b & 0xffff)
	var cross: int = (((a >> 16) & 0xffff)*(b & 0xffff)+(a & 0xffff)*((b >> 16) & 0xffff)) & 0xffff
	return (low+(cross<<16)) & 0xffffffff

static func random_index(s: Dictionary, length: int) -> int:
	if length <= 0: return -1
	var limit: int = int(floor(4294967296.0/length))*length
	while true:
		s.randomState = (int(s.randomState)+0x6D2B79F5) & 0xffffffff
		var t: int = s.randomState
		t = imul32(t^(t>>15),t|1)
		t = (t^((t+imul32(t^(t>>7),t|61)) & 0xffffffff)) & 0xffffffff
		var value: int = (t^(t>>14)) & 0xffffffff
		if value < limit: return value%length
	return -1

static func perform_action(s: Dictionary, submitted: Dictionary, options: Dictionary, events: Array) -> Dictionary:
	var b: Dictionary = s.battle
	var action: Dictionary = submitted
	var stop_at_round_end: bool = options.get("stopAtRoundEnd",false)
	if action.type!="bomb": clear_queue(s,events,"已手动运算，暂存已清空")
	if action.type == "bomb":
		bump(s)
		use_bomb(s,events)
		if J.active(s):
			for pending in s.hazards.pending:
				emit_event(s,events,"enemyLineCancelled","BOMB解除正在执行的敌方运算线",{"id":pending.id,"reason":"bomb"})
			s.hazards.pending=[]
		repair_lamp(s,events)
		repair_random_freeze(s,events)
		invalidate_queue(s,events)
		if s.queuedOperation!=null and calculation(s,s.queuedOperation.action)==null: clear_queue(s,events,"BOMB复位后暂存不再符合当前符卡限制，已取消；未消耗冷却。")
		finish(s,stop_at_round_end,events)
		return s
	if S.hijack_due(b):
		var pool: Array = operations(s)
		action = pool[random_index(s,pool.size())]
		var label: String = ("无意识再演 · 机器人替换本次算式，从" if is_extra(s) else "无意识接管 · 恋替换本次算式，从")+str(pool.size())+"个合法双向算式中等概率执行一个"
		note(s,label)
		emit_event(s,events,"unconsciousTakeover",label,{"submitted":submitted.duplicate(true),"action":action.duplicate(true),"candidateCount":pool.size()})
	var hazard_safe: bool = S.nuclear_status(b).get("safetyBypass",false) if b.spellState.has("nuclear") else false
	var result: Dictionary = calculation(s,action)
	var label: String = operation_message(s,action,result,"我方")
	if MK.marks_active(s) and conceals_action(s,action):label="我方借数运算 · 幻象遮蔽真数，标记等量后揭示"
	var raw_details: Dictionary = result.duplicate(true)
	var actor = M.find_hand(b,action.target)
	if actor == null or actor.owner != "player": actor = M.find_hand(b,action.source)
	var actor_id: String = str(actor.unit.id) if is_extra(s) and actor != null and actor.owner == "player" else "reimu"
	raw_details.merge({"source":action.source,"target":action.target,"op":action.op,"unitId":actor_id,"index":0},true)
	var details: Dictionary = conceal_details(s,action,raw_details)
	b.basicLeft = 0
	b.specialLeft = 0
	b.lastOp = action.op
	s.timing.playerReadyAtMs = s.timing.nowMs+V.PLAYER_COOLDOWN_MS
	if action.source == "one":
		s.timing.publicOnePauseMs=0
		s.timing.publicOneLastUsedAtMs = s.timing.nowMs
		s.timing.publicOneReadyAtMs = s.timing.nowMs+PUBLIC_ONE_COOLDOWN_MS
	bump(s)
	var source = M.find_hand(b,action.source)
	if "destruction" in spell_status(s).mechanics and source != null and source.owner == "enemy" and action.source not in b.destroyedSources: b.destroyedSources.append(action.source)
	note(s,label)
	MK.add_mark(s,action)
	write(s,action.target,int(result.value))
	b.playerOperations += 1
	if s.has("dollUses") and str(action.source).begins_with("e-doll-"):s.dollUses+=1
	emit_event(s,events,"playerOperate",label,details)
	if result.get("poisoned",false):
		var poison_event: Dictionary={"source":action.source,"target":action.target,"before":result.before,"value":0,"arithmeticValue":result.arithmeticValue}
		emit_event(s,events,"poisonApplied","药效生效 · 借数结果直接归0，普通算术结果不先封存",poison_event)
	for event in S.resolve_disaster(b,action,hazard_safe):
		bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,event)
	var phase: String = str(s.stage)+":"+str(s.spellIndex)
	if finish(s,stop_at_round_end,events) or s.phase != "battle" or phase != str(s.stage)+":"+str(s.spellIndex): return s
	for event in S.after_operation(b,encounters(s)[s.stage].spells[s.spellIndex],action):
		if event.kind=="laserAim":
			randomize_laser(s);event.target=b.spellState.laser.target;event.label="魔理沙记忆 · 随机瞄准一只未封存手；再2式开炮"
		bump(s)
		note(s,event.label)
		emit_event(s,events,event.kind,event.label,event)
	if "relayRan" in b.mechanics and b.playerOperations == 1 and not b.spellState.get("openingRelayDone",true):
		b.spellState.openingRelayDone = true
		for index in b.enemyUnits.size():
			if b.enemyUnits[index].id == "ran":
				var relay_label: String = "式神开场 · 蓝立即借紫演算一次，之后按原冷却行动"
				note(s,relay_label);emit_event(s,events,"openingRelay",relay_label,{"unitId":"ran","source":b.spellState.relay.ran.source})
				enemy_activation(s,index,events,true)
				break
		if s.phase != "battle": return s
	var poison_change:Dictionary=refresh_poison(s)
	if not poison_change.is_empty():emit_event(s,events,"poisonShift","药标记随机换到新的借数来源",poison_change)
	refresh_nuclear(s)
	refresh_random_freeze(s)
	if b.spellState.has("nuclear"):
		emit_event(s,events,"nuclearRefresh",S.status(b).notice,{"nuclear":S.nuclear_status(b)})
	invalidate_queue(s,events)
	if "darkness" in b.mechanics and not M.is_complete(b,"player"):
		var status: Dictionary = spell_status(s)
		note(s,status.notice)
		emit_event(s,events,"darkShift",status.notice,{"darkActive":status.darkActive,"darknessStep":status.darknessStep})
	if action_driven(b.mechanics) and "darkness" not in b.mechanics and not M.is_complete(b,"player"):
		var status: Dictionary = spell_status(s)
		note(s,status.notice)
		emit_event(s,events,"spellShift",status.notice,{"actionStep":status.actionStep,"blockedOps":status.blockedOps,"bonusSources":status.bonusSources,"mechanicMarks":status.mechanicMarks})
	finish(s,stop_at_round_end,events)
	return s

## Validate a single submission without enumerating every board operation.
## Keep the same readiness, exact shape and calculation rules as legal_actions.
static func action_legal(s: Dictionary, action: Dictionary) -> bool:
	if not action.get("type") is String: return false
	if action.type == "bomb": return exact_keys(action,["type"]) and can_bomb(s)
	if action.type != "operate" or not exact_keys(action,["type","source","target","op"]): return false
	if not action.source is String or not action.target is String or not action.op is String: return false
	return action_ready(s,action) and not FC.active(s) and explain_calculation(s,action).legal

static func resolve_action(state: Dictionary, action: Dictionary, options: Dictionary = {}) -> Dictionary:
	if not action_legal(state,action): return {"state":state.duplicate(true),"events":[],"error":"Illegal action"}
	var s: Dictionary = state.duplicate(true)
	var events: Array = []
	perform_action(s,action,options,events)
	return {"state":s,"events":events}

static func apply_action(state: Dictionary, action: Dictionary, options: Dictionary = {}) -> Dictionary:
	return resolve_action(state,action,options).state

static func preview(state: Dictionary, action: Dictionary) -> Variant:
	if action.get("type") == "operate" and S.hijack_due(state.battle): return null
	var result: Dictionary = resolve_action(state,action,{"stopAtRoundEnd":true})
	return null if result.has("error") else result.state

static func observe(state: Dictionary) -> Dictionary:
	var s: Dictionary = state.duplicate(true)
	s.seed = 0
	s.erase("randomState")
	s.erase("phaseOrigin")
	var hidden: Array = spell_status(state).hiddenHands
	for owner in ["player","enemy"]:
		for unit in s.battle[owner+"Units"]:
			for hand in unit.hands:
				if hand.id in hidden: hand.value = null
	if s.queuedOperation != null:
		if s.queuedOperation.action.source in hidden: s.queuedOperation.sourceValue = null
		if s.queuedOperation.action.target in hidden: s.queuedOperation.targetValue = null
	return s

static func cool_reactor(state: Dictionary, ice_id: String, cycle: int) -> Dictionary:
	var error: String=H.quench_error(state,ice_id,cycle)
	if not error.is_empty(): return {"state":state.duplicate(true),"events":[],"error":error}
	var s: Dictionary=state.duplicate(true)
	var events: Array=[]
	var event: Dictionary=H.quench(s,ice_id)
	bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,event)
	return {"state":s,"events":events}

static func action_label(s: Dictionary, action: Dictionary) -> String:
	return C.BOMB.name+" · 消耗1枚BOMB" if action.get("type") == "bomb" else public_calculation(s,action).get("formula","非法运算")

static func state_key(state: Dictionary) -> String:
	var s: Dictionary = state.duplicate(true)
	s.erase("log")
	return JSON.stringify(s,"",false)

static func integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and absf(float(value)) <= 9007199254740991.0 and float(value) == floor(float(value))

static func nonnegative_integer(value: Variant) -> bool:
	return integer(value) and value >= 0

## Total validator: malformed save data returns a reason before dereferencing it.
static func state_error(s: Variant) -> String:
	if not SaveShape.valid(s): return "invalid save field types"
	if has_legacy_save_data(s): return "unsupported legacy save data"
	if not s is Dictionary or not s.has_all(["version","difficulty","stage","spellIndex","randomState","phase","lives","bombs","battle","timing","queuedOperation"]): return "state shape"
	if not s.version is String or s.version != C.VERSION: return "version"
	if s.has("campaign") and (not s.campaign is String or s.campaign not in ["main","extra"]): return "campaign"
	if not s.get("ruleExtensions") is Array or s.ruleExtensions != extensions(s): return "rule extension"
	if not s.difficulty is String or not C.DIFFICULTIES.has(s.difficulty) or not integer(s.stage) or s.stage<0 or s.stage>=encounters(s).size(): return "encounter"
	if not integer(s.randomState) or s.randomState<0 or s.randomState>4294967295: return "random state"
	if not s.phase is String or s.phase not in ["battle","won","lost","draw","roundEnd","spellEnd","stageEnd"]: return "phase"
	if s.has("practice") and not s.practice is bool: return "practice flag"
	if s.get("practiceMode","none") not in ["none","stage","spell"] or (s.get("practiceMode","none")!="none")!=s.get("practice",false):return "practice mode"
	if is_extra(s) and (s.difficulty!="hard" or s.get("difficultyProfile")!="extra"):return "extra profile"
	var encounter: Dictionary = encounters(s)[int(s.stage)]
	if not integer(s.spellIndex) or s.spellIndex<0 or s.spellIndex>=encounter.spells.size(): return "spell"
	if s.get("phaseId") != encounter.spells[int(s.spellIndex)].id: return "stable phase id"
	var units: Array = phase_units(s)
	if not D.valid_origin(s.get("phaseOrigin"),s.phaseId,fixed_origin(s),s.difficulty): return "phase origin"
	if not integer(s.lives) or s.lives<0  or (s.lives != 0 if s.phase == "lost" else s.lives == 0): return "lives"
	if not integer(s.bombs) or s.bombs<0 or s.bombs>C.BOMB.max: return "bomb inventory"
	for key in ["deck","ownedSupports","equipped","reward","rng","nextUid"]:
		if s.has(key): return "removed card/support system"
	if not s.battle is Dictionary or not s.battle.has_all(["lastOp","spellState","playerOperations","destroyedSources","mechanics","round","basicLeft","specialLeft","playerUnits","enemyUnits"]): return "battle shape"
	var b: Dictionary = s.battle
	if b.lastOp != null and (not b.lastOp is String or not C.OPERATIONS.has(b.lastOp)): return "last operator"
	if not b.spellState is Dictionary: return "spell state"
	if not nonnegative_integer(b.playerOperations): return "player operation count"
	if not b.destroyedSources is Array or not b.mechanics is Array: return "mechanics shape"
	for mechanic in b.mechanics:
		if not mechanic is String: return "mechanics shape"
	var expected_mechanics: Array = ["none"] if encounter.spells[int(s.spellIndex)].kind == "nonspell" else encounter.spells[int(s.spellIndex)].get("mechanics",[encounter.spells[int(s.spellIndex)].get("mechanic")])
	if b.mechanics != expected_mechanics: return "phase mechanics"
	if is_extra(s):
		if not b.get("extraRules") is Dictionary or b.extraRules != encounter.spells[int(s.spellIndex)].extraRules: return "extra mechanics"
	elif b.has("extraRules"): return "unexpected extra mechanics"
	if not integer(b.round) or b.round<1 or b.round>turn_limit(s): return "round"
	if not integer(b.basicLeft) or not integer(b.specialLeft) or b.basicLeft not in [0,1] or b.specialLeft not in [0,1] or (b.basicLeft == 0 and b.specialLeft == 1): return "action allowance"
	for key in ["hand","draw","discard","exhaust","effects","used"]:
		if b.has(key): return "removed preparation state"
	if not b.playerUnits is Array or not b.enemyUnits is Array or b.playerUnits.size()!=player_definitions(s).size() or b.enemyUnits.size()!=units.size(): return "roster"
	var ids: Array = []
	for owner in ["player","enemy"]:
		for index in b[owner+"Units"].size():
			var unit = b[owner+"Units"][index]
			if not unit is Dictionary or not unit.has_all(["id","character","name","goal","hands","resetAtRound"]) or not unit.hands is Array or not unit.name is String or not unit.id is String or not unit.character is String: return "unit shape"
			var expected: Dictionary = player_definitions(s)[index] if owner == "player" else units[index]
			if unit.id != expected.id or unit.character != expected.get("character",expected.id) or not integer(unit.goal) or unit.goal != expected.goal or unit.hands.size() != expected.hands.size(): return "unit or goal"
			var all_sealed: bool = true
			for hand_index in unit.hands.size():
				var hand = unit.hands[hand_index]
				if not hand is Dictionary or not hand.has_all(["id","label","goal","value","sealed"]) or not hand.label is String or not hand.id is String: return "hand shape"
				var expected_goal: int = expected.get("handGoals",[])[hand_index] if hand_index < expected.get("handGoals",[]).size() else expected.goal
				if hand.id != hand_id(owner,unit.id,hand_index) or hand.id in ids: return "hand id"
				ids.append(hand.id)
				if not integer(hand.goal) or hand.goal!=expected_goal or (hand.goal<0 and not (owner=="enemy" and unit.character in ["doll","dream_number"] and hand.goal==-1)) or hand.goal>R.MAX_VALUE or not integer(hand.value) or hand.value<0 or hand.value>R.MAX_VALUE or not hand.sealed is bool or hand.sealed != (hand.value == hand.goal and MK.balanced(s,hand.id)): return "hand value or seal"
				all_sealed = all_sealed and hand.sealed
			if unit.resetAtRound != null and not (owner == "enemy" and integer(unit.resetAtRound) and unit.resetAtRound == b.round+1 and all_sealed): return "unit reset"
	var destroyed: Array = []
	for id in b.destroyedSources:
		if not id is String or id in destroyed: return "destroyed sources"
		var hand = M.find_hand(b,id)
		if hand == null or hand.owner != "enemy": return "destroyed sources"
		destroyed.append(id)
	if not S.assert_state(b,s.phase == "battle"): return "spell state"
	if not s.timing is Dictionary or not s.timing.has_all(["nowMs","phaseStartMs","playerReadyAtMs","publicOneReadyAtMs","publicOneLastUsedAtMs","revision","enemyTimers"]): return "timing shape"
	var t: Dictionary = s.timing
	if not nonnegative_integer(t.nowMs) or not nonnegative_integer(t.phaseStartMs) or t.phaseStartMs>t.nowMs or t.nowMs-t.phaseStartMs>phase_limit(s) or not nonnegative_integer(t.playerReadyAtMs) or t.playerReadyAtMs<t.phaseStartMs or t.playerReadyAtMs>t.nowMs+V.PLAYER_COOLDOWN_MS+maxi(0,t.get("freezeUntilMs",0)-t.nowMs) or not nonnegative_integer(t.revision): return "timing"
	if not nonnegative_integer(t.publicOneReadyAtMs) or t.publicOneReadyAtMs<t.phaseStartMs or t.publicOneReadyAtMs>t.nowMs+PUBLIC_ONE_COOLDOWN_MS+maxi(0,t.get("freezeUntilMs",0)-t.nowMs): return "public one cooldown"
	if t.publicOneLastUsedAtMs == null:
		if t.publicOneReadyAtMs>t.nowMs: return "public one unused clock"
	elif not nonnegative_integer(t.publicOneLastUsedAtMs) or t.publicOneLastUsedAtMs<t.phaseStartMs or t.publicOneLastUsedAtMs>t.nowMs or t.publicOneReadyAtMs != t.publicOneLastUsedAtMs+PUBLIC_ONE_COOLDOWN_MS+t.get("publicOnePauseMs",0):
		return "public one usage clock"
	if s.queuedOperation != null:
		var q = s.queuedOperation
		if not q is Dictionary or not exact_keys(q,["action","queuedAtMs","sourceValue","spellIndex","stage","targetValue"]) or s.phase != "battle": return "queued operation"
		if not q.action is Dictionary or not exact_keys(q.action,["op","source","target","type"]) or not q.action.type is String or q.action.type != "operate" or not q.action.op is String or not C.OPERATIONS.has(q.action.op) or not q.action.source is String or not q.action.target is String: return "queued operation"
		if action_ready(s,q.action): return "queued operation already due"
		if not integer(q.stage) or not integer(q.spellIndex): return "queued operation"
		if not nonnegative_integer(q.queuedAtMs) or q.queuedAtMs<t.phaseStartMs or q.queuedAtMs>t.nowMs or not nonnegative_integer(q.sourceValue) or not nonnegative_integer(q.targetValue) or not queue_binding_valid(s): return "queued operation"
		var target = M.find_hand(b,q.action.target)
		var source = M.find_hand(b,q.action.source)
		if target == null or (source.owner == target.owner if source != null else target.owner != "player"): return "queued direction"
	if b.round != round_at(s,t.nowMs): return "beat clock"
	if s.phase == "battle" and t.nowMs>=t.phaseStartMs+phase_limit(s): return "expired phase"
	if not t.enemyTimers is Array or t.enemyTimers.size()!=b.enemyUnits.size(): return "enemy timers"
	if s.phase == "battle" and (b.basicLeft == 1) != (t.playerReadyAtMs<=t.nowMs): return "player cooldown"
	for i in t.enemyTimers.size():
		var timer = t.enemyTimers[i]
		var unit: Dictionary = b.enemyUnits[i]
		if not timer is Dictionary or not timer.has_all(["unitId","periodMs","activations","readyAtMs","resetAtMs"]): return "enemy timer shape"
		var initial: int = t.phaseStartMs+first_delay_for(s,unit)
		if not timer.unitId is String or timer.unitId!=unit.id or not integer(timer.periodMs) or timer.periodMs!=period_for(s,unit) or not nonnegative_integer(timer.activations) or not nonnegative_integer(timer.readyAtMs) or timer.readyAtMs<t.nowMs or timer.readyAtMs>maxi(initial,t.nowMs+timer.periodMs+maxi(0,t.get("freezeUntilMs",0)-t.nowMs)): return "enemy cooldown"
		if timer.resetAtMs != null and (not nonnegative_integer(timer.resetAtMs) or timer.resetAtMs!=timer.readyAtMs or timer.resetAtMs<t.nowMs or not unit.hands.all(func(hand: Dictionary) -> bool: return hand.sealed)): return "reset clock"
		if (timer.resetAtMs != null) != (unit.resetAtRound != null): return "reset marker"
		if timer.activations>activation_bound(s,timer): return "enemy activation count"
	if s.phase == "battle":
		if not J.survival(s) and not FC.active(s) and M.is_complete(b,"player"): return "unresolved completion"
		for unit in b.enemyUnits:
			if unit.hands.all(func(hand: Dictionary) -> bool: return hand.sealed) and unit.resetAtRound == null: return "unresolved completion"
	if s.phase == "won" and (not completed_phase(s) or (s.spellIndex!=encounter.spells.size()-1 and s.get("practiceMode")!="spell") or (not s.get("practice",false) and s.stage!=encounters(s).size()-1)): return "player win"
	if s.phase == "lost" and not s.get("cursorDefeat",false) and not b.enemyUnits.any(func(unit: Dictionary) -> bool: return unit.resetAtRound != null and unit.hands.all(func(hand: Dictionary) -> bool: return hand.sealed)): return "enemy hit"
	if s.phase == "spellEnd" and not (s.get("pendingSpell") is String and s.pendingSpell == "advance" and completed_phase(s) and s.spellIndex<encounter.spells.size()-1): return "pending spell"
	if s.phase != "spellEnd" and s.has("pendingSpell"): return "unexpected pending spell"
	if s.phase == "stageEnd" and not (s.get("pendingStage") is String and s.pendingStage == "advance" and completed_phase(s) and s.spellIndex==encounter.spells.size()-1 and s.stage<encounters(s).size()-1 and not s.get("practice",false)): return "pending stage"
	if s.phase != "stageEnd" and s.has("pendingStage"): return "unexpected pending stage"
	if s.has("timedTakeover"):
		var takeover:Variant=s.timedTakeover
		if "unconscious" not in b.mechanics or not takeover is Dictionary or not exact_keys(takeover,["periodMs","nextAtMs","count"]):return "takeover shape"
		if not nonnegative_integer(takeover.count) or takeover.periodMs!=takeover_period(s) or takeover.nextAtMs!=t.phaseStartMs+(takeover.count+1)*takeover.periodMs or (s.phase=="battle" and takeover.nextAtMs<t.nowMs):return "takeover clock"
	elif "unconscious" in b.mechanics:return "missing takeover clock"
	if not H.valid(s): return "reactor state"
	if not J.valid(s):return "P13 hazard state"
	if not B.valid(s):return "P23 cursor state"
	if not MK.valid(s):return "P27 Mokou state"
	if not FC.valid(s):return "P28 coin state"
	if "lonelyBullets" in b.mechanics:
		if not nonnegative_integer(s.get("dollUses")) or s.dollUses>b.playerOperations:return "doll uses"
	elif s.has("dollUses"):return "unexpected doll uses"
	if not nonnegative_integer(t.get("freezeUntilMs")) or not nonnegative_integer(t.get("publicOnePauseMs")) or t.freezeUntilMs>t.nowMs+J.FREEZE_MS or t.publicOnePauseMs>phase_limit(s):return "freeze clock"
	if not Portal.valid(s):return "portal layout"
	if not Q.valid(s,encounters(s),phase_limit(s)): return "score state"
	if not EX.valid(s):return "score extends state"
	return ""

static func completed_phase(s: Dictionary) -> bool:
	return (not J.survival(s) and not FC.active(s) and M.is_complete(s.battle,"player")) or (s.get("phaseClearReason") in ["timeout","survival","bonus"] and s.timing.nowMs == s.timing.phaseStartMs+phase_limit(s) and s.lives > 0 and s.get("score",{}).get("current",{}).get("settled",false))

static func assert_state(state: Variant) -> bool:
	return state_error(state).is_empty()

static func normalized_saved_state(saved: Variant) -> Variant:
	if not saved is Dictionary or not saved.get("version") is String or saved.version != C.VERSION or not saved.get("phase") is String or saved.phase in ["roundEnd","spellEnd","stageEnd"] or not saved.get("log") is Array or not integer(saved.get("seed")) or saved.seed<0 or saved.seed>4294967295: return null
	for message in saved.log:
		if not message is String: return null
	return normalize_json_numbers(saved)

## Restore only the exact current rule schema; no historical rule engines are loaded.
static func migrate_save(saved: Variant) -> Variant:
	var normalized = normalized_saved_state(saved)
	return normalized if normalized != null and assert_state(normalized) else null

## A current wrapper may still contain a ledger originally imported from an older build.
## Never discard that history or trust its score without the retired validators.
static func has_legacy_save_data(saved: Variant) -> bool:
	if not saved is Dictionary: return false
	for key in ["p26Completed","p27CompletedSnapshot","p28CompletedSnapshot","p29CompletedSnapshot","legacyPhaseLimitMs"]:
		if saved.has(key): return true
	var score: Variant = saved.get("score")
	return score is Dictionary and (score.has("legacyLedger") or score.has("currentDifficulty") or score.get("legacyUnscored",false))

static func normalize_json_numbers(value: Variant) -> Variant:
	if value is float and integer(value): return int(value)
	if value is Dictionary:
		var out: Dictionary = {}
		for key in value: out[key] = normalize_json_numbers(value[key])
		return out
	if value is Array:
		var out: Array = []
		for item in value: out.append(normalize_json_numbers(item))
		return out
	return value

static func create_practice(options: Dictionary = {}) -> Dictionary:
	var stage: int = -1
	for i in encounters(options).size():
		if encounters(options)[i].id == options.get("enemyId","flandre"): stage = i
	var mode: String=options.get("practiceMode","stage")
	if mode not in ["stage","spell"]:return {}
	var index = 0 if mode=="stage" else options.get("spellIndex",0)
	if stage<0 or not integer(index) or index<0 or index>=encounters(options)[stage].spells.size(): return {}
	var state: Dictionary = create_run(options)
	if state.is_empty(): return {}
	if mode=="spell" and encounters(options)[stage].spells[index].kind=="nonspell":return {}
	state.practice = true
	state.practiceMode=mode
	state.stage = stage
	state.spellIndex = int(index)
	state.log = []
	state.erase("score")
	start_spell(state)
	return state

static func activation_bound(s: Dictionary,timer: Dictionary) -> int:
	return int(floor(float(s.timing.nowMs-s.timing.phaseStartMs)/timer.periodMs))+1

static func begin_enemy_line(s:Dictionary,index:int,events:Array)->void:
	var unit:Dictionary=s.battle.enemyUnits[index]
	var h:Dictionary=s.hazards
	if h.pending.size()>=U.MAX_LINES:return
	var targets:Array=[];var sockets:Array=[]
	for target_unit in s.battle.enemyUnits:
		for hand in target_unit.hands:
			if not hand.sealed:targets.append({"hand":hand,"unit":target_unit})
	for player in s.battle.playerUnits:
		for hand in player.hands:sockets.append(hand)
	if targets.is_empty() or sockets.is_empty():return
	var source:Dictionary=sockets[random_index(s,sockets.size())]
	var picked:Dictionary=targets[random_index(s,targets.size())]
	var op:String=["add","sub","mul","div"][random_index(s,4)]
	var action:Dictionary={"type":"operate","source":source.id,"target":picked.hand.id,"op":op}
	var layout:Dictionary=h.layout
	h.lineSerial+=1
	var pending:Dictionary={"id":"line-"+str(h.lineSerial),"mode":"converge","unitId":unit.id,"targetUnitId":picked.unit.id,"index":index,"activation":s.timing.enemyTimers[index].activations,"source":source.id,"target":picked.hand.id,"op":op,"action":action,"sourceValue":source.value,"targetValue":picked.hand.value,"startAtMs":s.timing.nowMs,"endAtMs":s.timing.nowMs+J.line_ms(s),"points":[layout.get(source.id,[.2,.7]).duplicate(),layout.get("op-"+op,[.5,.5]).duplicate(),layout.get(picked.hand.id,[.8,.2]).duplicate()]}
	h.pending.append(pending)
	emit_event(s,events,"enemyLineStarted",unit.name+"发出压力线 · "+str(C.to_wall_ms(J.line_ms(s))/1000)+"秒后落点向目标走1",{"pending":pending.duplicate(true)})

static func commit_enemy_lines(s:Dictionary,events:Array)->void:
	for pending in s.hazards.pending.duplicate():
		if not s.hazards.pending.any(func(row:Dictionary)->bool:return row.id==pending.id):continue
		if pending.endAtMs>s.timing.nowMs:continue
		s.hazards.pending=s.hazards.pending.filter(func(row:Dictionary)->bool:return row.id!=pending.id)
		var entry:Variant=M.find_hand(s.battle,pending.target)
		if entry==null or entry.hand.sealed:
			emit_event(s,events,"enemyLineCancelled","压力线落点已封存 · 无效消散",{"id":pending.id,"reason":"target_sealed"});continue
		var before:int=entry.hand.value
		var goal:int=M.goal_of(entry.unit,entry.hand)
		var value:int=before+signi(goal-before)
		var formula:String="趋近目标："+str(before)+"→"+str(value)+"（目标"+str(goal)+"）"
		write(s,pending.target,value);bump(s)
		var label:String=entry.unit.name+" · "+formula+(" · 封存" if value==goal else "")
		note(s,label)
		emit_event(s,events,"enemyOperate",label,{"mode":"converge","unitId":pending.unitId,"targetUnitId":entry.unit.id,"index":pending.index,"step":0,"stepCount":1,"activation":pending.activation,"source":pending.source,"target":pending.target,"op":pending.op,"before":before,"raw":value,"value":value,"formula":formula,"sealed":value==goal,"sourceValue":pending.sourceValue,"operand":null,"deferred":true,"pendingId":pending.id})
		if value==goal:
			for later in s.hazards.pending.duplicate():
				if later.target!=pending.target:continue
				s.hazards.pending=s.hazards.pending.filter(func(row:Dictionary)->bool:return row.id!=later.id)
				emit_event(s,events,"enemyLineCancelled","目标已封存 · 后续压力线消散",{"id":later.id,"reason":"target_sealed"})
		if finish(s,false,events):return

static func interaction(state: Dictionary,command: Dictionary) -> Dictionary:
	if B.active(state):return cursor_interaction(state,command)
	var s: Dictionary=state.duplicate(true)
	var events: Array=[]
	if s.phase!="battle" or not J.active(s) or command.get("phaseId")!=s.phaseId:return {"error":"互动阶段已经变化","state":s,"events":events}
	var h: Dictionary=s.hazards
	match command.kind:
		"interaction_layout":
			var reason: String=J.layout_error(s,command.get("points"))
			var aspect: Variant=command.get("aspect",16.0/9.0)
			if not reason.is_empty():return {"error":reason,"state":s,"events":events}
			if not (aspect is float or aspect is int) or not is_finite(float(aspect)) or aspect<.5 or aspect>4:return {"error":"场景比例无效","state":s,"events":events}
			h.layout=command.points.duplicate(true);h.layoutAspect=float(aspect);h.pointer=null
			J.refresh_outward_origin(s)
		"pointer_leave":h.pointer=null
		"pointer_sample":
			if not integer(command.get("atMs")) or command.atMs!=s.timing.nowMs or not J.coordinate(command.get("x")) or not J.coordinate(command.get("y")):return {"error":"鼠标采样时刻或坐标无效","state":s,"events":events}
			for event in J.pointer(s,float(command.x),float(command.y)):
				invalidate_queue(s,events)
				bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,event)
		"pointer_samples":
			var samples: Variant=command.get("samples")
			if not samples is Array or samples.is_empty() or samples.size()>64:return {"error":"鼠标路径需要1至64个点","state":s,"events":events}
			var previous: int=s.timing.nowMs
			for sample in samples:
				if not sample is Dictionary or not integer(sample.get("atMs")) or sample.atMs<previous or sample.atMs>state.timing.nowMs+10000 or not J.coordinate(sample.get("x")) or not J.coordinate(sample.get("y")):return {"error":"鼠标路径时刻或坐标无效","state":state.duplicate(true),"events":[]}
				previous=int(sample.atMs)
			for sample in samples:
				var interpolated: bool=s.hazards.pointer!=null and sample.atMs>s.timing.nowMs
				if interpolated:
					s.hazards.motion={"from":[s.hazards.pointer.x,s.hazards.pointer.y],"to":[sample.x,sample.y],"fromMs":s.timing.nowMs,"toMs":sample.atMs}
				var result: Dictionary=_advance_owned(s,int(sample.atMs))
				if result.has("error"):return {"state":state.duplicate(true),"events":[],"error":result.error}
				s=result.state;events.append_array(result.events)
				if s.phase!="battle" or s.phaseId!=command.phaseId:
					if s.has("hazards"):s.hazards.erase("motion")
					break
				s.hazards.erase("motion")
				if interpolated:s.hazards.pointer=null # sweep already processed at real intermediate times
				for event in J.pointer(s,float(sample.x),float(sample.y)):
					invalidate_queue(s,events)
					bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,event)
	return {"state":s,"events":events}

static func apply_cursor_event(s:Dictionary,event:Dictionary,events:Array)->void:
	if event.effect in ["coin-collect","coin-loss","coin-life-loss"]:
		s.fateCoins.count=event.count;s.fateCoins.collectedTotal=event.collectedTotal;s.fateCoins.lostTotal=event.lostTotal
		var previous_score:int=s.score.total
		Q.coin_change(s,event.count,event.collectedTotal,event.lostTotal)
		event.scoreDelta=s.score.total-previous_score
		grant_score_extends(s,events)
		bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,event)
		if event.effect=="coin-life-loss":cursor_life_lost(s,events,"钱币BONUS中弹")
		else:finish(s,false,events)
		return
	if event.effect=="mokou-burn":
		event.changed=[]
		for unit:Dictionary in s.battle.playerUnits:
			for hand:Dictionary in unit.hands:
				if not hand.sealed:event.changed.append({"id":hand.id,"before":hand.value,"value":0});hand.value=0
		clear_queue(s,events,"烈焰命中，暂存已清空")
	event.phaseId=s.phaseId
	event.mode="damage" if event.effect=="life-loss" else "breakDrag"
	bump(s);note(s,event.label);emit_event(s,events,event.kind,event.label,event)
	if event.effect!="life-loss":return
	cursor_life_lost(s,events,"固定弹命中")
static func cursor_life_lost(s:Dictionary,events:Array,reason:String)->void:
	EX.lose_life(s)
	s.lives-=1;Q.fail(s,"lifeLost");bump(s)
	var label:String=reason+" · 失去一颗❤ · 剩余"+str(s.lives)
	if s.lives==0:
		s.phase="lost";s.cursorDefeat=true;s.queuedOperation=null
		var scored:Dictionary=Q.settle(s,"defeat",phase_limit(s))
		if not scored.is_empty():emit_event(s,events,"spellResult","本段未获取",scored)
	note(s,label);emit_event(s,events,"lifeLost",label,{"unitId":"cursor","resetAtMs":null,"reason":reason})
	if s.lives>0:
		var previous:int=s.bombs;s.bombs=C.BOMB.max
		emit_event(s,events,"bombRefill","掉残补给 · BOMB恢复3枚",{"beforeBombs":previous,"bombs":s.bombs,"amount":s.bombs-previous})
static func cursor_interaction(state:Dictionary,command:Dictionary)->Dictionary:
	var s:Dictionary=state.duplicate(true);var events:Array=[]
	if s.phase!="battle" or command.get("phaseId")!=s.phaseId:return {"error":"互动阶段已经变化","state":s,"events":events}
	var h:Dictionary=s.cursorHazards
	match command.kind:
		"interaction_layout":
			var reason:String=J.layout_error(s,command.get("points"));var aspect:Variant=command.get("aspect",16.0/9.0)
			if not reason.is_empty():return {"error":reason,"state":s,"events":events}
			if not (aspect is float or aspect is int) or not is_finite(float(aspect)) or aspect<.5 or aspect>4:return {"error":"场景比例无效","state":s,"events":events}
			h.layout=command.points.duplicate(true);h.layoutAspect=float(aspect);h.pointer=null;h.dragging=false
		"pointer_leave":h.pointer=null;h.dragging=false
		"pointer_sample","pointer_samples":
			var samples:Variant=command.get("samples") if command.kind=="pointer_samples" else [command]
			if not samples is Array or samples.is_empty() or samples.size()>64:return {"error":"鼠标路径需要1至64个点","state":s,"events":events}
			var previous:int=s.timing.nowMs
			for sample in samples:
				if not sample is Dictionary or not integer(sample.get("atMs")) or sample.atMs<previous or sample.atMs>state.timing.nowMs+10000 or not J.coordinate(sample.get("x")) or not J.coordinate(sample.get("y")) or not sample.get("dragging",false) is bool or not nonnegative_integer(sample.get("dragToken",0)):return {"error":"鼠标路径时刻或坐标无效","state":state.duplicate(true),"events":[]}
				previous=int(sample.atMs)
			for sample in samples:
				h=s.cursorHazards
				if MK.active(s):
					s.mokouHazards.dragSource=str(sample.get("dragSource",s.mokouHazards.dragSource));s.mokouHazards.dragOp=str(sample.get("dragOp",s.mokouHazards.dragOp))
				var interpolated:bool=h.pointer!=null and sample.atMs>s.timing.nowMs
				# Segment uses previous held-button state. Down/up endpoint changes state only at arrival.
				if interpolated:h.motion={"from":[h.pointer.x,h.pointer.y],"to":[sample.x,sample.y],"fromMs":s.timing.nowMs,"toMs":sample.atMs}
				var result:Dictionary=_advance_owned(s,int(sample.atMs))
				if result.has("error"):return {"state":state.duplicate(true),"events":[],"error":result.error}
				s=result.state;events.append_array(result.events)
				if s.has("cursorHazards"):s.cursorHazards.erase("motion")
				if s.phase!="battle" or s.phaseId!=command.phaseId:break
				if interpolated:s.cursorHazards.pointer=null
				for event:Dictionary in B.pointer(s,sample):
					apply_cursor_event(s,event,events)
					if s.phase!="battle":break
				if s.phase!="battle":break
	return {"state":s,"events":events}


static func randomize_laser(s:Dictionary)->void:
	var hands:Array=S.player_hands(s.battle,true)
	s.battle.spellState.laser.target=hands[random_index(s,hands.size())].id if not hands.is_empty() else null

static func timed_takeover(s:Dictionary,events:Array)->void:
	s.timedTakeover.count+=1;s.timedTakeover.nextAtMs+=s.timedTakeover.periodMs
	var pool:Array=operations(s)
	if pool.is_empty():return
	var action:Dictionary=pool[random_index(s,pool.size())]
	var label:String="机器人无意识再演 · 自机随机执行一次合法操作" if is_extra(s) else "恋发射无意识之弹 · 灵梦随机执行一次合法操作"
	note(s,label)
	emit_event(s,events,"unconsciousTakeover",label,{"submitted":{},"action":action.duplicate(true),"candidateCount":pool.size(),"timed":true})
	perform_action(s,action,{},events)

static func dream_status(s:Dictionary)->Dictionary:
	var rows:Array=[];var now:int=s.timing.nowMs
	for i:int in s.battle.enemyUnits.size():
		var timer:Dictionary=s.timing.enemyTimers[i];var unit:Dictionary=s.battle.enemyUnits[i]
		var begin:int=timer.readyAtMs-timer.periodMs
		var age:float=clampf(float(now-begin)/timer.periodMs,0,1)
		var hashval:int=(str(s.seed)+":"+unit.id+":"+str(timer.activations)).sha256_text().substr(0,8).hex_to_int()
		var angle:float=-PI*.75+i*PI*.5+(float(hashval%1000)/1000.0-.5)*.3
		var radius:float=.28+float((hashval/6283 as int)%110)/1000.0
		var pos:Vector2=Vector2(.5,.48)+Vector2(cos(angle+age*.2)*radius,sin(angle+age*.2)*radius)
		rows.append({"handId":unit.hands[0].id,"unitId":unit.id,"value":unit.hands[0].value,"position":[pos.x,pos.y],"opacity":clampf(minf(age*8,(1-age)*8),0,1),"angle":angle,"radius":radius,"cycle":timer.activations,"startedAtMs":begin,"expiresAtMs":timer.readyAtMs})
	return {"active":true,"numbers":rows,"orbit":{"periodMs":100000,"center":[.5,.48]},"nowMs":now,"phaseStartMs":s.timing.phaseStartMs}

static func dream_activation(s:Dictionary,index:int,events:Array)->void:
	var unit:Dictionary=s.battle.enemyUnits[index];var hand:Dictionary=unit.hands[0]
	var pool:Array=[]
	for player in s.battle.playerUnits:
		for target in player.hands:
			if target.sealed:continue
			for op:String in C.OPERATIONS:
				var value:Variant=M.op_result(op,target.value,hand.value)
				if M.valid_result(target.value,value):pool.append({"type":"operate","source":hand.id,"target":target.id,"op":op})
	if not pool.is_empty():
		var action:Dictionary=pool[random_index(s,pool.size())]
		var target:Dictionary=M.find_hand(s.battle,action.target).hand
		var value:int=M.op_result(action.op,target.value,hand.value)
		var result:Dictionary={"before":target.value,"sourceValue":hand.value,"value":value,"raw":value,"sealed":value==target.goal,"formula":S.formula(action.op,target.value,hand.value,value)}
		if result!=null:
			write(s,action.target,result.value)
			var details:Dictionary=result.duplicate(true);details.merge({"unitId":unit.id,"index":index,"source":action.source,"target":action.target,"op":action.op,"step":0,"stepCount":1,"mode":"dream","targetOwner":"player"},true)
			emit_event(s,events,"enemyOperate","梦中数字主动改写灵梦 · "+result.formula,details)
			if finish(s,false,events):return
	hand.value=1+random_index(s,9)
	invalidate_queue(s,events)
	emit_event(s,events,"dreamNumberSpawn","梦中数字消散，又在别处浮现",{"unitId":unit.id,"handId":hand.id,"value":hand.value})

static func mokou_assist(s:Dictionary,index:int,events:Array)->void:
	var actor:Dictionary=s.battle.enemyUnits[index];var mokou:Dictionary={}
	for unit:Dictionary in s.battle.enemyUnits:
		if unit.character=="mokou":mokou=unit
	if mokou.is_empty() or mokou.resetAtRound!=null:return
	var best:Dictionary={};var best_score:float=-INF
	var candidates:Array=[]
	for source:Dictionary in actor.hands:
		if source.sealed:continue
		for target:Dictionary in mokou.hands:
			if target.sealed:continue
			for op:String in C.OPERATIONS:
				if s.difficulty in ["easy","normal"] and op!="sub":continue
				var value:Variant=M.op_result(op,target.value,source.value)
				if M.valid_result(target.value,value):candidates.append({"type":"operate","source":source.id,"target":target.id,"op":op,"value":int(value)})
	if s.difficulty in ["hard","lunatic"]:
		# Bounded preparation: alter an unsealed Flandre source using a visible player number.
		for target:Dictionary in actor.hands:
			if target.sealed:continue
			for unit:Dictionary in s.battle.playerUnits:
				for source:Dictionary in unit.hands:
					if source.sealed:continue
					for op:String in C.OPERATIONS:
						var value:Variant=M.op_result(op,target.value,source.value)
						if M.valid_result(target.value,value) and value!=4:candidates.append({"type":"operate","source":source.id,"target":target.id,"op":op,"value":int(value)})
	for action:Dictionary in candidates:
		var target:Variant=M.find_hand(s.battle,action.target)
		var score:float=0
		if target.unit.character=="mokou":
			score=200-action.value*8+(1000 if action.value==0 else 0)
			if s.difficulty in ["hard","lunatic"]:
				for unit:Dictionary in s.battle.playerUnits:
					for hand:Dictionary in unit.hands:
						if not hand.sealed and action.value==hand.value:score+=120
		else:
			score=-20
			for hand:Dictionary in mokou.hands:
				if not hand.sealed and action.value==hand.value:score+=360
		if score>best_score:best_score=score;best=action
	if best.is_empty():emit_event(s,events,"enemyPass","芙兰暂时找不到帮助妹红归零的算式",{"unitId":actor.id});return
	var target:Variant=M.find_hand(s.battle,best.target);var source:Variant=M.find_hand(s.battle,best.source)
	var before:int=target.hand.value;var value:int=best.value
	var formula:String=S.formula(best.op,before,source.hand.value,value)
	var label:String="芙兰协作 · "+target.unit.name+" "+formula
	write(s,best.target,value);bump(s);note(s,label)
	emit_event(s,events,"enemyOperate",label,{"unitId":actor.id,"targetUnitId":target.unit.id,"index":index,"step":0,"stepCount":1,"activation":s.timing.enemyTimers[index].activations,"source":best.source,"target":best.target,"op":best.op,"before":before,"value":value,"sourceValue":source.hand.value,"formula":formula,"sealed":target.hand.sealed})
	invalidate_queue(s,events);finish(s,false,events)
