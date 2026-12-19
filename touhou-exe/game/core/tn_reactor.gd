class_name TnReactor
extends RefCounted
## Live reactor state uses only the battle's effective clock. No wall clock or UI.
const C = preload("tn_content.gd")

static func active(s: Dictionary) -> bool:
	return "liveReactor" in s.battle.mechanics

static func timer(s: Dictionary) -> Dictionary:
	for row in s.timing.enemyTimers:
		if row.unitId == "utsuho": return row
	return {}

static func _fraction(s: Dictionary, serial: int, axis: String) -> float:
	# A separate public deterministic stream: never expose or advance private AI RNG.
	var key: String = str(s.seed)+":"+str(s.stage)+":"+str(s.spellIndex)+":"+str(s.timing.phaseStartMs)+":"+str(serial)+":"+axis
	return float(key.sha256_text().substr(0,8).hex_to_int())/4294967296.0

static func spawn_ball(s: Dictionary) -> Dictionary:
	var r: Dictionary = s.battle.spellState.reactor
	r.iceSerial += 1
	var serial: int = r.iceSerial
	var speed: float = 90.0+_fraction(s,serial,"speed")*60.0
	var angle: float = deg_to_rad(25.0+_fraction(s,serial,"angle")*40.0)
	var scale: float = C.to_wall_ms(1.0)/1000.0
	var vx: float = cos(angle)*speed/1200.0*scale
	var vy: float = sin(angle)*speed/700.0*scale
	if _fraction(s,serial,"sx")<0.5: vx=-vx
	if _fraction(s,serial,"sy")<0.5: vy=-vy
	return {"id":"ice-"+str(s.stage)+"-"+str(s.timing.phaseStartMs)+"-"+str(serial),"originMicro":[int(round((0.08+_fraction(s,serial,"x")*0.84)*1000000)),int(round((0.08+_fraction(s,serial,"y")*0.84)*1000000))],"velocityNano":[int(round(vx*1000000000)),int(round(vy*1000000000))],"startedAtMs":s.timing.nowMs}

static func initialize(s: Dictionary) -> void:
	if not active(s): return
	var right_id: String = ""
	for unit in s.battle.enemyUnits:
		if unit.id == "utsuho": right_id=unit.hands[1].id
	var count: int = 3 if s.difficulty=="hard" else 4 if s.difficulty=="lunatic" else 2
	var r: Dictionary = {"fireUnitId":"utsuho","fireHandId":right_id,"cycle":1,"startedAtMs":s.timing.nowMs,"deadlineMs":timer(s).readyAtMs,"quenched":false,"iceSerial":0,"iceCount":count,"iceBalls":[]}
	s.battle.spellState.reactor = r
	for _i in count: r.iceBalls.append(spawn_ball(s))

static func sync_deadline(s: Dictionary) -> void:
	if active(s): s.battle.spellState.reactor.deadlineMs=timer(s).readyAtMs

static func new_cycle(s: Dictionary) -> Dictionary:
	var r: Dictionary = s.battle.spellState.reactor
	r.cycle += 1
	r.startedAtMs = s.timing.nowMs
	r.deadlineMs = timer(s).readyAtMs
	r.quenched = false
	while r.iceBalls.size()<r.iceCount:r.iceBalls.append(spawn_ball(s))
	return {"kind":"reactorCycle","label":"空右手重新聚火 · 下一次行动到点前拖冰球灭火","cycle":r.cycle,"fireHandId":r.fireHandId,"deadlineMs":r.deadlineMs}

static func expire(s: Dictionary) -> Dictionary:
	var r: Dictionary = s.battle.spellState.reactor
	if r.quenched:
		return {"kind":"reactorSafe","label":"空的行动冷却到点 · 本轮火球已熄灭，免于爆炸","cycle":r.cycle,"fireHandId":r.fireHandId}
	var targets: Array = []
	var before: Array = []
	var values: Array = []
	for unit in s.battle.playerUnits:
		for hand in unit.hands:
			if hand.sealed: continue
			targets.append(hand.id);before.append(hand.value);values.append(0)
			hand.value=0
			hand.sealed=int(hand.get("goal",unit.goal))==0
	return {"kind":"nuclearExplosion","label":"空右手火球爆炸 · 我方未封存数字归0，封存保留","cycle":r.cycle,"fireHandId":r.fireHandId,"targets":targets,"before":before,"values":values,"cancelled":targets.is_empty()}

static func quench_error(s: Dictionary, ice_id: Variant, cycle: Variant) -> String:
	if s.phase!="battle" or not active(s): return "当前不是切尔诺贝利的战斗阶段"
	var r: Dictionary=s.battle.spellState.reactor
	if not cycle is int and not cycle is float: return "冰球周期无效"
	if not is_finite(float(cycle)) or floor(float(cycle))!=float(cycle) or cycle!=r.cycle: return "火球周期已经变化，请重新抓取冰球"
	if r.quenched: return "这一轮火球已经熄灭"
	if s.timing.nowMs>=r.deadlineMs: return "火球已到爆炸时刻"
	if not ice_id is String: return "冰球编号无效"
	for ball in r.iceBalls:
		if ball.id==ice_id: return ""
	return "这枚冰球已经被消耗，请抓取场上的冰球"

