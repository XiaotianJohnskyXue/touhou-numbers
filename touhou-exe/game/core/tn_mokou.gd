extends RefCounted
const G=preload("tn_p28_geometry.gd")
const TRAIL_RADIUS=.04
const C=preload("tn_content.gd")
const M=preload("tn_math.gd")
const J=preload("tn_p13_hazards.gd")
const KINDS=["phoenixBirds","honestLaser","fujiVolcano"]
static func active(s:Dictionary)->bool:return s.battle.mechanics.any(func(x:String)->bool:return x in KINDS)
static func marks_active(s:Dictionary)->bool:return "sisyphusMarks" in s.battle.mechanics
static func mode(s:Dictionary)->String:return "phoenix" if "phoenixBirds" in s.battle.mechanics else "laser" if "honestLaser" in s.battle.mechanics else "volcano"
static func ms(seconds:float)->int:return int(round(seconds/.00018))
static func hazard_period(s:Dictionary)->int:
 var index:int=["easy","normal","hard","lunatic"].find(s.difficulty)
 return int(round(ms([5.2,4.6,4.0,3.5][index])/3.0)) if mode(s)=="laser" else ms([5.2,4.6,4.0,3.5][index])
static func laser_direction(s:Dictionary,serial:int)->int:
 var v:int=(int(s.seed)+serial*747796405)&0xffffffff;v=((v^(v>>16))*2246822519)&0xffffffff
 return 1 if (v^(v>>13))%2==0 else -1

static func initialize(s:Dictionary)->void:
 s.erase("mokouHazards");s.erase("sisyphusMarks")
 if active(s):s.mokouHazards={"nextAtMs":s.timing.nowMs+ms(.8),"serial":0,"birds":[],"lasers":[],"suppressedUntilMs":s.timing.nowMs,"dragSource":"","dragOp":""}
 if marks_active(s):
  s.sisyphusMarks={}
  for u:Dictionary in s.battle.playerUnits:
   for h:Dictionary in u.hands:s.sisyphusMarks[h.id]={"mokou":0,"flandre":0}
static func balanced(s:Dictionary,id:String)->bool:
 var row:Dictionary=s.get("sisyphusMarks",{}).get(id,{"mokou":0,"flandre":0})
 return row.mokou==row.flandre
static func illusion(s:Dictionary,id:String)->Dictionary:
 if not s.get("sisyphusMarks",{}).has(id):return {}
 var row:Dictionary=s.sisyphusMarks[id]
 return {"marks":row.duplicate(),"illusion":row.mokou!=row.flandre,"displayValue":99 if row.mokou>row.flandre else 0}
static func mark_character(s:Dictionary,action:Dictionary)->String:
 if not marks_active(s):return ""
 var source:Variant=M.find_hand(s.battle,action.get("source"));var target:Variant=M.find_hand(s.battle,action.get("target"))
 if source==null or target==null or source.owner!="enemy" or target.owner!="player":return ""
 return "flandre" if source.unit.character=="flandre" else "mokou" if source.unit.character=="mokou" else ""
static func add_mark(s:Dictionary,action:Dictionary)->void:
 var character:String=mark_character(s,action)
 if not character.is_empty():s.sisyphusMarks[action.target][character]+=1
static func will_balance(s:Dictionary,action:Dictionary)->bool:
 var row:Dictionary=s.get("sisyphusMarks",{}).get(action.target,{"mokou":0,"flandre":0}).duplicate()
 var who:String=mark_character(s,action)
 if not who.is_empty():row[who]+=1
 return row.mokou==row.flandre
static func operator_position(op:String,now_ms:float,phase_start_ms:float)->Vector2:
 var index:int=["add","sub","mul","div"].find(op)
 var angle:float=-PI/2+index*TAU/4+(now_ms-phase_start_ms)/ms(20)*TAU
 return Vector2(.5,.575)+Vector2(cos(angle)*.21,sin(angle)*.21+G.lower_bulge(angle,.04))
