extends RefCounted
const PRIOR=preload("tn_p21_rules.gd")
const POOLS=preload("tn_p19_content.gd")
const EXTENSION="tn-agent-cursor-danmaku-1"
const BALANCE_LIMITS={"cirno-n1":{"easy":183333,"hard":133333,"lunatic":133333,"normal":133333},"cirno-n2":{"easy":166667,"hard":133333,"lunatic":133333,"normal":133333},"cirno-n3":{"easy":150000,"hard":133333,"lunatic":133333,"normal":133333},"cirno-s1":{"easy":500000,"hard":183333,"lunatic":133333,"normal":233333},"cirno-s3":{"easy":266667,"hard":133333,"lunatic":133333,"normal":150000},"flandre-maze":{"easy":500000,"hard":150000,"lunatic":133333,"normal":183333},"flandre-n1":{"easy":150000,"hard":133333,"lunatic":133333,"normal":133333},"flandre-n2":{"easy":200000,"hard":133333,"lunatic":133333,"normal":150000},"flandre-n3":{"easy":133333,"hard":133333,"lunatic":133333,"normal":133333},"flandre-s1":{"easy":216667,"hard":133333,"lunatic":133333,"normal":150000},"rumia-n1":{"easy":216667,"hard":133333,"lunatic":133333,"normal":183333},"rumia-n2":{"easy":183333,"hard":133333,"lunatic":133333,"normal":133333},"rumia-n3":{"easy":183333,"hard":133333,"lunatic":133333,"normal":150000},"rumia-s1":{"easy":283333,"hard":150000,"lunatic":133333,"normal":216667},"rumia-s3":{"easy":233333,"hard":133333,"lunatic":133333,"normal":183333},"sakuya-n1":{"easy":133333,"hard":133333,"lunatic":133333,"normal":133333},"sakuya-n2":{"easy":133333,"hard":133333,"lunatic":133333,"normal":133333},"sakuya-n3":{"easy":133333,"hard":133333,"lunatic":133333,"normal":133333},"sakuya-n4":{"easy":133333,"hard":133333,"lunatic":133333,"normal":133333},"sakuya-s1":{"easy":233333,"hard":133333,"lunatic":133333,"normal":150000},"sakuya-s2":{"easy":283333,"hard":133333,"lunatic":133333,"normal":200000},"sakuya-s3":{"easy":216667,"hard":133333,"lunatic":133333,"normal":183333},"satori-dream":{"easy":250000,"hard":150000,"lunatic":150000,"normal":250000},"satori-n1":{"easy":216667,"hard":133333,"lunatic":133333,"normal":133333},"satori-n2":{"easy":150000,"hard":133333,"lunatic":133333,"normal":133333},"satori-n3":{"easy":150000,"hard":133333,"lunatic":133333,"normal":133333},"satori-s1":{"easy":350000,"hard":200000,"lunatic":166667,"normal":216667},"satori-s2":{"easy":333333,"hard":166667,"lunatic":133333,"normal":200000},"utsuho-s1":{"easy":233333,"hard":133333,"lunatic":133333,"normal":200000},"wriggle-s1":{"easy":316667,"hard":233333,"lunatic":133333,"normal":266667},"yakumo-n1":{"easy":133333,"hard":133333,"lunatic":133333,"normal":133333},"yakumo-n2":{"easy":133333,"hard":133333,"lunatic":133333,"normal":133333},"yakumo-n3":{"easy":150000,"hard":133333,"lunatic":133333,"normal":133333},"yakumo-n4":{"easy":166667,"hard":133333,"lunatic":133333,"normal":133333},"yakumo-s1":{"easy":266667,"hard":133333,"lunatic":133333,"normal":216667},"yakumo-s3":{"easy":233333,"hard":133333,"lunatic":133333,"normal":166667},"yakumo-s4":{"easy":233333,"hard":133333,"lunatic":133333,"normal":166667}} # phase ID -> per difficulty internal milliseconds
static var P26_TUNING={"lineSeconds":{"easy":2.0,"normal":2.0,"hard":2.0,"lunatic":2.0},"agentEnemyScale":{"easy":1.5,"normal":1.0,"hard":1.0,"lunatic":1.0},"mazeEnemyScale":{"easy":1.45,"normal":1.15,"hard":1.0,"lunatic":1.0},"fourfoldOpeningSeconds":{"easy":0.0,"normal":0.0,"hard":0.0,"lunatic":0.0},"fourfoldStaggerSeconds":{"easy":0.0,"normal":0.0,"hard":0.0,"lunatic":0.0},"limitSeconds":{"yakumo-agent":{"easy":150.0,"normal":120.0,"hard":90.0,"lunatic":90.0},"satori-dream":{"easy":75.0},"flandre-maze":{"normal":42.0},"flandre-n1":{"easy":36.0},"cirno-s3":{"normal":36.0}}}
const MAIN_TAKEOVER_SECONDS={"easy":7.5,"normal":6.0,"hard":5.0,"lunatic":4.0}
const TAKEOVER_SECONDS={"easy":15.0,"normal":12.0,"hard":10.0,"lunatic":8.0}
const DREAM_SECONDS={"easy":7.5,"normal":6.0,"hard":4.5,"lunatic":3.6}
const TARGET_TIME=500000 # 90 effective seconds.
const MAZE_TIMING={"easy":[133334,19445],"normal":[100000,1000],"hard":[80000,667],"lunatic":[61112,445]}
static var ENCOUNTERS:Array=_encounters()
static var EXTRA_ENCOUNTERS:Array=_extra()
static var START_POOLS:Dictionary=_pools()
static func _encounters()->Array:
 var rows:Array=PRIOR.ENCOUNTERS.duplicate(true)
 rows[2].spells[3].enemyUnits=[rows[2].units[0].duplicate(true)];rows[2].spells[3].unitCount=1;rows[2].spells[3].enemyStarts=rows[2].spells[3].enemyStarts.slice(0,1)
 rows[2].spells[3].description="本符恋只保留立绘与蓄力读条，不持数字；觉仍以三手各5正常行动。恋每7.5/6/5/4秒接管一次，随机执行合法双向运算；暂停与演出不计时。"
 var mind_n:Dictionary=rows[2].spells[2].duplicate(true)
 mind_n.id="satori-n3";mind_n.name="非符"
 var mind_s:Dictionary=rows[2].spells[3].duplicate(true)
 mind_s.id="satori-dream";mind_s.name="数符「日有所思，夜有所梦」";mind_s.mechanic="dreamNumbers";mind_s.mechanics=["dreamNumbers"];mind_s.unitCount=4
 for key:String in ["originalName","sourceTitle","sourceUrl"]:mind_s.erase(key)
 mind_s.sourceWork="本作原创";mind_s.purpose="漂浮梦数同时作为借数与干扰，中央自机完成双手封存。"
 mind_s.enemyUnits=[];mind_s.enemyStarts=[]
 for i:int in 4:
  mind_s.enemyUnits.append({"id":"dream"+str(i+1),"character":"dream_number","name":"梦中数字","goal":-1,"hands":[i+1],"handLabels":["梦数"]})
  mind_s.enemyStarts.append([i+1])
 mind_s.description="觉与恋消失。灵梦移到中央，四则围绕她旋转；四处浮现的梦中数字既能借用，也会主动改写灵梦未封存的手。双手到10击破；超时通过但不获取。"
 rows[2].spells.append_array([mind_n,mind_s])
 rows[1].spells[3].mechanics.append("tripleNuclearHeat")
 rows[1].spells[3].description="每次从四则中随机点燃三个，只有一个安全。成功自机运算后重抽；双方使用着火算符时普通结果额外+1，再取模与封存。"
 var fourth:Array=rows[3].spells
 rows[3].spells=[fourth[0],fourth[1],fourth[2],fourth[3],fourth[6],fourth[7],fourth[4],fourth[5]]
 rows[3].spells[3].mechanics.append("randomPoison")
 rows[3].spells[3].description="每次成功自机运算后，药标记从未封存敌数与公共1中随机换到其他来源。借到标药数字写己方，结果直接归0。"
 rows[3].spells[5].durationMs=88889
 rows[3].spells[5].description="耐久16秒。快速随机压力线到达会推进敌手，移动鼠标划断。咲夜发射三十枚蓝色中玉，数量为旧版三倍、运动速度为旧版1.5倍；离屏撤销补发。中弹后3秒不能切线；BOMB解除禁切并清除压力线，不封存自机手。"
 rows[3].spells[7].name="数符「百年一瞬·长生不老药」"
 rows[3].spells[7].description="开场仅一次时停，取出十瓶长生不老药后散射反弹；后续不再时停或补发。碰到药只让自机未封存数字变99，已封存与敌方不变。"
 for phase in rows[3].spells:
  if "sakuyaLive" in phase.get("mechanics",[]):phase.name="时符「咲夜的世界」"
 var fifth:Array=rows[4].spells
 var agent:Dictionary=fifth[3].duplicate(true)
 agent.id="yakumo-agent";agent.name="数符「式神=Agent」";agent.mechanic="agentTeam";agent.mechanics=["agentTeam"]
 agent.playerUnits=[{"id":"reimu","character":"reimu","name":"博丽灵梦","goal":10,"hands":[2,3]},{"id":"ran","character":"ran","name":"八云蓝","goal":8,"hands":[2,3]},{"id":"chen","character":"chen","name":"橙","goal":8,"hands":[2,3]}]
 agent.enemyUnits=[rows[4].units[2].duplicate(true)];agent.enemyStarts=[[3,5]];agent.playerStart=[2,3];agent.durationMs=TARGET_TIME
 agent.description="紫将蓝与橙交给灵梦指挥。三人六手共同操作：灵梦到10，蓝与橙到8；全部封存可提前击破。紫仍按自身冷却行动。EASY限时150秒、NORMAL120秒、HARD与LUNATIC90秒；未完成也进入下一阶段，但不获取符卡奖励。"
 for key in ["originalName","sourceWork","sourceTitle","sourceUrl"]:agent.erase(key)
 agent.sourceWork="本作原创";agent.purpose="临时指挥三人六手，按不同目标协作。"
 rows[4].spells=[fifth[0],fifth[1],fifth[4],fifth[5],fifth[6],fifth[7],fifth[2],agent]
 var sixth:Array=rows[5].spells
 var alone:Dictionary=sixth[3].duplicate(true)
 alone.id="flandre-alone";alone.name="秘弹「之后就一个人都没有了吗？」";alone.mechanic="lonelyBullets";alone.mechanics=["lonelyBullets"];alone.unitCount=1;alone.enemyUnits=[{"id":"doll","character":"doll","name":"布娃娃","goal":-1,"hands":[1],"handLabels":["借数"]}];alone.enemyStarts=[[1]];alone.playerStart=[1,2];alone.playerUnits=[{"id":"reimu","character":"reimu","name":"博丽灵梦","goal":4,"hands":[1,2]}];alone.durationMs=TARGET_TIME
 alone.description="灵梦双手目标改为4。每次借用布娃娃都会累积损坏，五档外观不影响借数。芙兰消失，留下初始数1的布娃娃。布娃娃没有封存目标、不行动，可双向改写。躲避收缩穿心四色弹阵：中弹只令3秒不能连线，未封双手到90秒扣1命后进入下一段；生命耗尽则失败。"
 alone.originalName="秘弾「そして誰もいなくなるか？」";alone.sourceWork="东方红魔乡（Extra）";alone.sourceUrl="https://thwiki.cc/之后就一个人都没有了吗？"
 var maze:Dictionary=sixth[5].duplicate(true)
 maze.id="flandre-maze";maze.name="禁忌「恋之迷宫」";maze.mechanic="mazeBullets";maze.mechanics=["mazeBullets"];maze.unitCount=1;maze.enemyStarts=[[2,3]];maze.playerStart=[2,3]
 maze.description="整条曲线提前预警，然后同时实化，顺逆交替无休息，下一方向提前预告。EASY一臂、NORMAL两条对径、HARD三条等分、LUNATIC四臂，覆盖整屏，角速度为旧版两倍。光标拖线碰曲线断线，暂存保留。"
 rows[5].spells=[sixth[0],sixth[1],sixth[2],alone,sixth[4],maze]
 rows[5].spells[2].unitCount=1;rows[5].spells[2].enemyStarts=rows[5].spells[2].enemyStarts.slice(0,1)
 rows[5].spells[4].unitCount=1;rows[5].spells[4].enemyStarts=rows[5].spells[4].enemyStarts.slice(0,1)
 rows[5].spells[1].mechanic="none";rows[5].spells[1].mechanics=["none"]
 rows[5].spells[1].description="四个芙兰携带数字在场上飞行，各自双手到4；借数后不再变成虚影。敌方八手从1至3的小数字起步；所有起点本阶段固定，BOMB及复位回到本次起点。"
 for stage in rows:
  for phase in stage.spells:
   if phase.kind=="spell" and (str(phase.name).begins_with("合符") or phase.id=="rumia-s3" or phase.id=="cirno-s3"):
    var name:String=phase.name;phase.name="数符"+name.substr(name.find("「"))
 var mokou={"id":"mokou","character":"mokou","name":"藤原妹红","goal":0,"hands":[3,5]}
 var flandre=rows[5].units[0].duplicate(true)
 var ids=["mokou-phoenix","mokou-honest","mokou-volcano","flandre-mokou-tobe","flandre-mokou-sisyphus"]
 var names=["不死「火鸟－凤翼天翔－」","灭罪「正直者之死」","蓬莱「凯风快晴－富士火山－」","数符「蓬莱人偶-to be or not to be」","数符「生死有命，富贵在天」"]
 var mechs=["phoenixBirds","honestLaser","fujiVolcano","mokouAssist","fateCoins"]
 var descriptions=["2.5倍火鸟瞄准发射时光标后直飞，留下粗火焰危险带；运算线碰火带烧断。光标碰鸟则未封存数字归0、禁操作3秒，已封存保留。", "激光随机从左或右横扫，发射频率为P0.28三倍，允许并发，抵达发射时光标所在横坐标前无判定；迎着空心激光穿过，实化后碰到则未封存数归0、禁操作1.5秒。", "中央富士山不可穿线；四则顺时针围山环绕；灵梦带固定双手顺时针、妹红带固定双手逆时针绕山；算符20秒一周顺时针。任一段穿山就燃烧断线。", "四个芙兰分身分别用自己的数字帮妹红归零；玩家不能借取或改写芙兰数字，只能干扰妹红。HARD以上会考虑下一步机会。", "30秒BONUS耐久：光标收币即时每枚10000分，不设99目标，到时结束，无普通符卡大奖；芙兰大玉、幽幽子蝴蝶、妹红火鸟瞄准发射时光标。中弹扣1命，不扣钱币或分数，并禁收集2秒（同期保护）；BOMB只清危险弹，不销毁钱币。小町随机撒币，出界消失；全体发射频率及速度为P29的1.5倍，无四则与敌方数字。"]
 for i:int in 5:
  var units:Array=[mokou.duplicate(true)] if i<3 else [flandre.duplicate(true),mokou.duplicate(true)]
  var n:Dictionary=rows[5].spells[0].duplicate(true)
  n.id="mokou-n"+str(i+1) if i<3 else "mokou-coop-n"+str(i-2)
  n.enemyUnits=units;n.unitCount=units.size();n.enemyStarts=[[3,5]] if i<3 else [[1,3],[3,5]];n.playerStart=[2,4];n.mechanics=["none"];n.mechanic="none";n.description="妹红双手目标都是0；先在非符熟悉她的归零行动。";n.name="非符"
  var spell:Dictionary=n.duplicate(true);spell.id=ids[i];spell.name=names[i];spell.kind="spell";spell.mechanic=mechs[i];spell.mechanics=[mechs[i]];spell.description=descriptions[i]
  spell.sourceWork="东方永夜抄（Extra）" if i<3 else "本作原创"
  spell.sourceUrl="https://thwiki.cc/藤原妹红"
  if i==3:
   spell.enemyUnits=rows[5].units.duplicate(true);spell.enemyUnits.append(mokou.duplicate(true));spell.unitCount=5;spell.enemyStarts=[[1,3],[1,3],[1,3],[1,3],[3,5]]
   spell.mechanics.append("sealedAssistSources")
  if i==4:
   spell.enemyUnits=[];spell.unitCount=0;spell.enemyStarts=[];spell.bonus=true;spell.playerStart=[];spell.playerUnits=[{"id":"reimu","character":"reimu","name":"博丽灵梦","goal":10,"hands":[]}]
  rows[5].spells.append_array([n,spell])
 return rows
