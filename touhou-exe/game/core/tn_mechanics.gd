class_name TnMechanics
extends RefCounted

# Pure board mechanics. Mutating methods follow the frozen JS mutation boundary.
const C = preload("tn_content.gd")
const R = preload("tn_p09_content.gd")
const SIGN = {"add": "＋", "sub": "−", "mul": "×", "div": "÷"}

static func _has(board: Dictionary, id: String) -> bool:
	return board.get("mechanics", []).has(id)

static func _all(board: Dictionary) -> Array:
	var out: Array = []
	for unit: Dictionary in board.playerUnits + board.enemyUnits:
		for hand: Dictionary in unit.hands:
			out.append({"u": unit, "h": hand})
	return out

static func _find(board: Dictionary, id: Variant) -> Variant:
	if not id is String and not id is StringName:
		return null
	for entry: Dictionary in _all(board):
		if entry.h.id == id:
			return entry
	return null

static func _active(unit: Dictionary) -> Array:
	var out: Array = []
	for hand: Dictionary in unit.hands:
		if not hand.sealed:
			out.append(hand)
	return out

static func _find_unit(board: Dictionary, id: Variant) -> Variant:
	if not id is String and not id is StringName:
		return null
	for unit: Dictionary in board.enemyUnits:
		if unit.id == id:
			return unit
	return null

static func _result(op: String, a: int, b: int) -> float:
	match op:
		"add": return float((a + b) % R.MODULUS)
		"sub": return float(absi(a - b))
		"mul": return float((a * b) % R.MODULUS)
	var low: int = mini(a, b)
	var high: int = maxi(a, b)
	return float(high) / float(low) if low > 0 and high % low == 0 else NAN

static func operation_value(board: Dictionary, owner: String, op: String, before: int, operand: int, source_id: String) -> float:
	var value: float = _result(op,before,operand)
	if not is_finite(value): return NAN
	if _has(board,"nuclearHeat") and heat_ops(board).has(op):
		value = float((int(value)+1) % R.MODULUS)
	if owner == "player" and _has(board,"medicinePoison") and source_id == poison_source(board):
		value = 0.0
	return value

static func formula(op: String, a: int, b: int, value: int, heated: bool = false, poisoned: bool = false) -> String:
	var ordered: Array=[maxi(a,b),mini(a,b)] if op in ["sub","div"] else [a,b]
	var raw: int=a+b if op=="add" else a*b if op=="mul" else absi(a-b) if op=="sub" else int(float(maxi(a,b))/maxi(1,mini(a,b)))
	var ending: String="（药：直接归0）" if poisoned else "（mod100）" if raw+(1 if heated else 0)>=R.MODULUS else ""
	return str(ordered[0])+str(SIGN[op])+str(ordered[1])+("＋1（核热）" if heated else "")+"＝"+str(value)+ending

static func heat_ops(board:Dictionary)->Array:
	var row:Dictionary=board.get("spellState",{}).get("nuclear",{})
	return row.get("fireOps",[row.get("fireOp")])

static func poison_source(board: Dictionary) -> Variant:
	return board.get("spellState",{}).get("poison",{}).get("sourceId",null)

static func next_mark_source(board: Dictionary, current: Variant, lamp: bool) -> Variant:
	var entries: Array=_all(board) if lamp else []
	if not lamp:
		for u in board.enemyUnits:
			for h in u.hands: entries.append({"u":u,"h":h})
	var previous: int=-1
	for i in entries.size():
		if entries[i].h.id==current: previous=i
	for offset in range(1,entries.size()+1):
		var entry: Dictionary=entries[(previous+offset)%entries.size()]
		if entry.h.sealed: continue
		if not lamp or _source_path(board,entry.h.id): return entry.h.id
	return "one" if lamp else null

static func _side_lamp_source(board: Dictionary, owner: String, current: Variant) -> Variant:
	var ids: Array = []
	for unit in board[owner+"Units"]:
		for hand in unit.hands: ids.append(hand.id)
	var previous: int = ids.find(current)
	for offset in range(1,ids.size()+1):
		var id: String = ids[(previous+offset)%ids.size()]
		if _source_path(board,id): return id
	return null

static func lamp_status(board: Dictionary) -> Dictionary:
	var lamp: Dictionary = board.get("spellState",{}).get("lamp",{})
	var ids: Array = []
	for owner in ["player","enemy"]:
		var id = lamp.get(owner+"SourceId")
		var entry = _find(board,id)
		if entry != null and not entry.h.sealed: ids.append(id)
	var fallback: bool = ids.is_empty()
	ids.append("one")
	return {"sourceId":ids[0],"sourceIds":ids,"playerSourceId":lamp.get("playerSourceId"),"enemySourceId":lamp.get("enemySourceId"),"publicOneAllowed":true,"fallback":fallback}

static func repair_lamp(board: Dictionary) -> Array:
	if not _has(board,"lamp") or not board.spellState.has("lamp"): return []
	var previous: Array = lamp_status(board).sourceIds.duplicate()
	var changed: bool = false
	for owner in ["player","enemy"]:
		var key: String = owner+"SourceId"
		var current = board.spellState.lamp.get(key)
		if current != null and _source_path(board,str(current)): continue
		var next = _side_lamp_source(board,owner,current)
		if next != current:
			board.spellState.lamp[key] = next
			changed = true
	if not changed: return []
	var lamp: Dictionary = lamp_status(board)
	return [{"kind":"lampShift","label":"原亮源失效 · 萤灯公开切换同侧备用来源","sourceId":lamp.sourceId,"sourceIds":lamp.sourceIds,"previousSourceIds":previous,"reason":"source_invalid"}]

