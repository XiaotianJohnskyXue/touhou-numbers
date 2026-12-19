extends RefCounted
## Fixed analytic formations; cache only geometry, never pointer/history/save state.
const FC=preload("tn_fate_coins.gd")
const MK=preload("tn_mokou.gd")
const V=preload("tn_p23_content.gd")
const J=preload("tn_p13_hazards.gd")
const MAX_BULLETS=240
const IMMUNITY_MS=5556
const ALONE_LOCK_MS=8333
const LOOK_AHEAD_MS=1000
const MAX_CACHED_GROUPS=256
const CONVERGE_MS=27778
const MAZE_EMIT_MS=278
const BASE_SPEED=.92/27778.0
const HORIZONTAL_SPEED=.96/27778.0
const ALONE_COUNTS=[24,36,48,64]
const ALONE_INTERVALS=[30000,24445,21112,17778]
const ALONE_SPEEDS=[.35,.5,.7,.85]
const PATTERNS=["plum","diamond","grid","peach"]
const COLORS=["red","blue","green","yellow"]
static var _groups:Dictionary={}
static var _group_order:Array=[]
static var _builds:int=0
static func active(s:Dictionary)->bool:return FC.active(s) or MK.active(s) or "lonelyBullets" in s.battle.mechanics or "mazeBullets" in s.battle.mechanics
static func mode(s:Dictionary)->String:return "life" if "lonelyBullets" in s.battle.mechanics else "break-drag"
static func initialize(s:Dictionary)->void:
 s.erase("cursorHazards")
 if active(s):s.cursorHazards={"layout":{},"layoutAspect":16.0/9.0,"pointer":null,"dragging":false,"dragToken":0,"invulnerableUntilMs":s.timing.nowMs,"hits":0,"blockedDragToken":-1,"blockedUntilMs":s.timing.nowMs}
static func position_at(row:Dictionary,now_ms:float)->Vector2:
 var dt:float=maxf(0,now_ms-float(row.startedAtMs))
 return Vector2(row.origin[0]+row.velocity[0]*dt,row.origin[1]+row.velocity[1]*dt)
static func trajectory_key(s:Dictionary)->String:
 return "p29:%s:%d:%s:%.9f:%s"%[s.phaseId,s.timing.phaseStartMs,s.difficulty,s.cursorHazards.layoutAspect,mode(s)]
static func cycle_status(s:Dictionary,at:int)->Dictionary:
 if mode(s)=="life":
  var difficulty:int=["easy","normal","hard","lunatic"].find(s.difficulty)
  var wave:int=maxi(0,int((at-s.timing.phaseStartMs)/ALONE_INTERVALS[difficulty]))
  return {"cycle":wave,"pattern":PATTERNS[wave%4],"rotating":false,"direction":0,"restRemainingMs":0}
 var now:int=at-s.timing.phaseStartMs;var warning:int=maze_warning(s.difficulty);var spin:int=int(V.MAZE_TIMING[s.difficulty][0]/2)
 var cycle:int=maxi(0,int((now-warning)/spin))
 return {"cycle":cycle,"rotating":now>=warning,"direction":1 if cycle%2==0 else -1,"restRemainingMs":0,"warningRemainingMs":maxi(0,warning-now)}
static func maze_warning(difficulty:String)->int:return int(round({"easy":1.8,"normal":1.5,"hard":1.3,"lunatic":1.1}[difficulty]/.00018))
static func maze_rays(difficulty:String)->int:return ["easy","normal","hard","lunatic"].find(difficulty)+1

static func _row(id:String,origin:Vector2,velocity:Vector2,start:int,end:int,radius:float,shape:String,color:String)->Dictionary:
 return {"id":id,"origin":[origin.x,origin.y],"velocity":[velocity.x,velocity.y],"startedAtMs":start,"expiresAtMs":end,"radius":radius,"shape":shape,"color":color}
static func _remember(key:String,rows:Array)->Array:
 _builds+=1
 if _groups.size()>=MAX_CACHED_GROUPS:_groups.erase(_group_order.pop_front())
 _groups[key]=rows;_group_order.append(key)
 return rows
static func debug_cache()->Dictionary:return {"groups":_groups.size(),"builds":_builds,"limit":MAX_CACHED_GROUPS}
static func _pattern_offset(pattern:int,index:int,count:int)->Vector2:
 var angle:float=TAU*float(index)/count
 if pattern==0:
  var radius:float=.15+.045*cos(5*angle)
  return Vector2(cos(angle),sin(angle))*radius
 if pattern==1:
  var corners:Array=[Vector2(0,-.20),Vector2(.20,0),Vector2(0,.20),Vector2(-.20,0)]
  var side:float=float(index)*4/count;var edge:int=int(side)
  return corners[edge%4].lerp(corners[(edge+1)%4],side-edge)
 if pattern==2:return Vector2.ZERO # Green is built as four crossing bars, not a point grid.
 var radius:float=.09+.11*pow(absf(cos(2.5*angle)),.6)
 return Vector2(cos(angle),sin(angle))*radius
