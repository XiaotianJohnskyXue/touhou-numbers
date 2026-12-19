extends RefCounted
const COUNT=30
const STAGGER_MS=278 # 150.12ms effective battle time.
const RESPAWN_MS=1112 # 200.16ms effective battle time.
const RADIUS=.018
const EDGE=.04
static func fraction(s:Dictionary,serial:int,key:String)->float:
	return float((str(s.seed)+":"+s.phaseId+":outward:"+str(serial)+":"+key).sha256_text().left(8).hex_to_int())/4294967296.0
static func origin(s:Dictionary)->Array:
	var layout:Dictionary=s.hazards.layout
	var a:Array=layout.get("e-sakuya-l",[.25,.24]);var b:Array=layout.get("e-sakuya-r",[.39,.24])
	return [(float(a[0])+float(b[0]))*.5,(float(a[1])+float(b[1]))*.5]
static func expiry(ball:Dictionary)->int:
	var dt:float=INF
	for axis in 2:
		var v:float=ball.velocity[axis]
		if absf(v)<.000000000001:continue
		var edge:float=1.0+EDGE if v>0 else -EDGE
		dt=minf(dt,(edge-float(ball.origin[axis]))/v)
	return int(ball.startedAtMs)+maxi(1,int(ceil(dt)))
static func spawn(s:Dictionary,serial:int,started:int)->Dictionary:
	var angle:float=TAU*fraction(s,serial,"angle")
	var speed:float=(.24+.10*fraction(s,serial,"speed"))*.00027
	var ball:Dictionary={"id":"outward-"+str(serial),"mode":"outward","serial":serial,"slot":serial%COUNT,"origin":origin(s),"velocity":[cos(angle)*speed/float(s.hazards.layoutAspect),sin(angle)*speed],"startedAtMs":started,"radius":RADIUS}
	ball.expiresAtMs=expiry(ball)
	return ball
static func initialize(s:Dictionary)->void:
	s.hazards.bottles=[]
	for i in COUNT:s.hazards.bottles.append(spawn(s,i,s.timing.nowMs+i*STAGGER_MS))
static func refresh(s:Dictionary,at:int)->void:
	for slot in s.hazards.bottles.size():
		var ball:Dictionary=s.hazards.bottles[slot]
		while ball.expiresAtMs<=at:
			ball=spawn(s,int(ball.serial)+COUNT,int(ball.expiresAtMs)+RESPAWN_MS)
		s.hazards.bottles[slot]=ball
static func refresh_origin(s:Dictionary)->void:
	for ball in s.hazards.bottles:
		if ball.startedAtMs<s.timing.nowMs:continue
		ball.origin=origin(s);ball.expiresAtMs=expiry(ball)
static func visible(ball:Dictionary,at:int)->bool:
	return at>=int(ball.startedAtMs) and at<int(ball.expiresAtMs)
static func position(ball:Dictionary,at:int)->Vector2:
	var dt:int=maxi(0,at-int(ball.startedAtMs))
	return Vector2(ball.origin[0]+ball.velocity[0]*dt,ball.origin[1]+ball.velocity[1]*dt)
static func integer(v:Variant)->bool:
	return (v is int or v is float) and is_finite(float(v)) and floor(float(v))==float(v) and absf(v)<=9007199254740991.0
static func valid(ball:Dictionary,s:Dictionary)->bool:
	if not ball.has_all(["mode","serial","slot","expiresAtMs"]):return false
	if ball.mode!="outward" or not integer(ball.serial) or ball.serial<0 or not integer(ball.slot) or ball.slot<0 or ball.slot>=COUNT or int(ball.serial)%COUNT!=ball.slot or ball.id!="outward-"+str(int(ball.serial)):return false
	if not integer(ball.startedAtMs) or ball.startedAtMs<s.timing.phaseStartMs or ball.startedAtMs>s.timing.nowMs+(COUNT-1)*STAGGER_MS:return false
	if not integer(ball.expiresAtMs) or ball.expiresAtMs<=s.timing.nowMs or ball.expiresAtMs<=ball.startedAtMs:return false
	if absf(float(ball.velocity[0]))+absf(float(ball.velocity[1]))<.000001:return false
	return ball.expiresAtMs==expiry(ball)