static func _source_path(board: Dictionary, source_id: String, op: String = "", source_owner: String = "") -> bool:
	var source = _find(board,source_id)
	if source == null or source.h.sealed: return false
	if source_owner.is_empty(): source_owner = "player" if board.playerUnits.has(source.u) else "enemy"
	for u in board.enemyUnits if source_owner == "player" else board.playerUnits:
		for h in u.hands:
			if h.sealed: continue
			for candidate in SIGN.keys() if op.is_empty() else [op]:
				var value: float = _result(candidate,int(h.value),int(source.h.value))
				if is_finite(value) and int(value)!=h.value: return true
	return false

static func nuclear_options(board: Dictionary) -> Array:
	var out: Array = []
	for entry in _all(board):
		if entry.h.sealed: continue
		for op in SIGN:
			if _source_path(board,entry.h.id,op): out.append({"fireOp":op,"iceSourceId":entry.h.id})
	return out

static func nuclear_status(board: Dictionary) -> Dictionary:
	var row: Dictionary = board.get("spellState",{}).get("nuclear",{}).duplicate(true)
	row.requiresExtinguish = _has(board,"nuclearDisaster")
	row.safetyBypass = row.requiresExtinguish and not _source_path(board,str(row.get("iceSourceId","")),str(row.get("fireOp","")))
	row.bonus = 1 if _has(board,"nuclearHeat") else 0
	return row

static func resolve_disaster(board: Dictionary, action: Dictionary, bypass: bool) -> Array:
	if not _has(board,"nuclearDisaster"): return []
	var row: Dictionary = board.spellState.nuclear
	if bypass or action.source == row.iceSourceId and action.op == row.fireOp:
		return [{"kind":"nuclearExtinguish","label":"路径失效保护 · 本式免爆" if bypass else "冰火相消 · 正确灭火，按普通算式结算","source":action.source,"target":action.target,"op":action.op,"cycle":row.cycle,"safetyBypass":bypass}]
	var targets: Array = []
	var before: Array = []
	var values: Array = []
	for u in board.playerUnits:
		for h in u.hands:
			if h.sealed: continue
			targets.append(h.id);before.append(h.value);values.append(0)
			h.value=0;h.sealed=int(h.get("goal",u.goal))==0
	return [{"kind":"nuclearExplosion","label":"核灾爆发 · 我方仍未封存数字全部归0，封存保留","cycle":row.cycle,"targets":targets,"before":before,"values":values,"cancelled":targets.is_empty(),"fireOp":row.fireOp,"iceSourceId":row.iceSourceId}]

static func _text(value: Variant) -> String:
	if value == null:
		return "null"
	if (value is int or value is float) and is_finite(float(value)) and floor(float(value)) == float(value):
		return str(int(value))
	return str(value)

static func _label(board: Dictionary, id: Variant) -> String:
	var entry: Variant = _find(board, id)
	return str(entry.u.name) + "·" + str(entry.h.label) if entry != null else _text(id)

static func _goal(entry: Dictionary) -> int:
	return int(entry.h.get("goal", entry.u.goal))

static func _choose_hand(board: Dictionary, owner: String, index: int) -> Variant:
	var hands: Array = []
	for unit: Dictionary in board[owner + "Units"]:
		hands.append_array(_active(unit))
	return hands[index % hands.size()].id if not hands.is_empty() else null

static func player_hands(board: Dictionary, active_only: bool = false) -> Array:
	var hands: Array = []
	for unit: Dictionary in board.playerUnits:
		for hand: Dictionary in unit.hands:
			if not active_only or not hand.sealed: hands.append(hand)
	return hands

static func extra_rule(board: Dictionary, key: String, fallback: Variant) -> Variant:
	return board.get("extraRules", {}).get(key, fallback)

static func forecast_actor(board: Dictionary, unit: Dictionary) -> bool:
	return unit.id == extra_rule(board, "forecastUnit", "") if board.has("extraRules") else unit.character == "sakuya"

static func forecast_count(board: Dictionary) -> int:
	return int(extra_rule(board, "forecastCount", 2))

static func _aim_laser(board: Dictionary, cycle: int) -> Variant:
	var hands: Array = player_hands(board)
	var start: int = cycle % hands.size()
	for i: int in range(hands.size()):
		var hand: Dictionary = hands[(start + i) % hands.size()]
		if not hand.sealed:
			return hand.id
	return null

static func _pair(board: Dictionary, cycle: int) -> Array:
	var pairs: Array = []
	for i: int in range(board.enemyUnits.size()):
		for j: int in range(i + 1, board.enemyUnits.size()):
			for first: Dictionary in _active(board.enemyUnits[i]):
				for second: Dictionary in _active(board.enemyUnits[j]):
					pairs.append([first.id, second.id])
	return pairs[cycle % pairs.size()] if not pairs.is_empty() else []

static func _wave_value(board: Dictionary, cycle: int) -> Variant:
	var goals: Array = []
	var values: Array = []
	for entry: Dictionary in _all(board):
		var goal: int = _goal(entry)
		if not goals.has(goal):
			goals.append(goal)
	for entry: Dictionary in _all(board):
		if not entry.h.sealed and entry.h.value != 0 and not goals.has(entry.h.value) and not values.has(entry.h.value):
			values.append(entry.h.value)
	values.sort()
	return values[cycle % values.size()] if not values.is_empty() else null