static func formation_descriptor(s:Dictionary,wave:int)->Dictionary:
 var d:int=["easy","normal","hard","lunatic"].find(s.difficulty);var born:int=s.timing.phaseStartMs+wave*int(ALONE_INTERVALS[d]);var center_ms:int=int(ceil(CONVERGE_MS/ALONE_SPEEDS[d]))
 return {"id":"formation-"+str(wave),"wave":wave,"patternIndex":wave%4,"count":ALONE_COUNTS[d],"startedAtMs":born,"expiresAtMs":born+2*center_ms,"toCenterMs":center_ms,"color":COLORS[wave%4],"radius":.012 if d<2 else .014,"aspect":s.cursorHazards.layoutAspect}
static func formation_trajectories(f:Dictionary)->Array:
 var count:int=f.count;var pattern:int=f.patternIndex;var born:int=f.startedAtMs;var to_center:int=f.toCenterMs
 var center:Vector2=Vector2(.5,.5);var offsets:Array=[];var scale:float=1.0
 if pattern!=2:
  var minimum_extent:float=INF
  for index:int in count:
   var offset:Vector2=_pattern_offset(pattern,index,count);offsets.append(offset)
   minimum_extent=minf(minimum_extent,maxf(absf(offset.x),absf(offset.y)))
  # Uniformly enlarge the entire outline: every source starts beyond one screen edge.
  scale=.56/maxf(minimum_extent,.000001)
 var out:Array=[]
 for index:int in count:
  var origin:Vector2;var velocity:Vector2
  if pattern==2:
   # Opposite bars have equal dot counts: left/right columns and top/bottom rows.
   var group:int=index%4;var serial:int=int(index/4)
   var group_count:int=int((count+3-group)/4)
   var across:float=.08+.84*float(serial)/maxi(1,group_count-1)
   match group:
    0:origin=Vector2(-.06,across);velocity=Vector2(.56/to_center,0)
    1:origin=Vector2(1.06,across);velocity=Vector2(-.56/to_center,0)
    2:origin=Vector2(across,-.06);velocity=Vector2(0,.56/to_center)
    _:origin=Vector2(across,1.06);velocity=Vector2(0,-.56/to_center)
  else:
   origin=center+offsets[index]*scale
   velocity=(center-origin)/float(to_center)
  var row:Dictionary=_row("formation-%d-%d"%[f.wave,index],origin,velocity,born,born+2*to_center,float(f.radius),"circle",COLORS[pattern])
  row.pattern=PATTERNS[pattern];row.wave=f.wave
  row.patternMotion="crossbars" if pattern==2 else "converge"
  row.convergeAtMs=born+to_center
  out.append(row)
 return out
static func _alone_group(s:Dictionary,wave:int,key:String)->Array:
 var cache_key:String=key+":wave:"+str(wave)
 if _groups.has(cache_key):return _groups[cache_key]
 return _remember(cache_key,formation_trajectories(formation_descriptor(s,wave)))
static func formations(s:Dictionary,from_ms:int,to_ms:int)->Array:
 var d:int=["easy","normal","hard","lunatic"].find(s.difficulty);var interval:int=ALONE_INTERVALS[d];var lifetime:int=2*int(ceil(CONVERGE_MS/ALONE_SPEEDS[d]));var out:Array=[]
 var first:int=maxi(0,int((from_ms-s.timing.phaseStartMs-lifetime)/interval));var last:int=maxi(0,int((to_ms-s.timing.phaseStartMs)/interval))
 for wave:int in range(first,last+1):
  var f:Dictionary=formation_descriptor(s,wave)
  if f.expiresAtMs>from_ms and f.startedAtMs<=to_ms:out.append(f)
 return out
static func _maze_group(s:Dictionary,cycle:int,serial:int,key:String)->Array:
 var cache_key:String=key+":maze:%d:%d"%[cycle,serial]
 if _groups.has(cache_key):return _groups[cache_key]
 var times:Array=V.MAZE_TIMING[s.difficulty];var spin:int=times[0]
 var begin:int=s.timing.phaseStartMs+cycle*(spin+int(times[1]));var born:int=begin+serial*MAZE_EMIT_MS
 var end:int=mini(begin+spin,born+10000)
 var angle:float=(1 if cycle%2==0 else -1)*TAU*2.5*float(born-begin)/spin
 var out:Array=[]
 for ray:int in 4:
  var a:float=angle+ray*TAU/4
  out.append(_row("maze-%d-%d-%d"%[cycle,serial,ray],Vector2(.5,.43),Vector2(cos(a)/s.cursorHazards.layoutAspect,sin(a))*.00006,born,end,.011,"rice","red" if cycle%2==0 else "blue"))
 return _remember(cache_key,out)
