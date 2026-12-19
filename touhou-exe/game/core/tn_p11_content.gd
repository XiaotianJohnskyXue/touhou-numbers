class_name TnP11Content
extends RefCounted
const PRIOR = preload("tn_p10_content.gd")
const EXTRA = preload("tn_extra_content.gd")
const EXTENSION = "tn-capture-score-paced-freeze-1"
const ENEMY_TIME_MULTIPLIER = 2
const PLAYER_COOLDOWN_MS = 12000
static var ENCOUNTERS: Array = _encounters()
static var EXTRA_ENCOUNTERS: Array = EXTRA.ENCOUNTERS.duplicate(true)

static func _encounters() -> Array:
	var result: Array = PRIOR.ENCOUNTERS.duplicate(true)
	result[0].spells[3].description = "敌我各一个亮源轮换；公共1始终常亮可借，仍有独立冷却。"
	result[1].spells[1].mechanics = ["randomFreeze"]
	result[1].spells[1].mechanic = "randomFreeze"
	result[1].spells[1].description = "开场与每次成功玩家运算后，随机冻结两个不同运算符，可连续抽到相同组合。抽取保证至少存在一式合法运算；敌方改数令当前组合无路时公开重抽两个。"
	result[3].spells[1].playerStart=[4,7]
	result[3].spells[1].description="咲夜首次自身行动即发动时停，连续两次当前合法运算；之后每隔一次自身行动重复，出手无预告。"
	result[4].spells[3].playerStart=[4,6]
	result[4].spells[3].description="蓝在玩家首个合法运算后立即借紫演算一次；不移动普通冷却。其后每次自身行动继续借紫预告的未封存手，来源失效则借公共1，行动后更新预告。"
	result[5].spells[3].playerStart=[2,6]
	return result

static func fingerprint() -> Dictionary:
	return {"id":EXTENSION,"encounters":ENCOUNTERS,"extra":EXTRA_ENCOUNTERS,"enemyTimeMultiplier":ENEMY_TIME_MULTIPLIER,"playerCooldownMs":PLAYER_COOLDOWN_MS,"score":"capture-1-5s-grace-90pct-decay-10round","timeout":"survival-clear-no-capture"}