static func _refresh_relay(board: Dictionary, id: String) -> void:
	var spell: Dictionary = board.spellState
	var upstream: Variant = "yukari" if id == "ran" else "ran" if id == "chen" else null
	var unit: Variant = null
	for candidate: Dictionary in board.enemyUnits:
		if candidate.get("character", candidate.id) == upstream:
			unit = candidate
			break
	if not spell.relay.has(id):
		return
	var row: Dictionary = spell.relay[id]
	var hands: Array = _active(unit) if unit != null else []
	row.source = hands[int(row.cycle) % hands.size()].id if not hands.is_empty() else "one"
	row.cycle += 1

static func initialize(board: Dictionary) -> Dictionary:
	board.spellState = {}
	var spell: Dictionary = board.spellState
	if _has(board,"nuclearHeat") or _has(board,"nuclearDisaster"): spell.nuclear = {"fireOp":"add","iceSourceId":null,"cycle":0}
	if _has(board,"medicinePoison"): spell.poison={"sourceId":next_mark_source(board,null,false),"cycle":0}
	if _has(board,"randomFreeze"): spell.randomFreeze={"ops":["add","sub"],"cycle":0}
	if _has(board,"lamp"): spell.lamp={"playerSourceId":_side_lamp_source(board,"player",null),"enemySourceId":_side_lamp_source(board,"enemy",null),"cycle":0}
	if _has(board,"liveReactor"): spell.reactor = {}
	if _has(board, "memoryLaser"):
		spell.laser = {"target": _aim_laser(board, 0), "cycle": 0}
	if _has(board, "gapSwap"):
		spell.gap = {"targets": _pair(board, 0), "cycle": 0}
	if _has(board, "relayRan") and not board.has("extraRules"): spell.openingRelayDone=false
	if _has(board, "relayRan") or _has(board, "relayFamily"):
		spell.relay = {"ran": {"source": null, "cycle": 0}}
		if _has(board, "relayFamily"):
			spell.relay.chen = {"source": null, "cycle": 0}
		for id: String in spell.relay:
			_refresh_relay(board, id)
	if _has(board, "cloneEcho"):
		spell.cloneUnit = null
	if _has(board, "laevatein"):
		spell.sword = {"target": _choose_hand(board, "enemy", 0), "cycle": 0}
	if _has(board, "maze"):
		var active: Array = player_hands(board, true)
		spell.mazeTarget = active[0].id if not active.is_empty() else null
	if _has(board, "ripple"):
		spell.ripple = {"value": _wave_value(board, 0), "cycle": 0}
	if _has(board, "sakuyaForecast"):
		spell.forecast = []
	return spell

static func hijack_due(board: Dictionary) -> bool:
	return false # P26: all campaigns use effective-time takeover in engine.

static func _mark(out: Dictionary, id: Variant, kind: String, text: String, description: String = "") -> void:
	if id != null and str(id) != "":
		out.mechanicMarks.append({"handId": id, "kind": kind, "label": text, "description": text if description == "" else description})