static func volcano_points()->PackedVector2Array:return PackedVector2Array([Vector2(.5,.45),Vector2(.65,.70),Vector2(.35,.70)])
static func bird_points(row:Dictionary,now_ms:float,aspect:float=16.0/9.0)->PackedVector2Array:
 var origin:Vector2=Vector2(row.origin[0],row.origin[1])+Vector2(row.velocity[0],row.velocity[1])*(now_ms-row.startedAtMs)
 var out:PackedVector2Array=[]
 for p:Vector2 in [Vector2(0,-.018),Vector2(-.085,.025),Vector2(-.04,.03),Vector2(-.018,.017),Vector2(0,.065),Vector2(.018,.017),Vector2(.04,.03),Vector2(.085,.025)]:
  var rotated:Vector2=(p*2.5).rotated(float(row.angle));rotated.x/=aspect;out.append(origin+rotated)
 return out
static func laser_x(row:Dictionary,now_ms:float)->float:
 return lerpf(-.08,1.08,clampf((now_ms-row.startedAtMs)/float(row.expiresAtMs-row.startedAtMs),0,1)) if row.direction==1 else lerpf(1.08,-.08,clampf((now_ms-row.startedAtMs)/float(row.expiresAtMs-row.startedAtMs),0,1))
static func point_at(h:Dictionary,at:int)->Vector2:
 if h.has("motion"):
  var m:Dictionary=h.motion
  return Vector2(m.from[0],m.from[1]).lerp(Vector2(m.to[0],m.to[1]),clampf(float(at-m.fromMs)/maxi(1,m.toMs-m.fromMs),0,1))
 return Vector2(h.pointer.x,h.pointer.y) if h.pointer!=null else Vector2(.5,.84)
static func polygon_contact(a:Vector2,b:Vector2,polygon:PackedVector2Array)->float:
 if Geometry2D.is_point_in_polygon(a,polygon):return 0.0
 var best:float=INF;var length:float=a.distance_to(b)
 for i:int in polygon.size():
  var contact:Variant=Geometry2D.segment_intersects_segment(a,b,polygon[i],polygon[(i+1)%polygon.size()])
  if contact!=null:best=minf(best,a.distance_to(contact)/maxf(length,.0000001))
 return best if best<INF else 1.0 if Geometry2D.is_point_in_polygon(b,polygon) else -1.0
static func segment_polygon(a:Vector2,b:Vector2,polygon:PackedVector2Array)->bool:
 if Geometry2D.is_point_in_polygon(a,polygon) or Geometry2D.is_point_in_polygon(b,polygon):return true
 for i:int in polygon.size():
  if Geometry2D.segment_intersects_segment(a,b,polygon[i],polygon[(i+1)%polygon.size()])!=null:return true
 return false
static func fan_overlaps(anchor:Vector2,a:Vector2,b:Vector2)->bool:
 var polygon:PackedVector2Array=volcano_points()
 if segment_polygon(anchor,a,polygon) or segment_polygon(anchor,b,polygon) or segment_polygon(a,b,polygon):return true
 if absf((a-anchor).cross(b-anchor))<.00000001:return false
 var fan:PackedVector2Array=PackedVector2Array([anchor,a,b])
 for p:Vector2 in polygon:
  if Geometry2D.is_point_in_polygon(p,fan):return true
 return false
static func moving_trace_contact(s:Dictionary,a:Vector2,b:Vector2,at:int)->float:
 var m:Dictionary=s.mokouHazards;var layout:Dictionary=s.cursorHazards.layout
 if not layout.has(m.dragSource):return -1
 var anchor:Vector2=G.hand_position(m.dragSource,layout,at,s.timing.phaseStartMs,s.cursorHazards.layoutAspect) if m.dragOp.is_empty() else operator_position(m.dragOp,at,s.timing.phaseStartMs)
 if not fan_overlaps(anchor,a,b):return -1
 var lo:float=0;var hi:float=1
 for i:int in 12:
  var mid:float=(lo+hi)*.5
  if fan_overlaps(anchor,a,a.lerp(b,mid)):hi=mid
  else:lo=mid
 return hi
static func trace_blocked(s:Dictionary,source:String,op:String,target:Vector2,at:int)->bool:
 if not "fujiVolcano" in s.battle.mechanics:return false
 var h:Dictionary=s.cursorHazards
 if not h.layout.has(source):return false
 var a:Vector2=G.hand_position(source,h.layout,at,s.timing.phaseStartMs,h.layoutAspect);var polygon:PackedVector2Array=volcano_points()
 if op.is_empty():return segment_polygon(a,target,polygon)
 var gate:Vector2=operator_position(op,at,s.timing.phaseStartMs)
 return segment_polygon(a,gate,polygon) or segment_polygon(gate,target,polygon)
