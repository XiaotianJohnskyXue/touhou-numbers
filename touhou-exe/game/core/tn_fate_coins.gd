extends RefCounted
const G=preload("tn_p28_geometry.gd")
const MK=preload("tn_mokou.gd")
const J=preload("tn_p13_hazards.gd")
const COIN_VALUE=10000
const PICKUP_RADIUS=(.019+.004)*1.5+.002
const LOSS=0
const LOCK_MS=11111
const PERIODS=[13333,11111,9259,7778]
const COIN_COUNTS=[8,9,10,11]
const SPEEDS=[.285,.345,.405,.465]
static func active(s:Dictionary)->bool:return "fateCoins" in s.battle.mechanics
static func initialize(s:Dictionary)->void:
 s.erase("fateCoins")
 if active(s):s.fateCoins={"serial":0,"nextAtMs":s.timing.nowMs+3333,"count":0,"collectedTotal":0,"lostTotal":0,"blockedUntilMs":s.timing.nowMs,"invulnerableUntilMs":s.timing.nowMs,"suppressedUntilMs":s.timing.nowMs,"coins":[],"projectiles":[]}
static func position_at(row:Dictionary,now_ms:float)->Vector2:
 var dt:float=maxf(0,now_ms-row.startedAtMs)
 var p:Vector2=Vector2(row.origin[0],row.origin[1])+Vector2(row.velocity[0],row.velocity[1])*dt
 return p
static func coin_exit_at(row:Dictionary)->int:
 var origin:Vector2=Vector2(row.origin[0],row.origin[1]);var v:Vector2=Vector2(row.velocity[0],row.velocity[1])
 var radius:Vector2=Vector2(.019/float(row.bornAspect),.019);var dt:float=MK.ms(12)
 for axis:int in 2:
  if absf(v[axis])<.000000001:continue
  var edge:float=1.0+radius[axis] if v[axis]>0 else -radius[axis]
  dt=minf(dt,(edge-origin[axis])/v[axis])
 return int(row.startedAtMs)+maxi(1,int(ceil(dt)))
static func projectile_points(row:Dictionary,now_ms:float,aspect:float=16.0/9.0)->PackedVector2Array:
 if row.kind=="phoenix":return MK.bird_points(row,now_ms,aspect)
 var points:PackedVector2Array=[];var center:Vector2=position_at(row,now_ms)
 if row.kind=="butterfly":
  for p:Vector2 in [Vector2(0,-.018),Vector2(-.047,-.047),Vector2(-.05,.016),Vector2(-.012,.036),Vector2(0,.022),Vector2(.012,.036),Vector2(.05,.016),Vector2(.047,-.047)]:
   var q:Vector2=(p*2).rotated(float(row.angle));q.x/=aspect;points.append(center+q)
 else:
  for i:int in 16:points.append(center+Vector2(cos(i*TAU/16)/aspect,sin(i*TAU/16))*.086)
 return points
static func pointer_at(h:Dictionary,at:int)->Vector2:return MK.point_at(h,at)
static func random_fraction(serial:int,index:int,salt:int)->float:
 var x:int=(serial*747796405+index*2891336453+salt*277803737)&0xffffffff
 x=((x^(x>>16))*2246822519)&0xffffffff;x=(x^(x>>13))&0xffffffff
 return float(x%100000)/100000.0
static func spawn_until(s:Dictionary,to_ms:int)->void:
 var f:Dictionary=s.fateCoins;var d:int=["easy","normal","hard","lunatic"].find(s.difficulty)
 while f.nextAtMs<=to_ms:
  var at:int=f.nextAtMs;f.nextAtMs+=PERIODS[d];f.serial+=1
  var aim:Vector2=pointer_at(s.cursorHazards,at);var aspect:float=s.cursorHazards.layoutAspect
  if at>=f.suppressedUntilMs:
   for i:int in 3:
    var actor:String=["flandre","yuyuko","mokou"][i];var origin:Vector2=G.actor_position(actor,at,s.timing.phaseStartMs)
    var offset:Vector2=aim-origin;offset.x*=aspect
    if offset.length_squared()<.000001:offset=Vector2.DOWN
    var direction:Vector2=offset.normalized();var velocity:Vector2=direction*(SPEEDS[d]/MK.ms(1));velocity.x/=aspect
    f.projectiles.append({"id":"fate-%d-%d"%[f.serial,i],"kind":["orb","butterfly","phoenix"][i],"actor":actor,"origin":[origin.x,origin.y],"velocity":[velocity.x,velocity.y],"angle":direction.angle()+PI/2,"bornAspect":aspect,"startedAtMs":at,"expiresAtMs":at+MK.ms(7)})
  for i:int in COIN_COUNTS[d]:
   var origin:Vector2=G.actor_position("komachi",at,s.timing.phaseStartMs)
   var angle:float=random_fraction(f.serial,i,31+int(s.seed)%1000000)*TAU;var speed:float=(.08+random_fraction(f.serial,i,53+int(s.seed)%1000000)*.07)*1.5/MK.ms(1)
   var coin:Dictionary={"id":"coin-%d-%d"%[f.serial,i],"kind":"coin","origin":[origin.x,origin.y],"velocity":[cos(angle)*speed/aspect,sin(angle)*speed],"startedAtMs":at,"expiresAtMs":at+MK.ms(12),"radius":.019,"bornAspect":aspect}
   coin.expiresAtMs=coin_exit_at(coin);f.coins.append(coin)
