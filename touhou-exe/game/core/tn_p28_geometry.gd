extends RefCounted
## Pure normalized geometry shared by authoritative collision and presentation.
const HAND_PERIOD_MS=133333.0 # 24 effective seconds, whole actor group counterclockwise.
static func lower_bulge(angle:float,amplitude:float=.04)->float:return amplitude*pow(sin(2*angle),2) if sin(angle)>0 else 0.0
static func fuji_actor_position(owner:String,now_ms:float,phase_start_ms:float)->Vector2:
 var player:bool=owner in ["player","reimu"]
 var angle:float=-PI/2+(PI if player else 0.0)+(1.0 if player else -1.0)*(now_ms-phase_start_ms)/HAND_PERIOD_MS*TAU
 return Vector2(.5,.575)+Vector2(cos(angle)*(.30 if player else .43),sin(angle)*.34+lower_bulge(angle))
static func hand_position(id:String,layout:Dictionary,now_ms:float,phase_start_ms:float,_aspect:float=16.0/9.0)->Vector2:
 if not layout.has(id):return Vector2(-10,-10)
 var origin:Vector2=Vector2(layout[id][0],layout[id][1])
 if not (id.ends_with("-l") or id.ends_with("-r")):return origin
 var mate:String=id.left(id.length()-2)+("-r" if id.ends_with("-l") else "-l")
 if not layout.has(mate):return origin
 var base_center:Vector2=(origin+Vector2(layout[mate][0],layout[mate][1]))*.5
 return fuji_actor_position("enemy" if id.begins_with("e-") else "player",now_ms,phase_start_ms)+(origin-base_center)
static func actor_position(character:String,now_ms:float,phase_start_ms:float)->Vector2:
 var index:int=["flandre","yuyuko","mokou","komachi"].find(character)
 if index<0:index=0
 var seconds:float=(now_ms-phase_start_ms)*.00018
 var angle:float=index*TAU/4+seconds*.19
 return Vector2(.5+cos(angle)*.36,.52+sin(angle)*.22+sin(seconds*.31+index)*.02)
