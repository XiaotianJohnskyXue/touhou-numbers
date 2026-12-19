extends Control
## Public spell positions only. Main/FxLayer owns time; no own process or input.
const FONT=preload("res://assets/fonts/ui.otf")
const ICE=Color("b8efff")
const HOT=Color("ff8c42")
var _age: float=0.0
var _reduced: bool=false
var _operators: Dictionary={}
var _hands: Dictionary={}
var _frozen: Array=[]
var _fire: String=""
var _fires:Array=[]
var _bottle_panel:StyleBoxFlat
var _fire_bonus: bool=false
var _ice_hand: String=""
var _poison: String=""
var _lamp: String=""
var _extinguished_cycle: int=-2
var _flame_panel: StyleBoxFlat

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func show_spell(spell: Dictionary,hands: Dictionary,operators: Dictionary,reduced: bool)->void:
	_hands=hands.duplicate();_operators=operators.duplicate();_reduced=reduced
	_frozen=spell.get("blockedOps",[]).duplicate()
	_fire=str(spell.get("nuclear",{}).get("fireOp",""))
	_fires=spell.get("nuclear",{}).get("fireOps",[_fire] if not _fire.is_empty() else []).duplicate()
	_fire_bonus=not bool(spell.get("nuclear",{}).get("requiresExtinguish",false))
	_ice_hand=str(spell.get("nuclear",{}).get("iceSourceId",""))
	if not spell.get("nuclear",{}).is_empty() and int(spell.nuclear.get("cycle",-1))==_extinguished_cycle:
		_fire="";_fires=[];_ice_hand=""
	_poison=str(spell.get("poison",{}).get("sourceId",""))
	_lamp="" # P10 guidance overlay owns both bright sources and arrows.
	queue_redraw()

func advance(delta: float)->void:
	if not _reduced:
		_age+=delta
		if not _fire.is_empty() or not _poison.is_empty():queue_redraw()

func clear_marks()->void:
	_frozen=[];_fire="";_fires=[];_ice_hand="";_poison="";_lamp=""
	_extinguished_cycle=-2
	queue_redraw()

func show_extinguished(cycle: int)->void:
	_extinguished_cycle=cycle
	_fire="";_fires=[];_ice_hand=""
	queue_redraw()

func _draw()->void:
	for op: Variant in _frozen:
		if _operators.has(str(op)):_ice_block(_operators[str(op)],false)
	for op:String in _fires:
		if _operators.has(op):_flame_gate(_operators[op],op)
	if _hands.has(_ice_hand):_ice_block(_hands[_ice_hand],true)
	if _hands.has(_poison):_medicine(_hands[_poison])
	if _hands.has(_lamp):
		var r: Rect2=_hands[_lamp]
		draw_arc(r.get_center(),r.size.x*0.56,-PI*0.8,PI*0.8,64,Color(1,.88,.46,.8),3,true)

func _ice_block(rect: Rect2,round_hand: bool)->void:
	var r:=rect.grow(5)
	var c:=r.get_center()
	var shape: PackedVector2Array
	if round_hand:
		shape=PackedVector2Array()
		for i in 9:shape.append(c+Vector2.from_angle(TAU*i/8.0+PI/8)*r.size*.51)
	else:
		shape=PackedVector2Array([r.position+Vector2(9,-6),Vector2(r.end.x-10,r.position.y-3),Vector2(r.end.x+7,r.position.y+14),r.end+Vector2(-3,5),Vector2(r.position.x+5,r.end.y+7),r.position+Vector2(-7,18)])
	draw_colored_polygon(shape,Color(.47,.81,1,.21))
	var closed:=shape.duplicate();closed.append(shape[0])
	draw_polyline(closed,Color(.55,.88,1,.40),8,true)
	draw_polyline(closed,ICE,2.8,true)
	for i in 4:
		var x: float=r.position.x+r.size.x*(.14+.24*i)
		var length: float=12+float((i*7)%15)
		draw_colored_polygon(PackedVector2Array([Vector2(x-5,r.end.y),Vector2(x+5,r.end.y),Vector2(x+1,r.end.y+length)]),Color(.74,.93,1,.8))
	# Facets stay along edges so arithmetic glyphs and values remain readable.
	draw_polyline(PackedVector2Array([r.position+Vector2(8,r.size.y*.5),r.position+Vector2(r.size.x*.17,10),r.position+Vector2(r.size.x*.36,5)]),Color(1,1,1,.85),1.6,true)
	draw_polyline(PackedVector2Array([Vector2(r.end.x-5,r.position.y+r.size.y*.25),r.end-Vector2(15,12),r.end-Vector2(r.size.x*.29,4)]),Color(1,1,1,.6),1.5,true)
	var s:=Vector2(r.position.x+16,r.position.y+15)
	for i in 3:
		var direction:=Vector2.from_angle(PI*i/3.0)*8
		draw_line(s-direction,s+direction,ICE,1.8,true)

