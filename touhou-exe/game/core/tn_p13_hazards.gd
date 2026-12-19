class_name TnP13Hazards
extends RefCounted
const C=preload("tn_content.gd")
const M=preload("tn_math.gd")
const W=preload("tn_p13_content.gd")
const T=preload("tn_p20_content.gd")
const U=preload("tn_p21_rules.gd")
const D=preload("tn_p23_content.gd")
const Flight=preload("tn_outward_potions.gd")
const FREEZE_MS=6945
const IMMUNITY_MS=4445
const LINE_MS=11112
const RADIUS=0.018
const ASPECT=16.0/9.0

static func line_ms(s:Dictionary)->int:
	if s.get("campaign","main")=="extra" or float(D.P26_TUNING.lineSeconds[s.difficulty])==2.0:return LINE_MS
	return int(round(C.to_game_ms(float(D.P26_TUNING.lineSeconds[s.difficulty])*1000)))

static func active(s: Dictionary) -> bool:
	return "eternalPotions" in s.battle.mechanics or "gentleEternity" in s.battle.mechanics

static func survival(s: Dictionary) -> bool:
	return "gentleEternity" in s.battle.mechanics

static func initialize(s: Dictionary) -> void:
	s.erase("hazards")
	if not active(s):return
	s.hazards={"layout":{},"layoutAspect":ASPECT,"pointer":null,"volleyId":0,"frozenUntilMs":s.timing.nowMs,"invulnerableUntilMs":s.timing.nowMs,"bottles":[],"pending":[],"lineSerial":0}
	if survival(s):upgrade_survival(s)

static func upgrade_survival(s: Dictionary) -> void:
	if not active(s) or not survival(s):return
	var h:Dictionary=s.hazards
	h.cutBlockedUntilMs=s.timing.nowMs
	h.volleyId=1;h.frozenUntilMs=s.timing.nowMs
	Flight.initialize(s)

static func upgrade_outward(s:Dictionary)->void:
	if survival(s):Flight.initialize(s)

static func refresh_outward_origin(s:Dictionary)->void:
	if survival(s):Flight.refresh_origin(s)

static func can_cut(s: Dictionary, at: int) -> bool:
	return at>=int(s.hazards.cutBlockedUntilMs)

static func fraction(s: Dictionary, volley: int, serial: int, axis: String) -> float:
	return float((str(s.seed)+":"+s.phaseId+":"+str(volley)+":"+str(serial)+":"+axis).sha256_text().substr(0,8).hex_to_int())/4294967296.0

static func volley(s: Dictionary) -> Dictionary:
	var h: Dictionary=s.hazards
	h.volleyId+=1
	h.frozenUntilMs=s.timing.nowMs+FREEZE_MS
	_spawn_bottles(s)
	return {"kind":"potionVolley","label":"咲夜停住刹那 · 永琳取出十瓶长生不老药，1.25秒后散射","volleyId":h.volleyId,"count":10,"unitId":"sakuya","frozenUntilMs":h.frozenUntilMs}

static func _spawn_bottles(s: Dictionary) -> void:
	var h: Dictionary=s.hazards
	h.bottles=[]
	for i in 10:
		var angle: float=TAU*fraction(s,h.volleyId,i,"angle")
		var speed: float=(.20+.15*fraction(s,h.volleyId,i,"speed"))*.00018
		var anchor: Array=h.layout.get("e-eirin-r",[.77,.24])
		var angle_ring: float=TAU*i/10.0
		var start: Array=[clampf(anchor[0]+cos(angle_ring)*.10/ASPECT,.04,.96),clampf(anchor[1]+sin(angle_ring)*.10,.04,.96)]
		h.bottles.append({"id":"potion-"+str(h.volleyId)+"-"+str(i),"origin":[clampf((float(start[0])-.03)/.94,0,1),clampf((float(start[1])-.03)/.94,0,1)],"velocity":[cos(angle)*speed/float(h.layoutAspect),sin(angle)*speed],"startedAtMs":h.frozenUntilMs,"radius":RADIUS})