static func status(board: Dictionary, _phase: Dictionary = {}) -> Dictionary:
	var n: int = int(board.get("playerOperations", 0))
	var spell: Dictionary = board.get("spellState", {})
	var out: Dictionary = {"blockedOps": [], "blockedSources": [], "blockedTargets": [], "immuneHands": [], "bonusSources": [], "mechanicMarks": [], "links": [], "forecast": spell.get("forecast", []).duplicate(true), "takeoverPending": hijack_due(board), "notice": ""}
	var notices: Array = []
	if _has(board,"randomFreeze"):
		out.blockedOps.append_array(board.spellState.randomFreeze.ops)
	if _has(board,"lamp"):
		out.lamp = lamp_status(board)
		for entry in _all(board):
			if entry.h.id not in out.lamp.sourceIds: out.blockedSources.append(entry.h.id)
		if not out.lamp.publicOneAllowed: out.blockedSources.append("one")
		for id in out.lamp.sourceIds: _mark(out,id,"lamp","从这里开始","己方和敌方各亮一个来源；成功运算后轮换")
		notices.append("萤灯 · 双方各一个亮源；公共1始终发亮可借用，冷却不变；成功运算后实手亮源轮换")
	if _has(board,"liveReactor"):
		notices.append("核灾 · 拖飞行冰球到空右手火球灭火；冰球撞断未提交操作线，普通四则不受冰火加成")
	if _has(board,"sakuyaLive"):
		notices.append("咲夜的世界 · 首次与随后每隔一次自身行动时停，临场连续执行两次合法运算")
	if _has(board,"fog"):
		out.fog={"enabled":true,"revealMode":"pointer","radiusPx":150,"keyboardFocusReveals":true,"sealedVisible":true}
		notices.append("萤灯迷雾 · 鼠标附近或当前键盘焦点照亮数字；拖拽和运算不受限制")
	if _has(board,"medicinePoison"):
		out.poison={"sourceId":poison_source(board)}
		_mark(out,out.poison.sourceId,"poison","药","借此数字写己方，结果直接归0")
		notices.append("蓬莱之药 · 借"+_label(board,out.poison.sourceId)+"写己方必归0；成功一式后换药标记")
	if _has(board,"nuclearHeat") or _has(board,"nuclearDisaster"):
		out.nuclear=nuclear_status(board)
		if out.nuclear.requiresExtinguish:
			_mark(out,out.nuclear.iceSourceId,"ice","冰源","从此数字经着火算符运算即可灭火；不额外加1")
			notices.append("核灾 · 路径因局面变化失效，下一式公开免爆" if out.nuclear.safetyBypass else "核灾 · 借"+_label(board,out.nuclear.iceSourceId)+"经过"+str(SIGN.get(out.nuclear.fireOp,"？"))+"灭火；否则本式后我方未封存手归0")
		else: notices.append("核聚变 · "+"、".join(heat_ops(board).map(func(op):return str(SIGN.get(op,"？"))))+"着火，双方使用会额外+1；只有未着火的算符安全")
	var laser_cycle: int = int(extra_rule(board,"laserCycle",4))
	var ripple_cycle: int = int(extra_rule(board,"rippleCycle",4))
	var gap_every: int = int(extra_rule(board,"gapEvery",2))
	var sword_every: int = int(extra_rule(board,"swordEvery",3))
	if _has(board, "extraShield"):
		var shield: bool = extra_rule(board,"shieldMode","pulse") == "permanent" or n > 0 and n % 3 == 0
		if shield:
			for unit: Dictionary in board.enemyUnits:
				for hand: Dictionary in unit.hands:
					out.blockedTargets.append(hand.id)
					out.immuneHands.append(hand.id)
					_mark(out,hand.id,"shield","结界护罩","不可普通反写；仍可借数、BOMB破封")
		notices.append("结界 · 本式护罩生效，仍可借数与BOMB" if shield else "结界 · 再"+str(3-n%3)+"式获得一式护罩")
	if _has(board, "memoryLaser"):
		if n % laser_cycle < 2:
			var target: Variant = spell.get("laser", {}).get("target", null)
			_mark(out, target, "laser", "激光瞄准", "再" + str(2 - n % laser_cycle) + "式，仅这只未封存手归0；封存则空放")
			notices.append("记忆魔炮 · 再" + str(2 - n % laser_cycle) + "式，瞄准" + _label(board, target) + "归0；封存可保护")
		else:
			notices.append("记忆魔炮 · 喘息，再" + str(4 - n % laser_cycle) + "式重新瞄准")
	if false: # P26 timing notice lives in engine.
		notices.append("无意识 · 下一式由恋接管，随机执行一个合法双向算式" if hijack_due(board) else "无意识 · 再" + str(3 - n % 3) + "式由恋接管")
	if _has(board, "medicineShield"):
		var shield: bool = n > 0 and n % 3 == 0
		for unit: Dictionary in board.enemyUnits:
			if unit.character == "eirin" or shield and forecast_actor(board, unit):
				for hand: Dictionary in unit.hands:
					out.immuneHands.append(hand.id)
					out.blockedTargets.append(hand.id)
					_mark(out, hand.id, "shield", "永恒" if unit.character == "eirin" else "护罩", "不可普通反向改写；仍可借数、BOMB破封")
		var notice: String = "咲夜本次操作受护罩保护" if shield else "完成下一式后咲夜获得护罩" if n % 3 == 2 else "再" + str(3 - n % 3) + "式咲夜获得护罩"
		notices.append("蓬莱之药 · 永琳免疫普通反写；" + notice)
	if _has(board, "gapSwap"):
		var ids: Array = spell.get("gap", {}).get("targets", [])
		for id: Variant in ids:
			_mark(out, id, "swap", "隙间交换", "再" + str(gap_every - n % gap_every) + "式交换；任一封存则空放")
		if ids.size() == 2:
			out.links.append({"from": ids[0], "to": ids[1], "kind": "swap"})
		notices.append("隙间 · 再" + str(gap_every - n % gap_every) + "式交换标记的两只敌手")
	if _has(board, "relayRan") or _has(board, "relayFamily"):
		var relay_notices: Array = []
		for id: String in spell.get("relay", {}):
			var row: Dictionary = spell.relay[id]
			var unit: Variant = _find_unit(board, id)
			var name: String = str(unit.name) if unit != null else id
			_mark(out, null if row.source == "one" else row.source, "relay", "传令来源", name + "下次必须借这个位置，封存则借公共1")
			if unit != null:
				var active: Array = _active(unit)
				out.links.append({"from": row.source, "to": active[0].id if not active.is_empty() else unit.hands[0].id, "kind": "relay"})
			relay_notices.append(name + "下次借" + ("公共1" if row.source == "one" else _label(board, row.source)))
		notices.append("式神传令 · " + "；".join(relay_notices))
	if _has(board, "cloneEcho"):
		var unit: Variant = _find_unit(board, spell.get("cloneUnit"))
		if unit != null:
			for hand: Dictionary in unit.hands:
				out.blockedSources.append(hand.id)
				_mark(out, hand.id, "echo", "虚影", "本次不可借；完成任意一次运算后恢复")
		notices.append("四重存在 · 本次不能借" + str(unit.name) + "，完成一式后恢复" if unit != null else "四重存在 · 借过的分身在下一式成为虚影")
	if _has(board, "laevatein"):
		_mark(out, spell.get("sword", {}).get("target"), "sword", "剑击瞄准", "再" + str(sword_every - n % sword_every) + "式归0；封存则空放")
		notices.append("莱瓦汀 · 再" + str(sword_every - n % sword_every) + "式，标记敌手归0")
	if _has(board, "maze"):
		var own: Array = player_hands(board, true)
		var target: Variant = spell.get("mazeTarget")
		var exists: bool = false
		for hand: Dictionary in own:
			if hand.id == target:
				exists = true
		if not exists:
			target = own[0].id if not own.is_empty() else null
		for hand: Dictionary in own:
			if hand.id != target:
				out.blockedTargets.append(hand.id)
		_mark(out, target, "maze", "下一落点", "下次修改己方必须写入这只手；反向不换落点")
		var entry: Variant = _find(board, target)
		notices.append("恋之迷宫 · 下次己方落点为" + ((_label(board,target) if board.has("extraRules") else str(entry.h.label)) if entry != null else "已完成") + "，反向改写仍可用")
	if _has(board, "ripple"):
		if n % ripple_cycle < 2:
			var value: Variant = spell.get("ripple", {}).get("value")
			for entry: Dictionary in _all(board):
				if not entry.h.sealed and entry.h.value == value:
					_mark(out, entry.h.id, "wave", "波纹 " + _text(value), "再" + str(2 - n % ripple_cycle) + "式，双方仍为" + _text(value) + "的未封存数字归0")
			notices.append("495年波纹 · 无可锁定数字，本轮空放" if value == null else "495年波纹 · 再" + str(2 - n % ripple_cycle) + "式，双方未封存数字" + _text(value) + "一起归0")
		else:
			notices.append("495年波纹 · 喘息，再" + str(4 - n % ripple_cycle) + "式重新锁定数字")
	if _has(board, "sakuyaForecast"):
		notices.append("咲夜时停预告 · 下次依序执行两式；改数或封存可拆招" if not out.forecast.is_empty() else "咲夜的世界 · 偶数行动后预告下次时停两式")
	out.notice = "；".join(notices)
	if board.has("extraRules") and _has(board,"sakuyaForecast"):
		out.notice = out.notice.replace("咲夜", "机器人").replace("两式", str(forecast_count(board))+"式")
	if extra_rule(board,"laserName","") != "": out.notice = out.notice.replace("记忆魔炮",str(extra_rule(board,"laserName","")))
	if board.has("extraRules") and _has(board,"unconscious"): out.notice = out.notice.replace("由恋接管","由机器人再演接管")
	return out