static func trajectories(s:Dictionary,from_ms:int,to_ms:int)->Array:
 var out:Array=[];var start:int=s.timing.phaseStartMs;var key:String=trajectory_key(s)
 if mode(s)=="life":
  var difficulty:int=["easy","normal","hard","lunatic"].find(s.difficulty)
  var interval:int=ALONE_INTERVALS[difficulty]
  var maximum_lifetime:int=2*int(ceil(CONVERGE_MS/ALONE_SPEEDS[difficulty]))
  var first:int=maxi(0,int((from_ms-start-maximum_lifetime)/interval))
  var last:int=maxi(0,int((to_ms-start)/interval))
  for wave:int in range(first,last+1):
   var rows:Array=_alone_group(s,wave,key)
   if rows[0].expiresAtMs>from_ms and rows[0].startedAtMs<=to_ms:out.append_array(rows)
 return out
static func status(s:Dictionary)->Dictionary:
 if FC.active(s):return FC.status(s)
 if MK.active(s):return MK.status(s)
 if not active(s):return {}
 var at:int=s.timing.nowMs;var rows:Array=[]
 for cached:Dictionary in ([] if mode(s)=="life" else trajectories(s,at,at+LOOK_AHEAD_MS)):
  var row:Dictionary=cached.duplicate(true);var point:Vector2=position_at(row,at)
  row.position=[point.x,point.y];rows.append(row)
 var result:Dictionary={"active":true,"mode":mode(s),"nowMs":at,"phaseStartMs":s.timing.phaseStartMs,"lookAheadMs":LOOK_AHEAD_MS,"trajectoryKey":trajectory_key(s),"bullets":rows,"invulnerableUntilMs":s.cursorHazards.invulnerableUntilMs,"hits":s.cursorHazards.hits,"blockedUntilMs":s.cursorHazards.get("blockedUntilMs",0),"ribbons":ribbons(s,at,at+LOOK_AHEAD_MS) if mode(s)=="break-drag" else []}
 if mode(s)=="life":result.formations=formations(s,at,at+LOOK_AHEAD_MS)
 result.merge(cycle_status(s,at),true)
 return {"cursorBullets":result}
static func cursor_at(h:Dictionary,at:int)->Vector2:
 if h.has("motion"):
  var m:Dictionary=h.motion;var t:float=clampf(float(at-m.fromMs)/maxi(1,m.toMs-m.fromMs),0,1)
  return Vector2(m.from[0],m.from[1]).lerp(Vector2(m.to[0],m.to[1]),t)
 return Vector2(h.pointer.x,h.pointer.y)
static func first_contact(a:Vector2,b:Vector2,radius:float)->float:
 var c:float=a.length_squared()-radius*radius
 if c<=0:return 0.0
 var delta:Vector2=b-a;var aa:float=delta.length_squared()
 if aa<.000000000001:return -1.0
 var bb:float=2*a.dot(delta);var discriminant:float=bb*bb-4*aa*c
 if discriminant<0:return -1.0
 var t:float=(-bb-sqrt(discriminant))/(2*aa)
 return t if t>=0 and t<=1 else -1.0