static func bounce(value: float) -> float:
	return 1.0-absf(fposmod(value,2.0)-1.0)

static func position(ball: Dictionary, at: int) -> Vector2:
	if ball.get("mode")=="outward":return Flight.position(ball,at)
	var dt: int=maxi(0,at-int(ball.startedAtMs))
	return Vector2(.03+.94*bounce(float(ball.origin[0])+float(ball.velocity[0])*dt),.03+.94*bounce(float(ball.origin[1])+float(ball.velocity[1])*dt))

static func scaled(point: Vector2,aspect: float=ASPECT) -> Vector2:
	return Vector2(point.x*aspect,point.y)

static func segment_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
	var edge: Vector2=b-a
	var t: float=clampf((point-a).dot(edge)/edge.length_squared(),0,1) if edge.length_squared()>.0000000001 else 0.0
	return point.distance_to(a+edge*t)

static func intersects(a: Vector2,b: Vector2,c: Vector2,d: Vector2,radius: float,aspect: float=ASPECT) -> bool:
	a=scaled(a,aspect);b=scaled(b,aspect);c=scaled(c,aspect);d=scaled(d,aspect)
	if Geometry2D.segment_intersects_segment(a,b,c,d)!=null:return true
	return minf(minf(segment_distance(a,c,d),segment_distance(b,c,d)),minf(segment_distance(c,a,b),segment_distance(d,a,b)))<=radius

static func potion_hit(s: Dictionary, id: String, at: int) -> Dictionary:
	var h: Dictionary=s.hazards
	h.invulnerableUntilMs=at+IMMUNITY_MS
	if survival(s):
		h.cutBlockedUntilMs=at+T.CUT_BLOCK_MS
		return {"kind":"potionCollision","effect":"cut-block","label":"碰到蓝色中玉 · 3秒内无法切线；BOMB仍可用","bottleId":id,"collisionAtMs":at,"changed":[],"invulnerableUntilMs":h.invulnerableUntilMs,"cutBlockedUntilMs":h.cutBlockedUntilMs,"cutBlockedRemainingMs":T.CUT_BLOCK_MS}
	var changed: Array=[]
	for unit in s.battle.playerUnits:
		for hand in unit.hands:
			if hand.sealed:continue
			changed.append({"id":hand.id,"before":hand.value,"value":99,"wasSealed":false})
			hand.value=99
	return {"kind":"potionCollision","effect":"number-99","label":"碰到长生不老药 · 自机未封存数字变99；已封存手与敌方不变，0.8秒内不重复命中","bottleId":id,"collisionAtMs":at,"changed":changed,"invulnerableUntilMs":h.invulnerableUntilMs}

static func cursor_at(h: Dictionary,at: int) -> Vector2:
	if h.has("motion"):
		var motion: Dictionary=h.motion
		var t: float=clampf(float(at-motion.fromMs)/maxi(1,motion.toMs-motion.fromMs),0,1)
		return Vector2(motion.from[0],motion.from[1]).lerp(Vector2(motion.to[0],motion.to[1]),t)
	return Vector2(h.pointer.x,h.pointer.y)

static func cut_event(pending: Dictionary,at: int,point: Vector2) -> Dictionary:
	return {"kind":"enemyLineCut","label":"划断"+pending.unitId+"的运算线 · 本式取消","id":pending.id,"unitId":pending.unitId,"source":pending.source,"target":pending.target,"op":pending.op,"points":pending.points.duplicate(true),"startAtMs":pending.startAtMs,"endAtMs":pending.endAtMs,"cutAtMs":at,"cutPoint":[point.x,point.y]}