static func _event(events: Array, kind: String, text: String, details: Dictionary = {}) -> void:
	var row: Dictionary = {"kind": kind, "label": text}
	row.merge(details, true)
	events.append(row)

static func _zero(board: Dictionary, events: Array, id: Variant, kind: String, title: String) -> void:
	var entry: Variant = _find(board, id)
	if entry == null or entry.h.sealed:
		_event(events, kind, title + " · 目标已封存或不存在，空放", {"target": id, "cancelled": true})
		return
	var before: int = int(entry.h.value)
	entry.h.value = 0
	entry.h.sealed = _goal(entry) == 0
	_event(events, kind, title + " · " + _label(board, id) + " " + str(before) + "→0", {"target": id, "before": before, "value": 0})

static func after_operation(board: Dictionary, _phase: Dictionary, action: Dictionary) -> Array:
	var n: int = int(board.playerOperations)
	var spell: Dictionary = board.get("spellState", {})
	var events: Array = []
	if spell.has("poison") and not _has(board,"randomPoison"):
		var previous = spell.poison.sourceId
		spell.poison.sourceId = next_mark_source(board,previous,false)
		spell.poison.cycle = n
		_event(events,"poisonShift","药标记轮换",{"sourceId":spell.poison.sourceId,"previousSourceId":previous,"reason":"player_operation"})
	if spell.has("lamp"):
		var previous: Array = lamp_status(board).sourceIds.duplicate()
		for owner in ["player","enemy"]:
			var key: String = owner+"SourceId"
			spell.lamp[key] = _side_lamp_source(board,owner,spell.lamp.get(key))
		spell.lamp.cycle = n
		var lamp: Dictionary = lamp_status(board)
		_event(events,"lampShift","双方萤灯轮换",{"sourceId":lamp.sourceId,"sourceIds":lamp.sourceIds,"previousSourceIds":previous,"reason":"player_operation"})
	var laser_cycle: int = int(extra_rule(board,"laserCycle",4))
	var ripple_cycle: int = int(extra_rule(board,"rippleCycle",4))
	var gap_every: int = int(extra_rule(board,"gapEvery",2))
	var sword_every: int = int(extra_rule(board,"swordEvery",3))
	if _has(board, "memoryLaser"):
		if n % laser_cycle == 2 % laser_cycle:
			_zero(board, events, spell.laser.target, "memoryLaser", "魔理沙记忆 · 激光命中")
		if n % laser_cycle == 0:
			spell.laser.cycle += 1
			spell.laser.target = _aim_laser(board, int(spell.laser.cycle))
			_event(events, "laserAim", "魔理沙记忆 · 瞄准" + _label(board, spell.laser.target) + "；再2式开炮", {"target": spell.laser.target})
	if _has(board, "gapSwap") and n % gap_every == 0:
		var ids: Array = spell.gap.targets
		var first: Variant = _find(board, ids[0]) if ids.size() > 0 else null
		var second: Variant = _find(board, ids[1]) if ids.size() > 1 else null
		if first != null and second != null and not first.h.sealed and not second.h.sealed:
			var before: Array = [first.h.value, second.h.value]
			first.h.value = before[1]
			second.h.value = before[0]
			first.h.sealed = first.h.value == _goal(first)
			second.h.sealed = second.h.value == _goal(second)
			_event(events, "gapSwap", "隙间交换 · " + _label(board, ids[0]) + " " + _text(before[0]) + "→" + _text(first.h.value) + "；" + _label(board, ids[1]) + " " + _text(before[1]) + "→" + _text(second.h.value), {"targets": ids.duplicate(), "before": before, "values": [first.h.value, second.h.value]})
		else:
			_event(events, "gapSwap", "隙间交换 · 标记位置已封存，本次空放", {"targets": ids.duplicate(), "cancelled": true})
		spell.gap.cycle += 1
		spell.gap.targets = _pair(board, int(spell.gap.cycle))
	if _has(board, "cloneEcho"):
		var entry: Variant = _find(board, action.get("source"))
		spell.cloneUnit = entry.u.id if entry != null and board.enemyUnits.has(entry.u) else null
	if _has(board, "laevatein") and n % sword_every == 0:
		_zero(board, events, spell.sword.target, "laevatein", "莱瓦汀剑击")
		spell.sword.cycle += 1
		spell.sword.target = _choose_hand(board, "enemy", int(spell.sword.cycle))
	if _has(board, "maze"):
		var entry: Variant = _find(board, action.get("target"))
		if entry != null and board.playerUnits.has(entry.u):
			var hands: Array = player_hands(board)
			var index: int = -1
			for i: int in range(hands.size()):
				if hands[i].id == action.target:
					index = i
					break
			spell.mazeTarget = null
			for i: int in range(1, hands.size() + 1):
				var hand: Dictionary = hands[(index + i) % hands.size()]
				if not hand.sealed:
					spell.mazeTarget = hand.id
					break
	if _has(board, "ripple"):
		if n % ripple_cycle == 2 % ripple_cycle:
			var value: Variant = spell.ripple.value
			var targets: Array = []
			for entry: Dictionary in _all(board):
				if not entry.h.sealed and entry.h.value == value:
					targets.append(entry.h.id)
			if targets.is_empty():
				_event(events, "ripple", "495年波纹 · 数字" + ("无" if value == null else _text(value)) + "已不在场，本次空放", {"lockedValue": value, "cancelled": true})
			for id: Variant in targets:
				_zero(board, events, id, "ripple", "495年波纹 · 锁定" + _text(value))
		if n % ripple_cycle == 0:
			spell.ripple.cycle += 1
			spell.ripple.value = _wave_value(board, int(spell.ripple.cycle))
			_event(events, "rippleAim", "495年波纹 · 锁定数字" + ("无" if spell.ripple.value == null else _text(spell.ripple.value)) + "；再2式发动", {"lockedValue": spell.ripple.value})
	if extra_rule(board,"laserName","") != "":
		for event in events:
			if event.kind in ["memoryLaser","laserAim"]: event.label = event.label.replace("魔理沙记忆",str(extra_rule(board,"laserName","")))
	return events

