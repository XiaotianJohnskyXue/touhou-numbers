extends RefCounted
const PRIOR=preload("tn_p19_content.gd")
const EXTENSION="tn-eternity-potion-cut-block-1"
const CUT_BLOCK_MS=16667 # 3.00006 effective battle seconds, at the established .18 conversion.
const NOTICE="耐久35秒 · 双手固定99；移动鼠标斩断敌线，避开十瓶飞药；碰药后3秒无法切线，BOMB仍可用"
static var ENCOUNTERS:Array=_encounters()
static func _encounters()->Array:
	var rows:Array=PRIOR.ENCOUNTERS.duplicate(true)
	rows[3].spells[7].description="耐久35秒；敌方首发、读条与复位保持原版三倍频率。灵梦双手锁定99，移动鼠标切断正在伸出的敌方运算线。开场十瓶药直接飞行；碰到药后3秒有效战斗时间不能切线，重复命中只刷新至命中后3秒，保留0.8秒碰撞保护。只禁切线，BOMB仍可使用。暂停不消耗禁切时间；无掉残、无BOMB坚持到底获得完整符卡奖金。"
	return rows
static func fingerprint()->Dictionary:
	return {"id":EXTENSION,"phase":ENCOUNTERS[3].spells[7],"cutBlockMs":CUT_BLOCK_MS,"bottleCount":10,"collisionImmunityMs":4445,"refresh":"hit-time-plus-duration","start":"immediate-no-time-stop"}
