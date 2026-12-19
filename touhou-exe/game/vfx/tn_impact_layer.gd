class_name TnImpactLayer
extends Control
const STATUS=preload("res://vfx/tn_status_symbols.gd")
## Public-event presentation only. Never changes a number, cooldown, or RNG state.
## Main owns all simulation holds; this layer only draws the already committed event.

const BOMB_STAGE=preload("res://vfx/tn_bomb_stage.gd")
const MEMORY_SPARK = preload("res://vfx/tn_memory_spark.gd")
const TIME_STOP = preload("res://vfx/tn_time_stop_stage.gd")
const FONT = preload("res://assets/fonts/ui.otf")
const BEAM := preload("res://vfx/tn_beam_style.gd")
const CYAN := Color("9fe8ef")
const GOLD := Color("ffe0a0")
const ROSE := Color("f6a0c1")
var _bomb: Control
var _bursts: Array[Dictionary] = []
var _banner: Dictionary = {}
var _life_badge:Dictionary={}
var _takeover: Dictionary = {}
var _shake_age := 1.0
var _shake_strength := 0.0
var _reduced := false
var _flash: ColorRect
var _flash_age := 1.0
var _time_stop: Control
var _last_event: Dictionary = {}
var _memory: Control
var _delayed_hits: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 0.0;
void fragment() {
    vec3 original = texture(scene, SCREEN_UV).rgb;
    COLOR = vec4(mix(original, vec3(1.0) - original, strength), 1.0);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	_flash.material = material
	_flash.visible = false
	add_child(_flash)
	_time_stop = Control.new()
	_time_stop.set_script(TIME_STOP)
	add_child(_time_stop)
	_memory=Control.new()
	_memory.set_script(MEMORY_SPARK)
	add_child(_memory)
	_bomb=Control.new()
	_bomb.set_script(BOMB_STAGE)
	add_child(_bomb)

func play_event(event: Dictionary, rects: Dictionary, operators: Dictionary, reduced: bool, actor_visuals: Dictionary = {}) -> void:
	_reduced = reduced
	var bomb_started: bool=_bomb.call("play_event",event,actor_visuals,reduced) if is_instance_valid(_bomb) else false
	if str(event.get("kind",""))=="bombUsed" and not bomb_started:return
	if is_instance_valid(_time_stop):
		_time_stop.call("play_event", event, rects, operators, reduced, actor_visuals)
	if is_instance_valid(_memory):_memory.call("play_event",event,rects,actor_visuals,reduced)
	var kind := str(event.get("kind", ""))
	var details: Dictionary = event.get("details", {})
	var extra: bool = str(event.get("snapshot", {}).get("run", {}).get("campaign", "main")) == "extra"
	_last_event = {"kind":kind, "id":event.get("id"), "details":details.duplicate(true)}
	match kind:
		"playerOperate", "enemyOperate":
			var sealed: bool = details.get("sealed") == true and not bool(details.get("concealed", false))
			# Ordinary source/target light is drawn together by FxLayer's beam.
			if kind=="enemyOperate" and details.get("mode","")=="converge":
				_burst(str(details.get("target","")),rects,GOLD if sealed else CYAN,sealed)
			elif kind=="enemyOperate" and details.has("step"):
				_delayed_hits.append({"wait":.62,"target":str(details.get("target","")),"rects":rects,"sealed":sealed,"strength":4.5 if sealed else 2.2})
			else:
				if sealed:_burst(str(details.get("target", "")), rects, GOLD, true)
				_shake(4.5 if sealed else 2.2)
		"bombUsed":
			# One volley hits portraits at .65 s; no immediate hand explosion.
			_delayed_hits.append({"wait":.65,"target":"","rects":{},"sealed":false,"strength":5.0})
			var player_seal:Variant=details.get("playerSeal")
			if player_seal is Dictionary and rects.has(str(player_seal.get("id",""))):
				_delayed_hits.append({"wait":.65,"target":str(player_seal.id),"rects":rects,"sealed":true,"strength":0.0,"selfSeal":true})
		"unconsciousTakeover":
			var action: Dictionary = details.get("action", {})
			var source := str(action.get("source", ""))
			var target := str(action.get("target", ""))
			var op := str(action.get("op", ""))
			var points := PackedVector2Array()
			if rects.has(source) and operators.has(op) and rects.has(target):
				points = PackedVector2Array([rects[source].get_center(), operators[op].get_center(), rects[target].get_center()])
			var snapshot: Dictionary = event.get("snapshot", {})
			var formula := _source_caption(source, snapshot) + "  →  " + _symbol(op) + "  →  " + _source_caption(target, snapshot)
			var origin:=Vector2(size.x*.65,size.y*.24)
			var destination:=Vector2(size.x*.5,size.y*.66)
			if not extra and actor_visuals.has("koishi"):origin=actor_visuals.koishi.rect.get_center()
			for unit:Dictionary in snapshot.get("enemyUnits",[]):
				if str(unit.get("character",""))=="koishi" or extra:
					var body:Dictionary=actor_visuals.get(str(unit.get("id","")),{})
					if body.has("rect"):origin=body.rect.get_center()
			for unit:Dictionary in snapshot.get("playerUnits",[]):
				var body:Dictionary=actor_visuals.get(str(unit.get("id","")),{})
				if body.has("rect"):destination=body.rect.get_center();break
			_takeover = {"age":0.0, "duration":1.65, "points":points, "op":op, "source":source, "target":target,"origin":origin,"destination":destination}

		"scoreExtend":
			_life_badge={"age":0.0,"gain":true,"amount":int(details.get("amount",1))}
		"lifeLost":
			var snapshot: Dictionary = event.get("snapshot", {})
			var lives := int(snapshot.get("run", {}).get("lives", 0))
			var name := _unit_name(str(details.get("unitId", "")), snapshot)
			var reason := name + "的全部目标已封存"
			if str(details.get("unitId",""))=="cursor" and not str(details.get("reason","")).is_empty():reason=str(details.reason)
			var recovery := "BOMB 补至 3 · 演出期间双方计时暂停" if lives > 0 else "本次旅程结束"
			_life_badge={"age":0.0,"gain":false,"amount":1}
			_shake(9.0)
			_flash_age = 0.0
			_flash.visible = not reduced
		"spellResult":
			var bonus:bool=details.get("bonus",false) or details.get("reason","")=="bonus"
			var card: bool = not bonus and str(details.get("kind", details.get("phaseKind",""))) == "spell"
			var survival: bool = str(details.get("reason","")) == "survival"
			var time_clear: bool = survival or str(details.get("reason","")) == "timeout"
			var captured: bool = bool(details.get("capture",false))
			var defeat: bool = str(details.get("reason","")) == "defeat"
			var failed: bool = card and not captured
			var title := "BONUS CLEAR · 钱袋满满" if bonus else "SPELL CARD GET · 符卡获取" if captured else "TIME CLEAR · 坚持到最后" if time_clear else "SPELL CARD FAILED · 获取失败" if failed else "CHALLENGE FAILED · 本段未通过" if defeat else "NON SPELL CLEAR · 非符突破"
			var explanation := "通过分 ＋%d   /   符卡奖励 ＋%d" % [int(details.get("baseClearAward",0)),int(details.get("captureAward",0))] if card else "阶段通过分 ＋%d" % int(details.get("baseClearAward",0))
			if bonus:
				explanation="钱币 %d 枚  ·  币分 %d\n时间到，本轮加分结束"%[int(details.get("coinCount",0)),int(details.get("coinAward",0))]
			elif failed:
				var reasons: PackedStringArray = []
				for reason: Variant in details.get("failureReasons",[]):
					reasons.append(str({"bomb":"使用 BOMB","bombUsed":"使用 BOMB","lifeLost":"掉残","life_lost":"掉残","defeat":"生命耗尽","legacyUnscored":"旧版未计分","timeout":"超时"}.get(str(reason),str(reason))))
				if time_clear and not survival and not "超时" in reasons: reasons.append("超时")
				explanation += ("\n16 秒耐久完成" if survival else "") + "\n符卡获取失败" + (" · " + " / ".join(reasons) if not reasons.is_empty() else "")
			else:
				explanation += "\n生命耗尽，本阶段未完成" if defeat else "\n16 秒耐久完成 · 无掉残、无 BOMB" if survival and captured else "\n时间到达上限，进入下一阶段" if time_clear else "\n本阶段目标完成"
			title="BONUS" if bonus else "SPELL CARD GET" if captured else "SPELL CARD FAILED" if failed else "TIME CLEAR" if time_clear else "CLEAR"
			explanation="＋%s"%str(int(details.get("baseClearAward",0))+int(details.get("captureAward",0)))
			if bonus:explanation="◉ %d   ·   %d"%[int(details.get("coinCount",0)),int(details.get("coinAward",0))]
			_set_banner(title,explanation,1.35,GOLD if captured or bonus else CYAN if time_clear else ROSE if failed else GOLD)
		"spellBreak":
			# Score settlement already explains capture vs survival; never claim
			# a timeout filled every hand. The break only supplies impact feedback.
			if str(details.get("reason","")) not in ["timeout","survival"]: _shake(6.0)
		"stageClear":
			_set_banner("STAGE CLEAR", "", .90, GOLD)
		"timeStopStart":
			_banner = {} # Time-stop foreground owns its readable sequential formula panel.
		"nuclearExplosion":
			if not bool(details.get("cancelled",false)):_shake(7.0)
		"reactorQuenched", "nuclearExtinguish":
			pass # Existing fireball/steam overlay owns the physical outcome.
		"potionCollision":
			_shake(6.0) # Bottle burst, number rings and cursor lock already render it.
		"poisonApplied":
			_burst(str(details.get("target", "")), rects, Color("c1a5ff"), true)
		"memoryLaser":
			if not bool(details.get("cancelled",false)):
				_delayed_hits.append({"wait":.65,"target":str(details.get("target","")),"rects":rects,"sealed":true,"strength":10.0})
		"laevatein", "ripple":
			if not bool(details.get("cancelled", false)):
				_burst(str(details.get("target", "")), rects, ROSE, true)
				_shake(5.0)
		"draw":
			_set_banner("TIME", "", .85, CYAN)
	queue_redraw()

func _source_caption(id: String, snapshot: Dictionary) -> String:
	for owner: String in ["playerUnits", "enemyUnits"]:
		for unit: Dictionary in snapshot.get(owner, []):
			for hand: Dictionary in unit.get("hands", []):
				if str(hand.get("id", "")) == id:
					var value := "？" if bool(hand.get("hidden", false)) or hand.get("value") == null else str(hand.value)
					return str(unit.get("name", "")) + "·" + str(hand.get("label", "")) + " " + value
	for source: Dictionary in snapshot.get("sources", []):
		if str(source.get("id", "")) == id:
			return str(source.get("label", "公共借数")) + " " + str(source.get("value", "？"))
	return "公开数字"

func _unit_name(id: String, snapshot: Dictionary) -> String:
	for unit: Dictionary in snapshot.get("enemyUnits", []):
		if str(unit.get("id", "")) == id:
			return str(unit.get("name", "敌方"))
	return "敌方角色"

func _symbol(op: String) -> String:
	return str({"add":"＋", "sub":"−", "mul":"×", "div":"÷"}.get(op, "运算"))

func _set_banner(title: String, explanation: String, duration: float, color: Color, upper: bool = false) -> void:
	_bursts.clear()
	_banner = {"title":title, "explanation":explanation, "duration":duration, "age":0.0, "color":color, "upper":upper}

func _burst(id: String, rects: Dictionary, color: Color, sealed: bool) -> void:
	if not rects.has(id):
		return
	var rect: Rect2 = rects[id]
	_bursts.append({"center":rect.get_center(), "radius":minf(rect.size.x, rect.size.y) * 0.42, "color":color, "age":0.0, "duration":0.42 if sealed else 0.26, "sealed":sealed})

func gate_feedback(op: String, rects: Dictionary, reduced: bool) -> void:
	_reduced = reduced
	_burst(op, rects, CYAN, false)

func _shake(strength: float) -> void:
	_shake_age = 0.0
	_shake_strength = 0.0 if _reduced else strength

func shake_offset() -> Vector2:
	if _reduced or _shake_age >= 0.18:
		return Vector2.ZERO
	var decay := pow(1.0 - _shake_age / 0.18, 2.0)
	return Vector2(sin(_shake_age * 142.0), cos(_shake_age * 109.0)) * _shake_strength * decay

func _process(delta: float) -> void:
	if is_instance_valid(_bomb):_bomb.call("advance",delta)
	if is_instance_valid(_memory):_memory.call("advance",delta)
	for hit: Dictionary in _delayed_hits:hit.wait-=delta
	for index in range(_delayed_hits.size()-1,-1,-1):
		var hit: Dictionary=_delayed_hits[index]
		if float(hit.wait)<=0:
			if bool(hit.sealed):
				_burst(str(hit.target),hit.rects,GOLD,true)
				if bool(hit.get("selfSeal",false)) and not _bursts.is_empty():_bursts[-1]["selfSeal"]=true;_bursts[-1].duration=.85
			if float(hit.strength)>0:_shake(float(hit.strength))
			_delayed_hits.remove_at(index)
	if is_instance_valid(_time_stop):
		_time_stop.call("advance", delta)
	_shake_age += delta
	_flash_age += delta
	if _flash.visible:
		# One brief inversion, never a repeating strobe.
		var strength := maxf(0.0, 1.0 - _flash_age / 0.10)
		(_flash.material as ShaderMaterial).set_shader_parameter("strength", strength * 0.85)
		_flash.visible = strength > 0.0 and not _reduced
	for burst: Dictionary in _bursts:
		burst.age += delta
	_bursts = _bursts.filter(func(burst: Dictionary) -> bool: return burst.age < burst.duration)
	if not _life_badge.is_empty():
		_life_badge.age+=delta
		if _life_badge.age>=1.15:_life_badge={}
	if not _banner.is_empty():
		_banner.age += delta
		if _banner.age >= _banner.duration:
			_banner = {}
	if not _takeover.is_empty():
		_takeover.age += delta
		if _takeover.age >= _takeover.duration:
			_takeover = {}
	queue_redraw()

func _draw() -> void:
	for burst: Dictionary in _bursts:
		var t := clampf(float(burst.age) / float(burst.duration), 0.0, 1.0)
		var center: Vector2 = burst.center
		var radius := float(burst.radius) + (0.0 if _reduced else 35.0 * (1.0 - pow(1.0-t, 3)))
		var color := Color(burst.color, (1.0-t) * 0.9)
		draw_arc(center, radius, 0, TAU, 64, color, 4.0 if burst.sealed else 2.5, true)
		if bool(burst.get("selfSeal",false)):
			draw_arc(center,radius+12,0,TAU,48,Color(GOLD,(1-t)*.85),8,true)
		if not _reduced:
			for index: int in 12:
				var direction := Vector2.from_angle(float(index) * TAU / 12.0)
				draw_line(center + direction * (radius+5), center + direction * (radius+5 + (1.0-t)*21.0), color, 2.0, true)
	if not _takeover.is_empty():
		var points: PackedVector2Array = _takeover.points
		var age:float=_takeover.age
		var origin:Vector2=_takeover.origin
		var end:Vector2=_takeover.destination
		var t:=clampf(age/.55,0,1)
		var bend:Vector2=(origin+end)*.5+Vector2(100,-70)
		var at:Vector2=origin*(1-t)*(1-t)+bend*2*(1-t)*t+end*t*t
		if age<.55:
			for trail:int in 7:
				var back:=maxf(0,t-trail*.035)
				var spot:Vector2=origin*(1-back)*(1-back)+bend*2*(1-back)*back+end*back*back
				draw_circle(spot,24-trail*2,Color(ROSE,.22-trail*.025))
			draw_circle(at,21,Color("d34b9d"))
			draw_arc(at,23,0,TAU,32,Color("ffbdf1"),4,true)
			draw_circle(at,11,Color("fff1fb"))
		else:
			var impact:=clampf((age-.55)/.5,0,1)
			draw_circle(end,60,Color(ROSE,.22*(1-impact)))
			draw_arc(end,28+90*impact,0,TAU,48,Color(ROSE,1-impact),7,true)
		if points.size() == 3 and age>=.68:
			BEAM.paint(self, points, ROSE, (age-.68) / .57, {
				"reduced":_reduced, "sourceRadius":43.0, "targetRadius":43.0})
	if not _life_badge.is_empty():
		var t:float=clampf(float(_life_badge.age)/1.15,0,1)
		var gain:bool=_life_badge.gain
		var center:=Vector2(size.x*.5,size.y*.39)
		var alpha:float=clampf((1-t)*3,0,1)
		var color:=Color(GOLD if gain else ROSE,alpha)
		draw_circle(center,102,Color(color,.12*alpha))
		draw_arc(center,90+(0 if _reduced else 24*t),0,TAU,64,color,4,true)
		STATUS.heart(self,center,64,color,0 if gain else (8 if _reduced else 5+18*t))
		var number:=("＋" if gain else "−")+str(_life_badge.amount)
		draw_string_outline(FONT,center+Vector2(-70,105),number,HORIZONTAL_ALIGNMENT_CENTER,140,38,5,Color(.05,.025,.08,alpha))
		draw_string(FONT,center+Vector2(-70,105),number,HORIZONTAL_ALIGNMENT_CENTER,140,38,color)
	if not _banner.is_empty():
		var width:=minf(640,size.x-80)
		var box:=Rect2(Vector2((size.x-width)*.5,size.y*.34),Vector2(width,104))
		var color:Color=_banner.color
		draw_style_box(_panel(color),box)
		draw_string(FONT,box.position+Vector2(18,42),str(_banner.title),HORIZONTAL_ALIGNMENT_CENTER,width-36,32,color)
		draw_string(FONT,box.position+Vector2(18,82),str(_banner.explanation),HORIZONTAL_ALIGNMENT_CENTER,width-36,28,Color("f4f1e6"))

func _compact_banner_box()->Rect2:
	return Rect2(Vector2(24,maxf(280,size.y-250)),Vector2(minf(540,size.x*.42),92))

func _panel(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035,0.045,0.08,0.95)
	style.border_color = Color(color,0.8)
	style.set_border_width_all(2)
	style.border_width_left = 7
	style.set_corner_radius_all(10)
	return style

func set_memory_portrait(texture: Texture2D) -> void:
	if is_instance_valid(_memory):_memory.call("set_portrait",texture)

func cancel_all() -> void:
	if is_instance_valid(_bomb):_bomb.call("cancel_all")
	_delayed_hits=[]
	if is_instance_valid(_memory):_memory.call("cancel_all")
	if is_instance_valid(_time_stop):
		_time_stop.call("cancel_all")
	_bursts.clear()
	_banner = {}
	_life_badge={}
	_takeover = {}
	_shake_age = 1.0
	_flash_age = 1.0
	if is_instance_valid(_flash):
		_flash.visible = false
	queue_redraw()

func debug_visual_state() -> Dictionary:
	return {"bomb":_bomb.call("debug_visual_state") if is_instance_valid(_bomb) else {},"memorySpark":_memory.call("debug_visual_state") if is_instance_valid(_memory) else {},"delayedHits":_delayed_hits.size(),"timeStop":_time_stop.call("debug_visual_state") if is_instance_valid(_time_stop) else {},"event":_last_event.duplicate(true), "banner":_banner.duplicate(true), "lifeBadge":_life_badge.duplicate(true), "takeover":_takeover.duplicate(true), "reduced":_reduced, "inversionVisible":is_instance_valid(_flash) and _flash.visible, "shake":shake_offset(), "burstCount":_bursts.size()}

func reset_session() -> void:
	cancel_all()
	_last_event = {}
	for layer: Control in [_bomb, _memory, _time_stop]:
		if is_instance_valid(layer):
			layer.call("reset_session")