static func _pools()->Dictionary:
 var pools:Dictionary=POOLS.START_POOLS.duplicate(true)
 for removed in ["yakumo-s2","flandre-s2","flandre-s3","flandre-n4","flandre-s4"]:pools.erase(removed)
 for id in ["yakumo-agent","flandre-alone","flandre-maze","flandre-s1","satori-n3","satori-dream"]:pools[id]=[]
 for i:int in 8:
  pools["satori-n3"].append(POOLS.START_POOLS["satori-n2"][i].duplicate(true))
  pools["satori-dream"].append({"playerStarts":[[2+i%3,3+i%3]],"enemyStarts":[[1+i%3],[2+i%3],[3+i%3],[4+i%3]]})
  pools["yakumo-agent"].append({"playerStarts":[[2+i%3,3+i%2],[1+i%3,2+i%3],[2+i%2,1+i%3]],"enemyStarts":[[2+i%4,3+i%3]]})
  pools["flandre-alone"].append({"playerStarts":[[1+i%3,1+(i/3 as int)%3]],"enemyStarts":[[1]]})
  pools["flandre-maze"].append({"playerStarts":[[2+i%3,3+i%3]],"enemyStarts":[[1+i%3,1+(i+1)%3]]})
  var enemies:Array=[]
  for j:int in 4:enemies.append([1+(i+j)%3,1+(i*2+j+2)%3])
  pools["flandre-s1"].append({"playerStarts":[[2+i%3,3+i%3]],"enemyStarts":enemies})
 for id in ["flandre-n2","flandre-n3"]:
  for row in pools[id]:row.enemyStarts=row.enemyStarts.slice(0,1)
 for row:Dictionary in pools["satori-s2"]:row.enemyStarts=row.enemyStarts.slice(0,1)
 for phase:Dictionary in ENCOUNTERS[5].spells.slice(6):
  pools[phase.id]=[]
  for i:int in 8:
   pools[phase.id].append({"playerStarts":[[2+i%4,3+(i*3)%4]],"enemyStarts":[[2+i%5,3+(i*2)%5]] if phase.enemyUnits.size()==1 else [[1+i%3,1+(i+1)%3],[2+i%5,3+(i*2)%5]]})
 for row:Dictionary in pools["flandre-mokou-tobe"]:
  var first:Array=row.enemyStarts[0].duplicate();var target:Array=row.enemyStarts[1].duplicate()
  row.enemyStarts=[first.duplicate(),first.duplicate(),first.duplicate(),first.duplicate(),target]
 for row:Dictionary in pools["flandre-mokou-sisyphus"]:row.playerStarts=[[]];row.enemyStarts=[]
 return pools