static func enemy_source_override(board: Dictionary, unit_id: Variant) -> Variant:
	var row: Variant = board.get("spellState", {}).get("relay", {}).get(unit_id, null)
	if row == null:
		return null
	var entry: Variant = _find(board, row.source)
	return [{"id": entry.h.id, "value": entry.h.value, "label": _label(board, entry.h.id)}] if entry != null and not entry.h.sealed else [{"id": "one", "value": 1, "label": "公共1"}]

static func after_enemy(board: Dictionary, unit_id: String) -> Array:
	if board.get("spellState", {}).get("relay", {}).has(unit_id):
		_refresh_relay(board, unit_id)
		return [{"kind": "relayAim", "label": "式神传令 · " + str(status(board).notice), "unitId": unit_id, "source": board.spellState.relay[unit_id].source}]
	return []

static func set_forecast(board: Dictionary, unit_id: String, plans: Array) -> void:
	var unit: Variant = _find_unit(board, unit_id)
	if _has(board, "sakuyaForecast") and unit != null and forecast_actor(board, unit):
		board.spellState.forecast = plans.duplicate(true)

static func live_action(board: Dictionary, unit_id: String, preferred: Variant, prevent_finish: bool) -> Variant:
	# Main-only live burst: choose from the actual board at each step. On the
	# first step retain a non-terminal legal move if one exists, so both steps play.
	var unit = _find_unit(board,unit_id)
	if unit == null: return null
	var active: Array=_active(unit)
	var sources: Array=[{"id":"one","value":1}]
	for player in board.playerUnits: sources.append_array(_active(player))
	var options: Array=[]
	var preferred_row: Dictionary={}
	for hand in active:
		for source in sources:
			for op in SIGN:
				var value: float=operation_value(board,"enemy",op,int(hand.value),int(source.value),source.id)
				if not is_finite(value) or value==hand.value: continue
				var action: Dictionary={"type":"operate","op":op,"source":source.id,"target":hand.id}
				var goal: int=int(hand.get("goal",unit.goal))
				var terminal: bool=active.size()==1 and int(value)==goal
				var row: Dictionary={"action":action,"terminal":terminal,"score":(-100 if int(value)==goal else 0)+absi(goal-int(value))}
				options.append(row)
				if preferred!=null and action==preferred: preferred_row=row
	if options.is_empty(): return null
	if prevent_finish and options.any(func(row: Dictionary) -> bool: return not row.terminal):
		options=options.filter(func(row: Dictionary) -> bool: return not row.terminal)
	if not preferred_row.is_empty() and (not prevent_finish or not preferred_row.terminal or options.all(func(row: Dictionary) -> bool: return row.terminal)):
		return preferred_row.action.duplicate(true)
	options.sort_custom(_forecast_less)
	return options[0].action.duplicate(true)

