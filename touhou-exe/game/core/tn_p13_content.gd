class_name TnP13Content
extends RefCounted
const PRIOR = preload("tn_p11_content.gd")
const POOLS = preload("tn_start_pools.gd")
const EXTENSION = "tn-potion-survival-practice-extra-1"
const SURVIVAL_MS = 194445 # ceil(35 / .18 * 1000); UI renders 35.0 s.
const EXTRA_SPEED_NUM = 23
const EXTRA_SPEED_DEN = 25
static var ENCOUNTERS: Array = _encounters()
static var EXTRA_ENCOUNTERS: Array = PRIOR.EXTRA_ENCOUNTERS.duplicate(true)
static var START_POOLS: Dictionary = _pools()

static func _encounters() -> Array:
	var rows: Array=PRIOR.ENCOUNTERS.duplicate(true)
	var specs: Array=[
		{"id":"sakuya-n3","kind":"nonspell","name":"非符","mechanic":"none","mechanics":["none"],"playerStart":[4,7],"enemyStarts":[[12,6],[5,7]],"description":"咲夜与永琳的第三段非符；普通双向运算。"},
		{"id":"sakuya-s3","kind":"spell","name":"合符「百年一瞬·长生不老药」","mechanic":"eternalPotions","mechanics":["eternalPotions"],"playerStart":[4,7],"enemyStarts":[[12,6],[5,7]],"description":"咲夜首次及隔次行动时停，永琳亮出十瓶药再随机散射弹跳。鼠标碰药使自机未封存数字变99，已封存手和敌方保持；0.8秒内不重复命中。仍可凑十提前击破。"},
		{"id":"sakuya-n4","kind":"nonspell","name":"非符","mechanic":"none","mechanics":["none"],"playerStart":[4,7],"enemyStarts":[[12,6],[5,7]],"description":"咲夜与永琳的第四段非符；普通双向运算。"},
		{"id":"sakuya-s4","kind":"spell","name":"时符「永恒的温柔」","mechanic":"gentleEternity","mechanics":["gentleEternity"],"playerStart":[99,99],"enemyStarts":[[12,6],[5,7]],"durationMs":SURVIVAL_MS,"survival":true,"description":"耐久35秒；本符敌方读条频率为原版三倍。灵梦双手锁定99，无法普通运算；移动鼠标切断敌方正在执行的能量线，取消该次运算。无掉残、无BOMB坚持到底获得完整符卡奖金。"}
	]
	for i in specs.size():
		specs[i].playerStart=([99,99] if i==3 else PRIOR.ENCOUNTERS[3].spells[1 if i==1 else 2].playerStart).duplicate()
		specs[i].enemyStarts=([[17,18],[9,10]] if i==3 else PRIOR.ENCOUNTERS[3].spells[1 if i==1 else 2].enemyStarts).duplicate(true)
	rows[3].spells.append_array(specs)
	return rows

static func _pools() -> Dictionary:
	var pools: Dictionary=POOLS.POOLS.duplicate(true)
	for id in ["sakuya-n3","sakuya-s3","sakuya-n4","sakuya-s4"]:
		pools[id]=POOLS.POOLS["sakuya-s1" if id.ends_with("s3") else "sakuya-n2"].duplicate(true)
		if id=="sakuya-s4":
			for i in pools[id].size():
				pools[id][i].playerStarts=[[99,99]]
				pools[id][i].enemyStarts=[[[17,18],[18,17],[17,19],[19,17]][i%4],[[9,10],[10,9]][int(i/4)]]
	return pools

static func fingerprint() -> Dictionary:
	return {"id":EXTENSION,"encounters":ENCOUNTERS,"startPools":START_POOLS,"extraProfile":"hard-ai-period-23/25","survivalMs":SURVIVAL_MS,"enemyIntents":false}