static func sweep(s:Dictionary,from_ms:int,to_ms:int,event_budget:int=3)->Array:
 if not active(s):return []
 if FC.active(s):return FC.sweep(s,from_ms,to_ms)
 if MK.active(s):return MK.sweep(s,from_ms,to_ms)
 if to_ms-from_ms>10000:
  var all_events:Array=[];var cursor:int=from_ms
  while cursor<to_ms and all_events.size()<event_budget:
   var next:int=mini(cursor+10000,to_ms)
   all_events.append_array(sweep(s,cursor,next,event_budget-all_events.size()));cursor=next
  return all_events
 if mode(s)=="break-drag":return ribbon_sweep(s,from_ms,to_ms)
 var h:Dictionary=s.cursorHazards
 if h.pointer==null or (mode(s)=="break-drag" and not h.dragging):return []
 var events:Array=[];var begin:int=maxi(from_ms,int(h.invulnerableUntilMs))
 var rows:Array=trajectories(s,begin,to_ms) if begin<=to_ms else []
 var cursor_end:Vector2=cursor_at(h,to_ms)
 while begin<=to_ms and events.size()<event_budget:
  var cursor_start:Vector2=cursor_at(h,begin)
  var selected:Dictionary={};var contact:int=to_ms+1
  for row in rows:
   var a:int=maxi(begin,int(row.startedAtMs));var b:int=mini(to_ms,int(row.expiresAtMs)-1)
   if b<a:continue
   var p:Vector2=J.scaled(position_at(row,a)-(cursor_start if a==begin else cursor_at(h,a)),h.layoutAspect)
   var q:Vector2=J.scaled(position_at(row,b)-(cursor_end if b==to_ms else cursor_at(h,b)),h.layoutAspect)
   var radius:float=float(row.radius)+.003
   if minf(p.x,q.x)>radius or maxf(p.x,q.x)<-radius or minf(p.y,q.y)>radius or maxf(p.y,q.y)<-radius:continue
   var t:float=first_contact(p,q,radius)
   if t<0:continue
   var hit:int=a+int(ceil((b-a)*t))
   if hit<contact:selected=row;contact=hit
  if selected.is_empty():break
  h.invulnerableUntilMs=contact+IMMUNITY_MS;h.hits+=1
  h.blockedUntilMs=contact+ALONE_LOCK_MS;h.dragging=false;h.blockedDragToken=h.dragToken
  var effect:String=mode(s);var point:Vector2=cursor_at(h,contact)
  if effect=="break-drag":h.dragging=false;h.blockedDragToken=h.dragToken
  events.append({"kind":"cursorBulletHit","label":"撞到固定弹 · 1.5秒内无法连线" if effect=="life" else "光标撞到旋转弹 · 本次拖线中断，暂存保留","effect":"operation-lock" if effect=="life" else effect,"bulletId":selected.id,"position":[point.x,point.y],"collisionAtMs":contact,"dragToken":h.dragToken,"invulnerableUntilMs":h.invulnerableUntilMs,"blockedUntilMs":h.blockedUntilMs})
  if effect=="break-drag":break
  begin=int(h.invulnerableUntilMs)
 return events
static func pointer(s:Dictionary,sample:Dictionary)->Array:
 var h:Dictionary=s.cursorHazards;var now:int=s.timing.nowMs
 var previous:Variant=h.pointer
 if MK.active(s):
  s.mokouHazards.dragSource=str(sample.get("dragSource",s.mokouHazards.dragSource));s.mokouHazards.dragOp=str(sample.get("dragOp",s.mokouHazards.dragOp))
 h.dragToken=int(sample.get("dragToken",h.dragToken));h.dragging=bool(sample.get("dragging",h.dragging)) and h.dragToken!=h.blockedDragToken
 h.pointer={"x":float(sample.x),"y":float(sample.y),"atMs":now}
 if previous!=null:h.motion={"from":[previous.x,previous.y],"to":[sample.x,sample.y],"fromMs":now-1,"toMs":now}
 var events:Array=sweep(s,now-1 if previous!=null else now,now)
 h.erase("motion")
 return events
static func valid(s:Dictionary)->bool:
 if not active(s):return not s.has("cursorHazards")
 var h:Variant=s.get("cursorHazards")
 if not h is Dictionary or not h.has_all(["layout","layoutAspect","pointer","dragging","dragToken","invulnerableUntilMs","hits","blockedDragToken"]) or h.has("motion"):return false
 if not h.layout is Dictionary or (not h.layout.is_empty() and not J.layout_error(s,h.layout).is_empty()):return false
 if not (h.layoutAspect is float or h.layoutAspect is int) or not is_finite(float(h.layoutAspect)) or h.layoutAspect<.5 or h.layoutAspect>4:return false
 if not J.integer(h.blockedDragToken) or h.blockedDragToken< -1:return false
 if not J.integer(h.get("blockedUntilMs")) or h.blockedUntilMs<s.timing.phaseStartMs or h.blockedUntilMs>s.timing.nowMs+16667:return false
 if not h.dragging is bool or not J.integer(h.dragToken) or h.dragToken<0 or not J.integer(h.hits) or h.hits<0:return false
 if not J.integer(h.invulnerableUntilMs) or h.invulnerableUntilMs<s.timing.phaseStartMs or h.invulnerableUntilMs>s.timing.nowMs+IMMUNITY_MS:return false
 if h.pointer!=null and (not h.pointer is Dictionary or not h.pointer.has_all(["x","y","atMs"]) or not J.coordinate(h.pointer.x) or not J.coordinate(h.pointer.y) or not J.integer(h.pointer.atMs) or h.pointer.atMs>s.timing.nowMs):return false
 return true

