class_name TnP10Content
extends RefCounted
## Explicit P0.10 mechanics; cultural starts/goals and the frozen P0.9 data stay intact.
const PRIOR = preload("tn_p09_content.gd")
const EXTENSION = "tn-live-reactor-lamp-timestop-1"
static var ENCOUNTERS: Array = _encounters()

static func _encounters() -> Array:
	var result: Array = PRIOR.ENCOUNTERS.duplicate(true)
	result[0].spells[3].description = "敌我双方各有一个亮源，只能从亮源开始；每次成功运算后轮换。封存不再可借，实手无合法路径时公开点亮公共1。"
	result[0].spells[5].description = "大片黑雾遮住未封存数字，鼠标光团照亮附近；已封存数字始终明示，不被黑雾遮挡。"
	result[1].spells[5].mechanics = ["liveReactor"]
	result[1].spells[5].mechanic = "liveReactor"
	result[1].spells[5].description = "空右手火球随她自己的行动冷却蓄热；到点未灭火则我方未封存手归0。直接拖飞行冰球到火球灭火，不经算符、不耗普通操作。冰球会撞断尚未提交的操作线。EASY/NORMAL两球、HARD三球、LUNATIC四球。"
	result[3].spells[1].mechanics = ["sakuyaLive"]
	result[3].spells[1].mechanic = "sakuyaLive"
	result[3].spells[1].description = "咲夜每第二次自身行动时停，从当前局面连续执行两次合法运算，不提前绑定或预告；两次按顺序显示，达标扣命后停止。"
	return result