static func action_blocked(s:Dictionary,action:Dictionary)->bool:
 if not active(s) or mode(s)!="volcano" or not s.cursorHazards.layout.has(action.target):return false
 var p:Array=s.cursorHazards.layout[action.target]
 return trace_blocked(s,action.source,action.op,G.hand_position(action.target,s.cursorHazards.layout,s.timing.nowMs,s.timing.phaseStartMs,s.cursorHazards.layoutAspect),s.timing.nowMs)
static func spawn_until(s:Dictionary,to_ms:int)->void:
 var h:Dictionary=s.mokouHazards;var difficulty:int=["easy","normal","hard","lunatic"].find(s.difficulty)
 var period:int=hazard_period(s);var duration:int=ms([5.2,4.7,4.2,3.8][difficulty])
 if mode(s)=="volcano":return
 while h.nextAtMs<=to_ms:
  var at:int=h.nextAtMs;h.nextAtMs+=period;h.serial+=1
  if at<h.suppressedUntilMs:continue
  var target:Vector2=point_at(s.cursorHazards,at)
  if mode(s)=="phoenix":
   var origin:Vector2=Vector2(.5,.12);var offset:Vector2=target-origin;offset.x*=s.cursorHazards.layoutAspect
   if offset.length_squared()<.00001:offset=Vector2.DOWN
   var direction:Vector2=offset.normalized();var speed:float=[.26,.30,.35,.40][difficulty]/ms(1)
   h.birds.append({"id":"phoenix-"+str(h.serial),"origin":[origin.x,origin.y],"velocity":[direction.x*speed/s.cursorHazards.layoutAspect,direction.y*speed],"angle":direction.angle()+PI/2,"bornAspect":s.cursorHazards.layoutAspect,"startedAtMs":at,"expiresAtMs":at+ms(6)})
  else:
   var direction:int=laser_direction(s,h.serial);var target_x:float=clampf(target.x,.2,.8)
   var fraction:float=(target_x+.08)/1.16 if direction==1 else (1.08-target_x)/1.16
   h.lasers.append({"id":"honest-"+str(h.serial),"direction":direction,"startedAtMs":at,"expiresAtMs":at+duration,"armedAtMs":at+int(round(duration*fraction)),"targetX":target_x,"width":.018})