static func sweep(s:Dictionary,from_ms:int,to_ms:int)->Array:
 spawn_until(s,to_ms)
 var f:Dictionary=s.fateCoins;var h:Dictionary=s.cursorHazards;var events:Array=[]
 if h.pointer!=null:
  var contacts:Array=[]
  for row:Dictionary in f.projectiles:
   var a:int=maxi(maxi(from_ms,row.startedAtMs),f.invulnerableUntilMs);var b:int=mini(to_ms,row.expiresAtMs-1)
   if b<a:continue
   var shift:Vector2=Vector2(row.velocity[0],row.velocity[1])*(b-a)
   var t:float=MK.polygon_contact(pointer_at(h,a),pointer_at(h,b)-shift,projectile_points(row,a,h.layoutAspect))
   if t>=0:contacts.append({"at":a+int(ceil((b-a)*t)),"kind":"hit","id":row.id})
  for row:Dictionary in f.coins:
   var a:int=maxi(maxi(from_ms,row.startedAtMs),f.blockedUntilMs);var end:int=mini(to_ms,row.expiresAtMs-1)
   if end<a:continue
   # Straight trajectories: one exact relative sweep, ending at viewport exit.
   var p:Vector2=J.scaled(pointer_at(h,a)-position_at(row,a),h.layoutAspect);var q:Vector2=J.scaled(pointer_at(h,end)-position_at(row,end),h.layoutAspect)
   var t:float=first_contact(p,q,PICKUP_RADIUS)
   if t>=0:contacts.append({"at":a+int(ceil((end-a)*t)),"kind":"coin","id":row.id})
  contacts.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.at<b.at or a.at==b.at and a.kind=="hit" and b.kind!="hit")
  var picked:Array=[]
  for contact:Dictionary in contacts:
   if contact.kind=="hit":
    if contact.at<f.invulnerableUntilMs:continue
    var before:int=f.count;f.blockedUntilMs=contact.at+LOCK_MS;f.invulnerableUntilMs=f.blockedUntilMs
    events.append({"kind":"fateHit","label":"中弹 · 失去1❤，钱币与分数保留，2秒内不能收集","effect":"coin-life-loss","collectedTotal":f.collectedTotal,"lostTotal":f.lostTotal,"before":before,"count":f.count,"amount":0,"bulletId":contact.id,"collisionAtMs":contact.at,"blockedUntilMs":f.blockedUntilMs,"position":point_array(pointer_at(h,contact.at))})
   elif contact.at>=f.blockedUntilMs and contact.id not in picked:
    picked.append(contact.id);f.count+=1;f.collectedTotal+=1
    events.append({"kind":"fateCoinCollected","label":"拾取钱币 · %d枚 +10000分"%f.count,"effect":"coin-collect","collectedTotal":f.collectedTotal,"lostTotal":f.lostTotal,"count":f.count,"amount":1,"coinId":contact.id,"collisionAtMs":contact.at,"position":point_array(pointer_at(h,contact.at))})
  f.coins=f.coins.filter(func(row:Dictionary)->bool:return row.id not in picked)
 f.coins=f.coins.filter(func(row:Dictionary)->bool:return row.expiresAtMs>to_ms)
 f.projectiles=f.projectiles.filter(func(row:Dictionary)->bool:return row.expiresAtMs>to_ms)
 return events
static func first_contact(a:Vector2,b:Vector2,radius:float)->float:
 var c:float=a.length_squared()-radius*radius
 if c<=0:return 0
 var delta:Vector2=b-a;var aa:float=delta.length_squared()
 if aa<.00000000001:return -1
 var bb:float=2*a.dot(delta);var determinant:float=bb*bb-4*aa*c
 if determinant<0:return -1
 var t:float=(-bb-sqrt(determinant))/(2*aa)
 return t if t>=0 and t<=1 else -1
static func point_array(p:Vector2)->Array:return [p.x,p.y]
static func status(s:Dictionary)->Dictionary:
 if not active(s):return {}
 var f:Dictionary=s.fateCoins;var actors:Array=[]
 for character:String in ["flandre","yuyuko","mokou","komachi"]:actors.append({"character":character,"position":point_array(G.actor_position(character,s.timing.nowMs,s.timing.phaseStartMs))})
 return {"fateCoins":{"active":true,"nowMs":s.timing.nowMs,"phaseStartMs":s.timing.phaseStartMs,"collected":f.count,"bonus":true,"hitLosesLife":true,"coinBoundary":"despawn","coinValue":COIN_VALUE,"pickupRadius":PICKUP_RADIUS,"collectionBlockedUntilMs":f.blockedUntilMs,"invulnerableUntilMs":f.invulnerableUntilMs,"projectiles":f.projectiles.duplicate(true),"coins":f.coins.duplicate(true),"actors":actors},"cursorBullets":{"active":true,"mode":"coins","nowMs":s.timing.nowMs,"phaseStartMs":s.timing.phaseStartMs,"blockedUntilMs":0,"bullets":[],"ribbons":[]}}