static func planned_action(board: Dictionary, unit_id: String, activation: int, step: int) -> Variant:
	if not _has(board, "sakuyaForecast") or activation % 2 != 1:
		return null
	var forecast: Array = board.get("spellState", {}).get("forecast", [])
	if step < 0 or step >= forecast.size():
		return null
	var row: Dictionary = forecast[step]
	var target: Variant = _find(board, row.action.target)
	var source: Variant = {"h": {"value": 1, "sealed": false}} if row.action.source == "one" else _find(board, row.action.source)
	if target == null or target.u.id != unit_id or target.h.sealed or source == null or source.h.sealed or source.h.value != row.sourceValue or target.h.value != row.targetValue:
		return null
	var value: float = operation_value(board,"enemy",str(row.action.op),int(target.h.value),int(source.h.value),row.action.source)
	return row.action.duplicate(true) if is_finite(value) and floor(value) == value and value >= 0 and value <= R.MAX_VALUE and value != target.h.value else null

static func _forecast_less(a: Dictionary, b: Dictionary) -> bool:
	if a.score != b.score:
		return a.score < b.score
	# JS JSON actions have fixed key order type/op/source/target. All varying
	# values are lowercase ASCII IDs; this preserves their localeCompare order.
	var first: String = str(a.action.op) + "\u001f" + str(a.action.source) + "\u001f" + str(a.action.target)
	var second: String = str(b.action.op) + "\u001f" + str(b.action.source) + "\u001f" + str(b.action.target)
	return first < second

static func build_forecast(board: Dictionary, unit_id: String) -> Array:
	var next: Dictionary = board.duplicate(true)
	var unit: Variant = _find_unit(next, unit_id)
	var plans: Array = []
	if unit == null:
		return plans
	for _step: int in range(forecast_count(board)):
		var sources: Array = [{"id": "one", "value": 1}]
		for player: Dictionary in next.playerUnits:
			sources.append_array(_active(player))
		var options: Array = []
		for hand: Dictionary in _active(unit):
			for source: Dictionary in sources:
				for op: String in ["add", "sub", "mul", "div"]:
					var value: float = operation_value(next,"enemy",op,int(hand.value),int(source.value),source.id)
					var goal: int = int(hand.get("goal", unit.goal))
					if is_finite(value) and floor(value) == value and value >= 0 and value <= R.MAX_VALUE and value != hand.value:
						var ordered: Array = [maxi(int(hand.value), int(source.value)), mini(int(hand.value), int(source.value))] if ["sub", "div"].has(op) else [hand.value, source.value]
						options.append({"action": {"type": "operate", "op": op, "source": source.id, "target": hand.id}, "sourceValue": source.value, "targetValue": hand.value, "formula": _label(next, hand.id) + "：" + formula(op,int(hand.value),int(source.value),int(value),_has(next,"nuclearHeat") and heat_ops(next).has(op)), "value": int(value), "score": (-100 if value == goal else 0) + absi(goal - int(value))})
		options.sort_custom(_forecast_less)
		if options.is_empty():
			break
		var chosen: Dictionary = options[0]
		var entry: Dictionary = _find(next, chosen.action.target)
		entry.h.value = chosen.value
		entry.h.sealed = entry.h.value == int(entry.h.get("goal", unit.goal))
		chosen.erase("score")
		chosen.erase("value")
		plans.append(chosen)
	return plans

static func _safe_integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floor(float(value)) == float(value) and value >= 0 and value <= 9007199254740991

static func _owner(board: Dictionary, id: Variant) -> Variant:
	if not id is String and not id is StringName:
		return null
	for owner: String in ["player", "enemy"]:
		for unit: Dictionary in board[owner + "Units"]:
			for hand: Dictionary in unit.hands:
				if hand.id == id:
					return owner
	return null

static func _same_keys(first: Dictionary, second: Dictionary) -> bool:
	var a: Array = []
	var b: Array = []
	for key: Variant in first:
		a.append(str(key))
	for key: Variant in second:
		b.append(str(key))
	a.sort()
	b.sort()
	return a == b