static func origin(id:String,index:int,difficulty:String="normal")->Dictionary:
 var row:Dictionary=START_POOLS[id][index].duplicate(true)

 row.phaseId=id;row.poolIndex=index;row.mode="pool"
 return row
static func valid_origin(value:Variant,id:String,fixed:Dictionary,difficulty:String="normal")->bool:
 if not value is Dictionary or value.size()!=5 or not value.has_all(["phaseId","poolIndex","mode","playerStarts","enemyStarts"]):return false
 if value.phaseId!=id or not (value.poolIndex is int or value.poolIndex is float) or not is_finite(float(value.poolIndex)) or floor(float(value.poolIndex))!=float(value.poolIndex):return false
 if value.mode=="legacy-fixed":return value.poolIndex==-1 and value.playerStarts==fixed.playerStarts and value.enemyStarts==fixed.enemyStarts
 if value.mode!="pool" or not START_POOLS.has(id) or value.poolIndex<0 or value.poolIndex>=START_POOLS[id].size():return false
 return value==origin(id,int(value.poolIndex),difficulty)
static func fingerprint()->Dictionary:
 return {"p30":{"fourAssist":true,"bonusSeconds":30,"bonusRate":1.5,"bonusSpeed":1.5,"bonusDamage":"life","honestLockSeconds":1.5,"fujiDirections":"opposed","operatorSeconds":20},"p29":"paced-random-marks-concurrent-lasers-bonus-extends-v1","p28":"complete-telegraph-fire-trails-orbits-coins-v1","p27":"mokou-five-spells-marks-fire-v1","p26":{"tuning":P26_TUNING,"dream":true,"ribbon":true,"doll":true,"timedTakeover":TAKEOVER_SECONDS,"dreamSeconds":DREAM_SECONDS,"fourfoldSpeed":0.75,"balanceLimits":BALANCE_LIMITS,"aloneCounts":[24,36,48,64],"aloneIntervals":[30000,24445,21112,17778],"aloneSpeeds":[0.35,0.5,0.7,0.85]},"id":EXTENSION,"encounters":ENCOUNTERS,"pools":START_POOLS,"mazeTiming":MAZE_TIMING,"potionCount":30,"potionSpeed":1.5,"cursor":"fixed-seed-time-relative-sweep-token-v3-converging","p24":{"gentleBomb":"clear-block-no-player-seal","potions":"one-opening-volley","fourfold":"no-clone-echo","aloneSpeed":[0.5,2.0/3.0,1.0,1.0],"aloneIntervalScale":2,"aloneIntervals":[20000,16668,14446,12224],"aloneCounts":[12,18,24,30],"aloneAxisSpeed":[0.96/27778.0,0.92/27778.0],"wavePatterns":["plum","diamond","grid","peach"]},"p25":{"aloneMotion":"uniform-outline-converge-through-center-crossbars","toCenterBaseMs":27778,"offscreenExtent":0.56,"greenSpan":[0.08,0.92],"mazeEmitMs":278,"mazeSpinScale":2,"mazeRays":4,"mazeLifetimeMs":10000,"mazeBulletSpeed":0.00006}}