static func advance(s: Dictionary, from_ms: int, to_ms: int) -> Array:
	var events: Array=[]
	if not active(s):return events
	if s.hazards.pointer==null:
		if survival(s):Flight.refresh(s,to_ms)
		return events
	var h: Dictionary=s.hazards
	var at: int=from_ms
	while at<to_ms:
		if survival(s):Flight.refresh(s,at)
		var end: int=mini(to_ms,at+80)
		var cursor_from: Vector2=cursor_at(h,at)
		var cursor_to: Vector2=cursor_at(h,end)
		if at>=h.frozenUntilMs and at>=h.invulnerableUntilMs:
			for ball in h.bottles:
				# Keep swept collision and clip outward movement to its lifetime.
				var begin_at:int=maxi(at,int(ball.startedAtMs)) if survival(s) else at
				var end_at:int=mini(end,int(ball.expiresAtMs)-1) if survival(s) else end
				if end_at<begin_at:continue
				if segment_distance(Vector2.ZERO,scaled(position(ball,begin_at)-cursor_at(h,begin_at),h.layoutAspect),scaled(position(ball,end_at)-cursor_at(h,end_at),h.layoutAspect))<=RADIUS:
					events.append(potion_hit(s,ball.id,end_at));break
		if survival(s) and can_cut(s,end) and cursor_from.distance_squared_to(cursor_to)>.0000000001:
			# Do not let a segment crossing the expiry retroactively cut its blocked part.
			if at<h.cutBlockedUntilMs:cursor_from=cursor_at(h,int(h.cutBlockedUntilMs))
			if cursor_from.distance_squared_to(cursor_to)<=.0000000001:
				at=end;continue
			for pending in h.pending.duplicate():
				if end>=pending.endAtMs:continue
				var points: Array=visible_points(pending,end,h.layoutAspect)
				for i in range(1,points.size()):
					if intersects(cursor_from,cursor_to,Vector2(points[i-1][0],points[i-1][1]),Vector2(points[i][0],points[i][1]),.008,h.layoutAspect):
						h.pending=h.pending.filter(func(row:Dictionary)->bool:return row.id!=pending.id)
						events.append(cut_event(pending,end,cursor_to));break
		at=end
	if survival(s):Flight.refresh(s,to_ms)
	return events

static func pointer(s: Dictionary,x: float,y: float) -> Array:
	var h: Dictionary=s.hazards
	var now: int=s.timing.nowMs
	if survival(s):Flight.refresh(s,now)
	var current: Vector2=Vector2(x,y)
	var previous: Vector2=current if h.pointer==null else Vector2(h.pointer.x,h.pointer.y)
	var moving: bool=h.pointer!=null and previous.distance_squared_to(current)>.00000001
	h.pointer={"x":x,"y":y,"atMs":now}
	var events: Array=[]
	if now>=h.frozenUntilMs and now>=h.invulnerableUntilMs:
		for ball in h.bottles:
			if survival(s) and not Flight.visible(ball,now):continue
			if segment_distance(scaled(position(ball,now),h.layoutAspect),scaled(previous,h.layoutAspect),scaled(current,h.layoutAspect))<=RADIUS:
				events.append(potion_hit(s,ball.id,now));break
	if survival(s) and can_cut(s,now) and moving:
		for pending in h.pending.duplicate():
			if now<=pending.startAtMs or now>=pending.endAtMs:continue
			var points: Array=visible_points(pending,now,h.layoutAspect)
			for i in range(1,points.size()):
				if intersects(previous,current,Vector2(points[i-1][0],points[i-1][1]),Vector2(points[i][0],points[i][1]),.008,h.layoutAspect):
					h.pending=h.pending.filter(func(row:Dictionary)->bool:return row.id!=pending.id)
					events.append(cut_event(pending,now,current))
					break
	return events

static func visible_points(pending: Dictionary, now: int,aspect: float=ASPECT) -> Array:
	var p: Array=pending.points
	if p.size()!=3:return []
	var a: Vector2=Vector2(p[0][0],p[0][1]);var b: Vector2=Vector2(p[1][0],p[1][1]);var c: Vector2=Vector2(p[2][0],p[2][1])
	var ab: float=scaled(a,aspect).distance_to(scaled(b,aspect));var bc: float=scaled(b,aspect).distance_to(scaled(c,aspect))
	var distance: float=(ab+bc)*clampf(float(now-pending.startAtMs)/maxi(1,pending.endAtMs-pending.startAtMs),0,1)
	if distance<=ab:
		var end: Vector2=a.lerp(b,distance/maxf(.00000001,ab));return [p[0],[end.x,end.y]]
	var end: Vector2=b.lerp(c,(distance-ab)/maxf(.00000001,bc));return [p[0],p[1],[end.x,end.y]]