func _flame_gate(rect: Rect2,op:String)->void:
	var r:=rect.grow(6)
	var t:=0.0 if _reduced else _age
	# One bounded flame silhouette, no particles/nodes or full-screen blur.
	for i in range(5,0,-1):draw_rect(r.grow(float(i)*6),Color(1,.27,.025,.028*float(6-i)),false,6)
	for i in range(4,0,-1):draw_circle(r.get_center(),r.size.x*.48+i*7,Color(1,.22,.015,.028*float(5-i)))
	for i in 15:
		var x: float=r.position.x+r.size.x*(float(i)+.5)/15.0
		var sway:=sin(t*4.3+i*1.9)*10
		var height:=76.0+28*sin(t*4.1+i*2.5)
		var foot:=Vector2(x,r.end.y-4)
		# Draw around both edges, keeping the arithmetic glyph in a dark readable core.
		if i>4 and i<10:foot.y=r.position.y+9;height*=.65
		var points:=PackedVector2Array([foot+Vector2(-12,2),foot+Vector2(-10,-height*.5),foot+Vector2(sway,-height),foot+Vector2(8,-height*.58),foot+Vector2(13,2)])
		draw_colored_polygon(points,Color(1,.29,.05,.72))
		draw_colored_polygon(PackedVector2Array([foot+Vector2(-4,1),foot+Vector2(sway*.45,-height*.61),foot+Vector2(5,1)]),Color(1,.79,.24,.93))
	draw_style_box(_flame_core(),Rect2(rect.get_center()-Vector2(21,23),Vector2(42,46)))
	draw_string(FONT,rect.get_center()+Vector2(-21,13),str({"add":"＋","sub":"−","mul":"×","div":"÷"}.get(op,"")),HORIZONTAL_ALIGNMENT_CENTER,42,32,Color("fff2cb"))
	# Small rim sparks, no flicker/strobe and no obstruction over operator glyph.
	for i in 5:
		var y: float=fmod(t*18+i*9,39)
		draw_circle(Vector2(r.position.x+9+i*r.size.x/5.0,r.position.y-y),1.8,Color(1,.76,.35,.65*(1-y/45)))
	if not _fire_bonus:return
	var badge:=Rect2(Vector2(r.end.x-34,r.position.y-20),Vector2(38,24))
	draw_rect(badge,Color(.24,.07,.015,.95),true)
	draw_rect(badge,Color(1,.56,.21,.9),false,1.5)
	draw_string(FONT,badge.position+Vector2(4,18),"+1",HORIZONTAL_ALIGNMENT_CENTER,30,17,Color("ffe4aa"))

func _flame_core()->StyleBoxFlat:
	if _flame_panel==null:
		_flame_panel=StyleBoxFlat.new()
		_flame_panel.bg_color=Color(.12,.035,.012,.94);_flame_panel.set_corner_radius_all(14)
	return _flame_panel

func _medicine(rect: Rect2)->void:
	var c:=Vector2(rect.end.x-8,rect.position.y+6)
	var pulse:=1.0 if _reduced else .86+.14*sin(_age*3.2)
	for i in range(4,0,-1):draw_circle(c,13+i*6,Color(.61,.38,1,.028*pulse*float(5-i)))
	var body:=Rect2(c-Vector2(10,5),Vector2(20,27))
	draw_style_box(_bottle_style(),body)
	draw_rect(Rect2(body.position+Vector2(3,12),Vector2(14,12)),Color(.64,.94,.53,.84))
	draw_rect(Rect2(c+Vector2(-5,-13),Vector2(10,9)),Color(.65,.82,.94,.95))
	draw_rect(Rect2(c+Vector2(-7,-17),Vector2(14,5)),Color("e6cf9a"))
	draw_line(c+Vector2(-5,8),c+Vector2(5,8),Color(1,1,1,.92),2)
	draw_line(c+Vector2(0,3),c+Vector2(0,13),Color(1,1,1,.92),2)
	draw_arc(rect.get_center(),rect.size.x*.54,0,TAU,80,Color(.71,.55,.95,.64),2,true)

func _bottle_style()->StyleBoxFlat:
	if _bottle_panel==null:
		_bottle_panel=StyleBoxFlat.new()
		_bottle_panel.bg_color=Color(.18,.12,.29,.94);_bottle_panel.border_color=Color("d1b6f7")
		_bottle_panel.set_border_width_all(2);_bottle_panel.set_corner_radius_all(5)
	return _bottle_panel

func debug_visual_state()->Dictionary:
	return {"frozenOps":_frozen.duplicate(),"fireOp":_fire,"fireOps":_fires.duplicate(),"fireBonus":_fire_bonus,"iceHand":_ice_hand,"poisonHand":_poison,"lampHand":_lamp,"operatorCount":_operators.size(),"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"reduced":_reduced,"age":_age}
