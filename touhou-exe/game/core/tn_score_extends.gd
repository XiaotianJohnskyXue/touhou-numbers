extends RefCounted
const INTERVAL=10000000
static func integer(v:Variant)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and absf(float(v))<=9007199254740991.0
static func initialize(s:Dictionary,legacy:bool=false)->void:
 var baseline:int=int(s.get("score",{}).get("total",0)) if legacy else 0
 s.scoreExtends={"baselineScore":baseline,"initialLives":s.lives,"highWater":baseline,"credited":int(baseline/INTERVAL),"awarded":0,"losses":0}
static func grant(s:Dictionary)->Dictionary:
 if not s.has("scoreExtends"):initialize(s)
 var e:Dictionary=s.scoreExtends;var total:int=s.get("score",{}).get("total",0)
 e.highWater=maxi(e.highWater,total)
 var through:int=int(e.highWater/INTERVAL);var previous:int=e.credited;e.credited=through
 if s.get("practice",false) or through<=previous:return {}
 var amount:int=through-previous;e.awarded+=amount;s.lives+=amount
 var thresholds:Array=[]
 for i:int in range(previous+1,through+1):thresholds.append(i*INTERVAL)
 return {"amount":amount,"thresholds":thresholds,"awarded":e.awarded,"currentLives":s.lives,"nextThreshold":(through+1)*INTERVAL,"interval":INTERVAL}
static func lose_life(s:Dictionary)->void:
 if not s.has("scoreExtends"):initialize(s)
 s.scoreExtends.losses+=1
static func status(s:Dictionary)->Dictionary:
 var e:Dictionary=s.get("scoreExtends",{})
 return {"awarded":int(e.get("awarded",0)),"nextThreshold":(int(e.get("credited",0))+1)*INTERVAL,"interval":INTERVAL,"enabled":not s.get("practice",false)}
static func valid(s:Dictionary)->bool:
 var e:Variant=s.get("scoreExtends")
 if not e is Dictionary or e.size()!=6 or not e.has_all(["baselineScore","initialLives","highWater","credited","awarded","losses"]):return false
 for key:String in e:
  if not integer(e[key]) or e[key]<0:return false
 if e.initialLives<0 or e.initialLives>3 or e.highWater<e.baselineScore or e.highWater<int(s.get("score",{}).get("total",0)) or e.credited!=int(e.highWater/INTERVAL):return false
 var old:Dictionary=s.get("p28CompletedSnapshot",s.get("score",{}).get("legacyLedger",{}))
 var baseline:int=int(old.get("score",{}).get("total",0)) if old.get("version")=="P0.28" or s.has("p28CompletedSnapshot") else 0
 if old.get("version")=="P0.29":baseline=int(old.get("scoreExtends",{}).get("baselineScore",-1))
 if e.baselineScore!=baseline:return false
 if old.is_empty() and e.initialLives!=3:return false
 var expected:int=0 if s.get("practice",false) else e.credited-int(e.baselineScore/INTERVAL)
 if e.awarded!=expected or s.lives!=e.initialLives+e.awarded-e.losses:return false
 # A score retreat can only come from explicitly tracked coin losses.
 var max_retreat:int=int(s.get("score",{}).get("coinLossScore",0))
 var history:Variant=s.get("score",{}).get("legacyLedger")
 while history is Dictionary:
  max_retreat+=int(history.get("score",{}).get("coinLossScore",0));history=history.get("score",{}).get("legacyLedger")
 if e.highWater>maxi(e.baselineScore,int(s.get("score",{}).get("total",0))+max_retreat):return false
 return true