static func sweep(s:Dictionary,from_ms:int,to_ms:int)->Array:
 if not active(s):return []
 spawn_until(s,to_ms)
 var h:Dictionary=s.cursorHazards;var m:Dictionary=s.mokouHazards;var hit_at:int=-1;var hit_id:String="";var trail_hit:bool=false
 if h.pointer!=null and (mode(s)=="volcano" or to_ms>=h.invulnerableUntilMs):
  var begin:int=from_ms if h.hits==0 or mode(s)=="volcano" else maxi(from_ms,h.invulnerableUntilMs)
  if mode(s)=="volcano":
   if h.dragging:
    var a:int=begin
    while a<=to_ms:
     var b:int=mini(to_ms,a+278)
     var contact:float=polygon_contact(point_at(h,a),point_at(h,b),volcano_points())
     var fan:float=moving_trace_contact(s,point_at(h,a),point_at(h,b),int((a+b)/2))
     if fan>=0:contact=fan if contact<0 else minf(contact,fan)
     if trace_blocked(s,m.dragSource,m.dragOp,point_at(h,a),a):hit_at=a
     elif contact>=0:hit_at=a+int(ceil((b-a)*contact))
     elif trace_blocked(s,m.dragSource,m.dragOp,point_at(h,b),b) or moving_line_blocked(s,a,b):hit_at=b
     if hit_at>=0:hit_id="fuji";break
     if b==to_ms:break
     a=b
  else:
   for row:Dictionary in m.birds:
    var a:int=maxi(begin,row.startedAtMs);var b:int=mini(to_ms,row.expiresAtMs-1)
    if b<a:continue
    # Translate the relative pointer path into the bird's fixed pose at a.
    var start:Vector2=point_at(h,a);var finish:Vector2=point_at(h,b)-Vector2(row.velocity[0],row.velocity[1])*(b-a)
    var contact:float=polygon_contact(start,finish,bird_points(row,a,h.layoutAspect))
    if contact>=0:
     var candidate:int=a+int(ceil((b-a)*contact))
     if hit_at<0 or candidate<hit_at:hit_at=candidate;hit_id=row.id
   for row:Dictionary in m.lasers:
    var a:int=maxi(maxi(begin,row.startedAtMs),row.armedAtMs);var b:int=mini(to_ms,row.expiresAtMs-1)
    if b<a:continue
    var x0:float=point_at(h,a).x-laser_x(row,a);var x1:float=point_at(h,b).x-laser_x(row,b)
    var radius:float=row.width*.5+.003
    if minf(x0,x1)<=radius and maxf(x0,x1)>=-radius:
     var ratio:float=0.0 if absf(x0)<=radius else clampf(((radius if x0>0 else -radius)-x0)/(x1-x0),0,1)
     var candidate:int=a+int(ceil((b-a)*ratio))
     if hit_at<0 or candidate<hit_at:hit_at=candidate;hit_id=row.id
 if hit_at<0 and mode(s)=="phoenix" and h.pointer!=null and h.dragging and h.layout.has(m.dragSource):
  var a:int=from_ms
  while a<=to_ms:
   var b:int=mini(to_ms,a+111)
   if trails_blocked(s,a,b):hit_at=b;hit_id="phoenix-trail";trail_hit=true;break
   if b==to_ms:break
   a=b
 m.birds=m.birds.filter(func(row:Dictionary)->bool:return row.expiresAtMs>to_ms)
 m.lasers=m.lasers.filter(func(row:Dictionary)->bool:return row.expiresAtMs>to_ms)
 if hit_at<0:return []
 hit_at=maxi(hit_at,s.timing.phaseStartMs)
 h.hits+=1;h.dragging=false;h.blockedDragToken=h.dragToken;h.invulnerableUntilMs=hit_at+5556
 var burn:bool=mode(s)!="volcano" and not trail_hit
 if burn:h.blockedUntilMs=hit_at+(8333 if mode(s)=="laser" else 16667)
 var point:Vector2=point_at(h,hit_at)
 return [{"kind":"cursorBulletHit","label":("激光命中 · 未封存数字归0，1.5秒无法连线" if mode(s)=="laser" else "烈焰命中 · 未封存数字归0，3秒无法连线") if burn else "连线碰到火焰尾迹 · 火焰烧断连线" if trail_hit else "连线穿入富士山 · 火焰烧断连线","effect":"mokou-burn" if burn else "burn-drag","bulletId":hit_id,"position":[point.x,point.y],"collisionAtMs":hit_at,"dragToken":h.dragToken,"invulnerableUntilMs":h.invulnerableUntilMs,"blockedUntilMs":h.blockedUntilMs}]
static func status(s:Dictionary)->Dictionary:
 if not active(s):return {}
 var m:Dictionary=s.mokouHazards;var at:int=s.timing.nowMs
 return {"mokouHazards":{"active":true,"mode":mode(s),"nowMs":at,"phaseStartMs":s.timing.phaseStartMs,"blockedUntilMs":s.cursorHazards.blockedUntilMs,"birds":m.birds.duplicate(true),"trails":m.birds.duplicate(true),"trailRadius":TRAIL_RADIUS,"handOrbit":mode(s)=="volcano","lasers":m.lasers.duplicate(true),"volcano":[[.5,.45],[.65,.70],[.35,.70]],"operatorOrbit":mode(s)=="volcano"},"cursorBullets":{"active":true,"mode":"break-drag","phaseId":s.phaseId,"phaseStartMs":s.timing.phaseStartMs,"nowMs":at,"blockedUntilMs":s.cursorHazards.blockedUntilMs,"bullets":[],"ribbons":[]}}
static func bomb(s:Dictionary)->void:
 if not active(s):return
 s.mokouHazards.birds=[];s.mokouHazards.lasers=[];s.mokouHazards.suppressedUntilMs=s.timing.nowMs+ms(2)
 s.cursorHazards.blockedUntilMs=s.timing.nowMs