static func _extra()->Array:
 var rows:Array=POOLS.EXTRA_ENCOUNTERS.duplicate(true)
 for stage:Dictionary in rows:
  for phase:Dictionary in stage.spells:
   if "unconscious" in phase.get("mechanics",[]):phase.description=phase.description.replace("每第三次有效运算由无意识接管，替换为一个随机合法双向算式。","每10秒有效时间由机器人无意识接管，随机执行一次合法双向运算。")
 return rows

static func limit_ms(phase_id:String,difficulty:String,fallback:int)->int:
 if phase_id=="flandre-mokou-sisyphus":return 166667
 if phase_id=="sakuya-s4":return 88889
 if phase_id.begins_with("mokou-") or phase_id.begins_with("flandre-mokou-"):
  var index:int=["easy","normal","hard","lunatic"].find(difficulty)
  var seconds:Array=[60,45,36,30] if "-n" in phase_id else [120,105,90,75] if phase_id.begins_with("flandre-mokou-") else [90,75,60,50]
  return int(round(preload("tn_content.gd").to_game_ms(seconds[index]*1000)))
 var override:Dictionary=P26_TUNING.limitSeconds.get(phase_id,{})
 if override.has(difficulty):return int(round(preload("tn_content.gd").to_game_ms(float(override[difficulty])*1000)))
 return int(BALANCE_LIMITS.get(phase_id,{}).get(difficulty,fallback))