static func ribbons(s:Dictionary,from_ms:int,to_ms:int)->Array:
 var spin:int=int(V.MAZE_TIMING[s.difficulty][0]/2);var warning:int=maze_warning(s.difficulty);var out:Array=[]
 var zero:int=s.timing.phaseStartMs+warning;var first:int=maxi(0,int((from_ms-zero)/spin));var last:int=maxi(0,int((to_ms-zero+warning)/spin))
 var count:int=maze_rays(s.difficulty)
 for cycle:int in range(first,last+1):
  var begin:int=zero+cycle*spin
  if begin+spin<=from_ms or begin-warning>to_ms:continue
  for ray:int in count:
   out.append({"id":"ribbon-%d-%d"%[cycle,ray],"warningAtMs":begin-warning,"startedAtMs":begin,"expiresAtMs":begin+spin,"spinMs":spin,"direction":1 if cycle%2==0 else -1,"ray":ray,"rayCount":count,"origin":[.5,.5],"fullLength":true,"radius":.011,"color":"red" if cycle%2==0 else "blue"})
 return out
static func ribbon_points(row:Dictionary,now_ms:float,aspect:float=16.0/9.0)->PackedVector2Array:
 var out:PackedVector2Array=[]
 if now_ms<float(row.get("warningAtMs",row.startedAtMs)) or now_ms>=float(row.expiresAtMs):return out
 var turn:float=float(row.direction)*TAU*2.5*maxf(0,now_ms-float(row.startedAtMs))/float(row.spinMs)+float(row.ray)*TAU/int(row.rayCount)
 var reach:float=Vector2(aspect*.5,.5).length()+.08
 for i:int in 97:
  var fraction:float=float(i)/96;var angle:float=turn+TAU*2.5*fraction
  var radius:float=reach*fraction
  out.append(Vector2(.5,.5)+Vector2(cos(angle)/aspect,sin(angle))*radius)
 return out
static func _segment_distance(a:Vector2,b:Vector2,c:Vector2,d:Vector2)->float:
 if Geometry2D.segment_intersects_segment(a,b,c,d)!=null:return 0.0
 return minf(minf(a.distance_to(Geometry2D.get_closest_point_to_segment(a,c,d)),b.distance_to(Geometry2D.get_closest_point_to_segment(b,c,d))),minf(c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b)),d.distance_to(Geometry2D.get_closest_point_to_segment(d,a,b))))
static func ribbon_sweep(s:Dictionary,from_ms:int,to_ms:int)->Array:
 var h:Dictionary=s.cursorHazards
 if h.pointer==null or not h.dragging:return []
 var begin:int=maxi(from_ms,int(h.invulnerableUntilMs))
 if begin>to_ms:return []
 for row:Dictionary in ribbons(s,begin,to_ms):
  var a:int=maxi(begin,int(row.startedAtMs));var end:int=mini(to_ms,int(row.expiresAtMs)-1)
  while a<=end:
   var b:int=mini(end,a+28);var points:PackedVector2Array=ribbon_points(row,(a+b)*.5,h.layoutAspect)
   var start:Vector2=J.scaled(cursor_at(h,a),h.layoutAspect);var finish:Vector2=J.scaled(cursor_at(h,b),h.layoutAspect)
   var reach:float=Vector2(h.layoutAspect*.5,.5).length()+.08
   var radius:float=float(row.radius)+.003+.002+reach*TAU*2.5/float(row.spinMs)*(b-a)*.5
   for i:int in range(1,points.size()):
    var p:Vector2=J.scaled(points[i-1],h.layoutAspect);var q:Vector2=J.scaled(points[i],h.layoutAspect)
    if minf(start.x,finish.x)>maxf(p.x,q.x)+radius or maxf(start.x,finish.x)<minf(p.x,q.x)-radius or minf(start.y,finish.y)>maxf(p.y,q.y)+radius or maxf(start.y,finish.y)<minf(p.y,q.y)-radius:continue
    if _segment_distance(start,finish,p,q)>radius:continue
    h.invulnerableUntilMs=a+IMMUNITY_MS;h.hits+=1;h.dragging=false;h.blockedDragToken=h.dragToken
    var position:Vector2=cursor_at(h,a)
    return [{"kind":"cursorBulletHit","label":"光标撞到完整旋转弹带 · 本次拖线中断，暂存保留","effect":"break-drag","bulletId":row.id,"position":[position.x,position.y],"collisionAtMs":a,"dragToken":h.dragToken,"invulnerableUntilMs":h.invulnerableUntilMs}]
   if b==end:break
   a=b
 return []