static func valid(s:Dictionary)->bool:
 if marks_active(s):
  if not s.get("sisyphusMarks") is Dictionary or s.sisyphusMarks.size()!=2:return false
  var total:int=0
  for hand:Dictionary in s.battle.playerUnits[0].hands:
   var mark:Variant=s.sisyphusMarks.get(hand.id)
   if not mark is Dictionary or mark.size()!=2:return false
   for key:String in ["mokou","flandre"]:
    if not J.integer(mark.get(key)) or mark[key]<0 or mark[key]>s.battle.playerOperations:return false
    total+=mark[key]
  if total>s.battle.playerOperations:return false
 elif s.has("sisyphusMarks"):return false
 if not active(s):return not s.has("mokouHazards")
 var m:Variant=s.get("mokouHazards")
 if not m is Dictionary or not m.has_all(["nextAtMs","serial","birds","lasers","suppressedUntilMs","dragSource","dragOp"]):return false
 if not J.integer(m.nextAtMs) or not J.integer(m.serial) or m.serial<0 or not J.integer(m.suppressedUntilMs) or not m.dragSource is String or not m.dragOp is String or m.dragOp not in ["","add","sub","mul","div"]:return false
 if not m.birds is Array or not m.lasers is Array or m.birds.size()>4 or m.lasers.size()>6:return false
 var difficulty:int=["easy","normal","hard","lunatic"].find(s.difficulty)
 var period:int=hazard_period(s);var duration:int=ms([5.2,4.7,4.2,3.8][difficulty])
 if m.nextAtMs!=s.timing.phaseStartMs+ms(.8)+m.serial*period or m.suppressedUntilMs<s.timing.phaseStartMs or m.suppressedUntilMs>s.timing.nowMs+ms(2):return false
 if mode(s)=="volcano" and (m.serial!=0 or not m.birds.is_empty() or not m.lasers.is_empty()):return false
 if mode(s)=="phoenix" and not m.lasers.is_empty() or mode(s)=="laser" and not m.birds.is_empty():return false
 var ids:Array=[]
 for row:Variant in m.birds+m.lasers:
  if not row is Dictionary or not row.get("id") is String or not J.integer(row.get("startedAtMs")) or not J.integer(row.get("expiresAtMs")) or row.startedAtMs< s.timing.phaseStartMs or row.startedAtMs>s.timing.nowMs or row.expiresAtMs<=row.startedAtMs:return false
  if row.id in ids:return false
  ids.append(row.id)
  var serial:int=int((row.startedAtMs-s.timing.phaseStartMs-ms(.8))/period)+1
  if row.startedAtMs!=s.timing.phaseStartMs+ms(.8)+(serial-1)*period or serial<1 or serial>m.serial or row.id!=("phoenix-" if mode(s)=="phoenix" else "honest-")+str(serial):return false
 for row:Dictionary in m.birds:
  if not row.get("origin") is Array or row.origin.size()!=2 or not row.get("velocity") is Array or row.velocity.size()!=2 or not (row.get("angle") is float or row.get("angle") is int):return false
  if not J.coordinate(row.origin[0]) or not J.coordinate(row.origin[1]) or absf(row.origin[0]-.5)>.0000001 or absf(row.origin[1]-.12)>.0000001 or row.expiresAtMs!=row.startedAtMs+ms(6):return false
  for n:Variant in row.origin+row.velocity+[row.angle]:
   if not (n is float or n is int) or not is_finite(float(n)):return false
  if not (row.get("bornAspect") is float or row.get("bornAspect") is int) or row.bornAspect<.5 or row.bornAspect>4:return false
  var velocity:Vector2=Vector2(row.velocity[0]*row.bornAspect,row.velocity[1])
  if absf(velocity.length()-[.26,.30,.35,.40][difficulty]/ms(1))>.00000001:return false
  if absf(wrapf(row.angle-velocity.angle()-PI/2,-PI,PI))>.00001:return false
 for row:Dictionary in m.lasers:
  if row.get("direction")!=laser_direction(s,int((row.startedAtMs-s.timing.phaseStartMs-ms(.8))/period)+1) or not J.integer(row.get("armedAtMs")) or row.armedAtMs<row.startedAtMs or row.armedAtMs>row.expiresAtMs or row.get("width")!=.018 or not J.coordinate(row.get("targetX")):return false
  if row.targetX<.2 or row.targetX>.8 or row.expiresAtMs!=row.startedAtMs+duration:return false
  var fraction:float=(row.targetX+.08)/1.16 if row.direction==1 else (1.08-row.targetX)/1.16
  if row.armedAtMs!=row.startedAtMs+int(round(duration*fraction)):return false
 return true

