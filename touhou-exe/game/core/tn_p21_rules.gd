extends RefCounted
const PRIOR=preload("tn_p20_content.gd")
const EXTENSION="tn-pressure-lines-outward-bomb-seal-1"
const PRESSURE_SPEED=5
const MAX_LINES=32
const NOTICE="耐久35秒 · 敌线随机接向任意未封敌手，2秒到达后令该手向目标走1；划断线并躲开咲夜向外发射的药，碰药3秒不能切线。BOMB可封一只自机手，但不能跳过耐久"
static var ENCOUNTERS:Array=_encounters()
static func _encounters()->Array:
	var rows:Array=PRIOR.ENCOUNTERS.duplicate(true)
	rows[3].spells[7].description="耐久35秒。敌方在原三倍频率上再提高五倍；不再搜索四则最优解，而是从任一自机位置随机接向任意未封敌手，经随机算符作途经点。每条线伸出2秒，到达时让目标当前数字向目标数走1；同一目标可有多条线，封存后剩余线无害失效。咲夜向外发射十瓶药，离屏移除补发，不反弹。碰药后3秒有效战斗时间无法切线，保护0.8秒。BOMB复位敌方并随机封一只自机未封手，但本符仍需存活35秒。"
	return rows
static func fingerprint()->Dictionary:
	return {"id":EXTENSION,"phase":ENCOUNTERS[3].spells[7],"extraSpeed":PRESSURE_SPEED,"maxLines":MAX_LINES,"bomb":"one-seeded-random-unsealed-player-target-and-seal-global","potions":"ten-slots-outward-sakuya-v1"}