static func status(s: Dictionary) -> Dictionary:
	if not active(s):return {}
	var h: Dictionary=s.hazards
	var bottles: Array=h.bottles.duplicate(true)
	for ball in bottles:
		var p: Vector2=position(ball,s.timing.nowMs);ball.position=[p.x,p.y]
	var out:Dictionary={"potions":{"active":true,"mode":"cut-block" if survival(s) else "number-99","motion":"outward" if survival(s) else "bounce","volleyId":h.volleyId,"frozenUntilMs":h.frozenUntilMs,"invulnerableUntilMs":h.invulnerableUntilMs,"nowMs":s.timing.nowMs,"bottles":bottles}}
	if survival(s):out.eternity={"active":true,"durationMs":88889 if s.get("campaign","main")=="main" and s.phaseId=="sakuya-s4" else W.SURVIVAL_MS,"pending":h.pending.duplicate(true),"cutBlockedUntilMs":h.cutBlockedUntilMs,"cutBlockedRemainingMs":maxi(0,h.cutBlockedUntilMs-s.timing.nowMs),"canCut":can_cut(s,s.timing.nowMs)}
	return out

static func coordinate(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=0 and value<=1

static func pair(value: Variant) -> bool:
	return value is Array and value.size()==2 and coordinate(value[0]) and coordinate(value[1])

static func layout_error(s: Dictionary,points: Variant) -> String:
	if not points is Dictionary:return "场景坐标须为字典"
	if "fateCoins" in s.battle.mechanics:return "" if points.is_empty() else "钱币符没有运算坐标"
	var ids: Array=["op-add","op-sub","op-mul","op-div"]
	if "lonelyBullets" not in s.battle.mechanics and "dreamNumbers" not in s.battle.mechanics:ids.append("one")
	for owner in ["player","enemy"]:
		for unit in s.battle[owner+"Units"]:
			for hand in unit.hands:ids.append(hand.id)
	for id in ids:
		if not points.has(id) or not pair(points[id]):return "场景缺少合法坐标："+id
	if points.size()!=ids.size():return "场景包含未知坐标"
	return ""

static func valid(s: Dictionary) -> bool:
	if not active(s):return not s.has("hazards")
	var h: Variant=s.get("hazards")
	if not h is Dictionary or h.has("motion") or not h.has_all(["layout","layoutAspect","pointer","volleyId","frozenUntilMs","invulnerableUntilMs","bottles","pending","lineSerial"]):return false
	if not (h.layoutAspect is float or h.layoutAspect is int) or not is_finite(float(h.layoutAspect)) or h.layoutAspect<.5 or h.layoutAspect>4:return false
	if not h.layout is Dictionary or (not h.layout.is_empty() and not layout_error(s,h.layout).is_empty()):return false
	for key in ["volleyId","frozenUntilMs","invulnerableUntilMs","lineSerial"]:
		if not integer(h[key]) or h[key]<0:return false
	if h.pointer!=null and (not h.pointer is Dictionary or not h.pointer.has_all(["x","y","atMs"]) or not coordinate(h.pointer.x) or not coordinate(h.pointer.y) or not integer(h.pointer.atMs) or h.pointer.atMs>s.timing.nowMs or h.pointer.atMs<s.timing.phaseStartMs):return false
	if h.invulnerableUntilMs>s.timing.nowMs+IMMUNITY_MS or h.frozenUntilMs>s.timing.nowMs+FREEZE_MS:return false
	if not survival(s) and h.frozenUntilMs!=s.timing.freezeUntilMs:return false
	if not h.bottles is Array or h.bottles.size() not in ([30] if survival(s) else [0,10]) or not h.pending is Array or h.pending.size()>U.MAX_LINES:return false
	if survival(s):
		if h.bottles.size()!=30 or h.volleyId!=1:return false
		if not integer(h.get("cutBlockedUntilMs")) or h.cutBlockedUntilMs<s.timing.phaseStartMs or h.cutBlockedUntilMs>s.timing.nowMs+T.CUT_BLOCK_MS:return false
		if h.frozenUntilMs<s.timing.phaseStartMs or h.frozenUntilMs>s.timing.nowMs:return false
		for unit in s.battle.playerUnits:
			for hand in unit.hands:
				if (hand.sealed and hand.value!=M.goal_of(unit,hand)) or (not hand.sealed and hand.value!=99):return false
	else:
		if h.has("cutBlockedUntilMs"):return false
		if not h.pending.is_empty() or (h.volleyId==0)!=h.bottles.is_empty():return false
	var ids: Array=[]
	var slots:Array=[]
	for ball in h.bottles:
		if not ball is Dictionary or not ball.has_all(["id","origin","velocity","startedAtMs","radius"]):return false
		if not ball.id is String or ball.id in ids or not pair(ball.origin) or not ball.velocity is Array or ball.velocity.size()!=2 or ball.radius!=RADIUS:return false
		ids.append(ball.id)
		for v in ball.velocity:
			if not (v is int or v is float) or not is_finite(float(v)) or absf(float(v))>(.00020 if survival(s) else .00007):return false
		if not integer(ball.startedAtMs):return false
		if survival(s):
			if not Flight.valid(ball,s) or ball.slot in slots:return false
			slots.append(ball.slot)
		elif ball.startedAtMs!=h.frozenUntilMs or ball.startedAtMs>s.timing.nowMs+FREEZE_MS or ball.has("mode"):return false
	ids=[]
	var targets: Array=[]
	var activations: Array=[]
	for line in h.pending:
		if not line is Dictionary or not line.has_all(["id","unitId","source","target","op","action","startAtMs","endAtMs","points","sourceValue","targetValue","index","activation"]):return false
		if line.id in ids or not line.id is String or line.op not in ["add","sub","mul","div"] or not integer(line.startAtMs) or not integer(line.endAtMs) or line.endAtMs-line.startAtMs!=line_ms(s) or line.startAtMs<s.timing.phaseStartMs or line.startAtMs>s.timing.nowMs or line.endAtMs<=s.timing.nowMs:return false
		ids.append(line.id)
		var activation_key: String=str(line.unitId)+":"+str(line.activation)
		if activation_key in activations:return false
		targets.append(line.target);activations.append(activation_key)
		if not line.points is Array or line.points.size()!=3:return false
		for point in line.points:
			if not pair(point):return false
		if not line.source is String or not line.target is String or not line.unitId is String:return false
		var target: Variant=M.find_hand(s.battle,line.target)
		if line.get("mode")!="converge" or target==null or target.owner!="enemy" or target.unit.id!=line.get("targetUnitId") or not integer(line.index) or line.index<0 or line.index>=s.battle.enemyUnits.size() or s.battle.enemyUnits[line.index].id!=line.unitId:return false
		if not integer(line.activation) or line.activation<1 or line.activation>s.timing.enemyTimers[line.index].activations:return false
		if not line.action is Dictionary or line.action!={"type":"operate","source":line.source,"target":line.target,"op":line.op}:return false
		var source: Variant=M.find_hand(s.battle,line.source)
		if line.source!="one" and (source==null or source.owner!="player"):return false
		if line.source=="one" and (line.sourceValue!=1 or not line.get("legacySource",false)):return false
		if not integer(line.sourceValue) or not integer(line.targetValue) or line.sourceValue<0 or line.sourceValue>99 or line.targetValue<0 or line.targetValue>99:return false
	return true

static func integer(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and floor(float(v))==float(v) and absf(float(v))<=9007199254740991.0