static func assert_state(board: Dictionary, active_phase: bool = true) -> bool:
	var state: Variant = board.get("spellState")
	var expected: Dictionary = initialize(board.duplicate(true))
	if not state is Dictionary or not _same_keys(state, expected):
		return false
	var operations: int = int(board.playerOperations)
	if expected.has("openingRelayDone") and not state.openingRelayDone is bool: return false
	if expected.has("randomFreeze"):
		var freeze = state.get("randomFreeze")
		if not freeze is Dictionary or not _same_keys(freeze,{"ops":[],"cycle":0}) or not freeze.ops is Array or freeze.ops.size()!=2 or freeze.ops[0]==freeze.ops[1]: return false
		for op in freeze.ops:
			if not op is String or not SIGN.has(op): return false
		if freeze.cycle != operations and (active_phase or freeze.cycle != maxi(0,operations-1)): return false
	if expected.has("nuclear"):
		var n: Variant=state.get("nuclear")
		if not n is Dictionary or not n.has_all(["fireOp","iceSourceId","cycle"]) or not SIGN.has(n.fireOp) or not _safe_integer(n.cycle): return false
		if int(n.cycle)!=operations and (active_phase or int(n.cycle)!=maxi(0,operations-1)): return false
		if _has(board,"nuclearHeat") and n.iceSourceId!=null: return false
		if _has(board,"tripleNuclearHeat"):
			if not n.get("fireOps") is Array or n.fireOps.size()!=3 or not SIGN.has(n.get("safeOp")) or n.fireOp!=n.fireOps[0]:return false
			var seen:Array=[]
			for op in n.fireOps:
				if not SIGN.has(op) or op in seen or op==n.safeOp:return false
				seen.append(op)
		if _has(board,"nuclearDisaster") and n.iceSourceId!=null and _find(board,n.iceSourceId)==null: return false
	if expected.has("poison"):
		var mark = state.get("poison")
		if not mark is Dictionary or not mark.has_all(["sourceId","cycle"]) or not _safe_integer(mark.cycle): return false
		if int(mark.cycle)!=operations and (active_phase or int(mark.cycle)!=maxi(0,operations-1)): return false
		if mark.sourceId!=null and _owner(board,mark.sourceId)!="enemy" and not (_has(board,"randomPoison") and mark.sourceId=="one"): return false
	if expected.has("lamp"):
		var mark = state.get("lamp")
		if not mark is Dictionary or not _same_keys(mark,{"playerSourceId":null,"enemySourceId":null,"cycle":0}) or not _safe_integer(mark.cycle): return false
		if int(mark.cycle)!=operations and (active_phase or int(mark.cycle)!=maxi(0,operations-1)): return false
		for owner in ["player","enemy"]:
			var id = mark[owner+"SourceId"]
			if id != null and _owner(board,id)!=owner: return false
	if expected.has("reactor") and not state.reactor is Dictionary: return false
	for key: String in ["laser", "gap", "sword", "ripple"]:
		if not expected.has(key):
			continue
		var row: Variant = state.get(key)
		if not row is Dictionary or not _safe_integer(row.get("cycle")):
			return false
		var period: int = int(extra_rule(board,"gapEvery",2)) if key == "gap" else int(extra_rule(board,"swordEvery",3)) if key == "sword" else int(extra_rule(board,"laserCycle",4)) if key == "laser" else int(extra_rule(board,"rippleCycle",4))
		if row.cycle != int(floor(float(operations) / period)) and (active_phase or row.cycle != int(floor(float(maxi(0, operations - 1)) / period))):
			return false
	for spec: Array in [["laser", "player"], ["sword", "enemy"]]:
		if expected.has(spec[0]):
			if not state[spec[0]].has("target"):
				return false
			if state[spec[0]].target != null and _owner(board, state[spec[0]].target) != spec[1]:
				return false
	if expected.has("gap"):
		var ids: Variant = state.gap.get("targets")
		if not ids is Array or not [0, 2].has(ids.size()):
			return false
		for id: Variant in ids:
			if _owner(board, id) != "enemy":
				return false
		if not ids.is_empty() and _find(board, ids[0]).u == _find(board, ids[1]).u:
			return false
	if expected.has("ripple") and not state.ripple.has("value"):
		return false
	if expected.has("ripple") and state.ripple.value != null:
		var value: Variant = state.ripple.value
		if not _safe_integer(value) or value < 1 or value > R.MAX_VALUE:
			return false
		for entry: Dictionary in _all(board):
			if _goal(entry) == value:
				return false
	if expected.has("cloneUnit") and state.cloneUnit != null and _find_unit(board, state.cloneUnit) == null:
		return false
	if expected.has("mazeTarget") and state.mazeTarget != null and _owner(board, state.mazeTarget) != "player":
		return false
	if expected.has("relay"):
		if not state.relay is Dictionary or not _same_keys(state.relay, expected.relay):
			return false
		for id: String in state.relay:
			var row: Variant = state.relay[id]
			if not row is Dictionary or not _safe_integer(row.get("cycle")) or row.cycle < 1:
				return false
			if not row.get("source") is String and not row.get("source") is StringName:
				return false
			if row.get("source") != "one":
				var entry: Variant = _find(board, row.get("source"))
				if entry == null or entry.u.id != ("yukari" if id == "ran" else "ran"):
					return false
	if expected.has("forecast"):
		if not state.forecast is Array or state.forecast.size() > forecast_count(board):
			return false
		for row: Variant in state.forecast:
			if not row is Dictionary:
				return false
			var action: Variant = row.get("action")
			if not action is Dictionary:
				return false
			if not action.get("type") is String and not action.get("type") is StringName:
				return false
			if action.type != "operate" or not SIGN.has(action.get("op")):
				return false
			if not action.get("source") is String and not action.get("source") is StringName:
				return false
			var target: Variant = _find(board, action.get("target"))
			if target == null or not forecast_actor(board, target.u) or action.get("source") != "one" and _owner(board, action.get("source")) != "player":
				return false
			for value: Variant in [row.get("sourceValue"), row.get("targetValue")]:
				if not _safe_integer(value) or value > R.MAX_VALUE:
					return false
			if not row.get("formula") is String or row.formula.length() > 200:
				return false
	return true