static func trail_points(row:Dictionary,now_ms:float,_aspect:float=16.0/9.0)->PackedVector2Array:
 var origin:Vector2=Vector2(row.origin[0],row.origin[1])
 return PackedVector2Array([origin,origin+Vector2(row.velocity[0],row.velocity[1])*maxf(0,now_ms-row.startedAtMs)])
static func segment_distance(a:Vector2,b:Vector2,c:Vector2,d:Vector2)->float:
 if Geometry2D.segment_intersects_segment(a,b,c,d)!=null:return 0
 return minf(minf(a.distance_to(Geometry2D.get_closest_point_to_segment(a,c,d)),b.distance_to(Geometry2D.get_closest_point_to_segment(b,c,d))),minf(c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b)),d.distance_to(Geometry2D.get_closest_point_to_segment(d,a,b))))
static func trails_blocked(s:Dictionary,a:int,b:int)->bool:
 var h:Dictionary=s.cursorHazards;var m:Dictionary=s.mokouHazards;var source:Vector2=Vector2(h.layout[m.dragSource][0],h.layout[m.dragSource][1]);var gates:Array=[source]
 if not m.dragOp.is_empty() and h.layout.has("op-"+m.dragOp):gates.append(Vector2(h.layout["op-"+m.dragOp][0],h.layout["op-"+m.dragOp][1]))
 gates.append(point_at(h,b))
 for row:Dictionary in m.birds:
  if row.startedAtMs>b or row.expiresAtMs<a:continue
  var trail:PackedVector2Array=trail_points(row,mini(b,row.expiresAtMs),h.layoutAspect)
  var p:Vector2=J.scaled(trail[0],h.layoutAspect);var q:Vector2=J.scaled(trail[1],h.layoutAspect)
  for i:int in range(1,gates.size()):
   if segment_distance(J.scaled(gates[i-1],h.layoutAspect),J.scaled(gates[i],h.layoutAspect),p,q)<=TRAIL_RADIUS:return true
  var anchor:Vector2=J.scaled(gates[gates.size()-2],h.layoutAspect);var before:Vector2=J.scaled(point_at(h,a),h.layoutAspect);var after:Vector2=J.scaled(point_at(h,b),h.layoutAspect)
  if segment_distance(before,after,p,q)<=TRAIL_RADIUS or segment_distance(anchor,before,p,q)<=TRAIL_RADIUS:return true
  var fan:PackedVector2Array=PackedVector2Array([anchor,before,after])
  if absf((before-anchor).cross(after-anchor))>.0000001 and (Geometry2D.is_point_in_polygon(p,fan) or Geometry2D.is_point_in_polygon(q,fan)):return true
 return false
static func moving_line_blocked(s:Dictionary,a:int,b:int)->bool:
 var h:Dictionary=s.cursorHazards;var m:Dictionary=s.mokouHazards
 if not h.layout.has(m.dragSource):return false
 var source_a:Vector2=G.hand_position(m.dragSource,h.layout,a,s.timing.phaseStartMs,h.layoutAspect);var source_b:Vector2=G.hand_position(m.dragSource,h.layout,b,s.timing.phaseStartMs,h.layoutAspect)
 var gate_a:Vector2=point_at(h,a) if m.dragOp.is_empty() else operator_position(m.dragOp,a,s.timing.phaseStartMs)
 var gate_b:Vector2=point_at(h,b) if m.dragOp.is_empty() else operator_position(m.dragOp,b,s.timing.phaseStartMs)
 var patches:Array=[PackedVector2Array([source_a,gate_a,gate_b]),PackedVector2Array([source_a,gate_b,source_b])]
 if not m.dragOp.is_empty():patches.append(PackedVector2Array([gate_a,point_at(h,a),point_at(h,b)]));patches.append(PackedVector2Array([gate_a,point_at(h,b),gate_b]))
 for triangle:PackedVector2Array in patches:
  for i:int in 3:
   if segment_polygon(triangle[i],triangle[(i+1)%3],volcano_points()):return true
  if absf((triangle[1]-triangle[0]).cross(triangle[2]-triangle[0]))>.0000001:
   for vertex:Vector2 in volcano_points():
    if Geometry2D.is_point_in_polygon(vertex,triangle):return true
 return false