static func bomb(s:Dictionary)->void:
 if not active(s):return
 s.fateCoins.projectiles=[];s.fateCoins.suppressedUntilMs=s.timing.nowMs+LOCK_MS
static func valid(s:Dictionary)->bool:
 if not active(s):return not s.has("fateCoins")
 var f:Variant=s.get("fateCoins")
 if not f is Dictionary or f.size()!=10 or not f.has_all(["serial","nextAtMs","count","collectedTotal","lostTotal","blockedUntilMs","invulnerableUntilMs","suppressedUntilMs","coins","projectiles"]):return false
 for key:String in ["serial","nextAtMs","count","collectedTotal","lostTotal","blockedUntilMs","invulnerableUntilMs","suppressedUntilMs"]:
  if not J.integer(f[key]) or f[key]<0:return false
 var d:int=["easy","normal","hard","lunatic"].find(s.difficulty)
 if f.nextAtMs<=s.timing.nowMs or f.nextAtMs!=s.timing.phaseStartMs+3333+f.serial*PERIODS[d] or f.count!=f.collectedTotal-f.lostTotal or f.collectedTotal>f.serial*COIN_COUNTS[d] or f.lostTotal!=0:return false
 if f.blockedUntilMs<s.timing.phaseStartMs or f.blockedUntilMs>s.timing.nowMs+LOCK_MS or f.invulnerableUntilMs!=f.blockedUntilMs or f.suppressedUntilMs<s.timing.phaseStartMs or f.suppressedUntilMs>s.timing.nowMs+LOCK_MS:return false
 if not s.battle.playerUnits[0].hands.is_empty() or not f.coins is Array or not f.projectiles is Array or f.coins.size()>110 or f.projectiles.size()>15:return false
 var ids:Array=[]
 for row:Variant in f.coins+f.projectiles:
  if not row is Dictionary or not row.get("id") is String or row.id in ids or row.get("kind") not in ["coin","orb","butterfly","phoenix"]:return false
  ids.append(row.id)
  if not row.get("origin") is Array or row.origin.size()!=2 or not row.get("velocity") is Array or row.velocity.size()!=2 or not J.integer(row.get("startedAtMs")) or not J.integer(row.get("expiresAtMs")) or row.startedAtMs<s.timing.phaseStartMs or row.startedAtMs>s.timing.nowMs or row.expiresAtMs<=s.timing.nowMs:return false
  for x:Variant in row.origin+row.velocity:
   if not (x is float or x is int) or not is_finite(float(x)):return false
  var serial:int=int((row.startedAtMs-s.timing.phaseStartMs-3333)/PERIODS[d])+1
  if serial<1 or serial>f.serial or row.startedAtMs!=s.timing.phaseStartMs+3333+(serial-1)*PERIODS[d]:return false
  if row.kind!="coin" and row.expiresAtMs!=row.startedAtMs+MK.ms(7):return false
  if not (row.get("bornAspect") is float or row.get("bornAspect") is int) or row.bornAspect<.5 or row.bornAspect>4:return false
  var expected_origin:Vector2=G.actor_position("komachi" if row.kind=="coin" else str(row.get("actor","")),row.startedAtMs,s.timing.phaseStartMs)
  if Vector2(row.origin[0],row.origin[1]).distance_to(expected_origin)>.000001:return false
  if row.kind=="coin":
   var index:int=int(str(row.id).get_slice("-",2))
   if row.expiresAtMs!=coin_exit_at(row):return false
   if index<0 or index>=COIN_COUNTS[d] or row.id!="coin-%d-%d"%[serial,index] or row.get("radius")!=.019:return false
   var angle:float=random_fraction(serial,index,31+int(s.seed)%1000000)*TAU;var speed:float=(.08+random_fraction(serial,index,53+int(s.seed)%1000000)*.07)*1.5/MK.ms(1)
   if Vector2(row.velocity[0],row.velocity[1]).distance_to(Vector2(cos(angle)*speed/row.bornAspect,sin(angle)*speed))>.000000001:return false
  else:
   var index:int=["orb","butterfly","phoenix"].find(row.kind)
   if row.id!="fate-%d-%d"%[serial,index] or row.get("actor")!=["flandre","yuyuko","mokou"][index] or not (row.get("bornAspect") is float or row.get("bornAspect") is int) or row.bornAspect<.5 or row.bornAspect>4 or not (row.get("angle") is float or row.get("angle") is int) or not is_finite(float(row.angle)):return false
   var v:Vector2=Vector2(row.velocity[0]*row.bornAspect,row.velocity[1])
   if absf(v.length()-SPEEDS[d]/MK.ms(1))>.00000001 or absf(wrapf(row.angle-v.angle()-PI/2,-PI,PI))>.00001:return false
 return true