static func quench(s: Dictionary, ice_id: String) -> Dictionary:
	var r: Dictionary=s.battle.spellState.reactor
	for i in r.iceBalls.size():
		if r.iceBalls[i].id==ice_id:
			r.iceBalls.remove_at(i)
			break
	
	r.quenched=true
	return {"kind":"reactorQuenched","label":"冰球投入空右手 · 本轮火球熄灭；普通操作冷却不变","cycle":r.cycle,"fireHandId":r.fireHandId,"iceId":ice_id,"replacementId":null}

static func _bounce(value: float) -> float:
	return 1.0-absf(fposmod(value,2.0)-1.0)

static func status(s: Dictionary) -> Dictionary:
	var r: Dictionary=s.battle.spellState.reactor.duplicate(true)
	r.erase("iceSerial")
	r.mode="reactor"
	r.requiresExtinguish=true
	r.bonus=0
	r.remainingMs=maxi(0,int(r.deadlineMs-s.timing.nowMs))
	r.heatProgress=clampf(float(s.timing.nowMs-r.startedAtMs)/maxi(1,int(r.deadlineMs-r.startedAtMs)),0,1)
	for ball in r.iceBalls:
		ball.origin=[float(ball.originMicro[0])/1000000.0,float(ball.originMicro[1])/1000000.0]
		ball.velocity=[float(ball.velocityNano[0])/1000000000.0,float(ball.velocityNano[1])/1000000000.0]
		ball.erase("originMicro");ball.erase("velocityNano")
		var dt: int=maxi(0,int(s.timing.nowMs-ball.startedAtMs))
		ball.position=[_bounce(float(ball.origin[0])+float(ball.velocity[0])*dt),_bounce(float(ball.origin[1])+float(ball.velocity[1])*dt)]
	return r

static func valid(s: Dictionary) -> bool:
	if not active(s): return true
	var r: Variant=s.battle.spellState.get("reactor")
	if not r is Dictionary or r.size()!=9 or not r.has_all(["fireUnitId","fireHandId","cycle","startedAtMs","deadlineMs","quenched","iceSerial","iceCount","iceBalls"]): return false
	return _valid_fields(s,r)

static func _integer(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and floor(float(v))==float(v) and v>=0 and v<=9007199254740991

static func _valid_fields(s: Dictionary, r: Dictionary) -> bool:
	for key in ["cycle","startedAtMs","deadlineMs","iceSerial","iceCount"]:
		if not _integer(r[key]): return false
	if not r.quenched is bool or not r.iceBalls is Array: return false
	if r.fireUnitId!="utsuho" or r.cycle<1 or r.iceSerial<r.iceCount or r.iceSerial>r.iceCount+r.cycle: return false
	if s.phase=="battle" and r.cycle!=maxi(1,int(timer(s).activations)-int(C.enemy_timing(s.difficulty,s.battle.enemyUnits[0]).openingGrace)+1): return false
	var expected_count: int=3 if s.difficulty=="hard" else 4 if s.difficulty=="lunatic" else 2
	if r.iceCount!=expected_count or r.iceBalls.size()!=expected_count-(1 if r.quenched else 0): return false
	var expected_hand: String=""
	for unit in s.battle.enemyUnits:
		if unit.id=="utsuho": expected_hand=unit.hands[1].id
	if r.fireHandId!=expected_hand: return false
	if r.startedAtMs<s.timing.phaseStartMs or r.startedAtMs>s.timing.nowMs or r.deadlineMs<=r.startedAtMs: return false
	if s.phase=="battle" and (r.deadlineMs!=timer(s).readyAtMs or r.deadlineMs<s.timing.nowMs): return false
	var ids: Array=[]
	for ball in r.iceBalls:
		if not ball is Dictionary or ball.size()!=4 or not ball.has_all(["id","originMicro","velocityNano","startedAtMs"]): return false
		if not ball.id is String or ball.id in ids or not ball.id.begins_with("ice-"+str(s.stage)+"-"+str(s.timing.phaseStartMs)+"-"): return false
		ids.append(ball.id)
		var serial_text: String=ball.id.get_slice("-",3)
		if not serial_text.is_valid_int() or int(serial_text)<1 or int(serial_text)>r.iceSerial: return false
		if ball.id!="ice-"+str(s.stage)+"-"+str(s.timing.phaseStartMs)+"-"+str(int(serial_text)): return false
		if not _integer(ball.startedAtMs) or ball.startedAtMs<s.timing.phaseStartMs or ball.startedAtMs>s.timing.nowMs: return false
		if not ball.originMicro is Array or not ball.velocityNano is Array or ball.originMicro.size()!=2 or ball.velocityNano.size()!=2: return false
		for v in ball.originMicro:
			if not _integer(v) or v>1000000: return false
		for v in ball.velocityNano:
			if not (v is int or v is float) or not is_finite(float(v)) or floor(float(v))!=float(v) or absf(float(v))<1 or absf(float(v))>40000: return false
	return true
