extends Control
## Six conspicuous, paired gates. All coordinates are actual clickable controls.
const STYLE=preload("res://vfx/tn_portal_style.gd")
const FONT=preload("res://assets/fonts/ui.otf")
var _gates: Array[Dictionary]=[]
var _key: Array=[]
var _phase:=0.0
var _reduced:=false
var geometry_builds:=0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible=false;set_process(false)

func sync(portals: Dictionary,hands: Dictionary,operators: Dictionary,reduced: bool)->void:
	if not portals.get("active",false):clear();return
	var next: Array=[]
	for pair: Dictionary in portals.get("pairs",[]):
		next.append(pair)
		for token: String in pair.get("ends",[]):next.append(_rect(token,hands,operators))
	_reduced=reduced
	if next!=_key:
		_key=next.duplicate(true);_gates.clear();geometry_builds+=1
		for pair: Dictionary in portals.get("pairs",[]):
			var ends: Array=pair.get("ends",[])
			if ends.size()!=2:continue
			for i: int in 2:
				var rect:=_rect(str(ends[i]),hands,operators)
				if rect.size.x<=0 or rect.size.y<=0:continue
				_gates.append({"rect":rect.grow_individual(7,7,7,0),"pairId":str(pair.id),"index":i+1,"exitIndex":2-i,"token":str(ends[i]),"exit":str(ends[1-i]),"color":STYLE.color(str(pair.color))})
	visible=not _gates.is_empty();set_process(visible and not reduced);queue_redraw()

func clear()->void:
	visible=false;set_process(false);_key.clear();_gates.clear()

func _rect(token: String,hands: Dictionary,operators: Dictionary)->Rect2:
	if token.begins_with("hand:"):return hands.get(token.trim_prefix("hand:"),Rect2())
	if token.begins_with("op:"):return operators.get(token.trim_prefix("op:"),Rect2())
	return Rect2()

func _process(delta: float)->void:
	_phase=fposmod(_phase+delta,60);queue_redraw()

func _draw()->void:
	for gate: Dictionary in _gates:
		var r: Rect2=gate.rect;var c: Color=gate.color
		var corners:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y),r.position])
		draw_polyline(corners,Color(.03,.015,.06,.9),11,true)
		# Full-width side/top glow; stop its lower spill before actor captions.
		# The closed bottom keeps the same bright core with a tighter glow.
		var upper:=PackedVector2Array([Vector2(r.position.x,r.end.y-7),r.position,Vector2(r.end.x,r.position.y),Vector2(r.end.x,r.end.y-7)])
		draw_polyline(upper,Color(c,.15),27,true)
		draw_polyline(upper,Color(c,.36),16,true)
		draw_line(Vector2(r.position.x,r.end.y),r.end,Color(c,.28),14,true)
		draw_polyline(corners,c,5.5,true)
		draw_polyline(corners,Color(c.lerp(Color.WHITE,.72),.95),1.6,true)
		# Numbered, directional labels remain readable without color perception.
		var title: String="%s%d → %s%d"%[gate.pairId,gate.index,gate.pairId,gate.exitIndex]
		var w:=minf(r.size.x,132)
		var tag:=Rect2(Vector2(r.get_center().x-w*.5,r.position.y-24),Vector2(w,25))
		draw_rect(tag,Color(.025,.015,.055,.98));draw_rect(tag,c,false,2)
		draw_string(FONT,tag.position+Vector2(6,19),title,HORIZONTAL_ALIGNMENT_CENTER,w-12,17,c)
		# A second small badge explains mixed number/operator pairs at a glance.
		if str(gate.exit).begins_with("op:"):
			var symbol: String={"add":"＋","sub":"−","mul":"×","div":"÷"}.get(str(gate.exit).trim_prefix("op:"),"")
			var p:=r.position+Vector2(19,25)
			draw_circle(p,17,Color(.035,.02,.07,.96));draw_arc(p,17,0,TAU,24,c,2,true)
			draw_string(FONT,p+Vector2(-12,9),symbol,HORIZONTAL_ALIGNMENT_CENTER,24,24,c)
		if not _reduced:
			for i: int in 2:
				var t:=fposmod(_phase*.21+float(i)*.5,1)
				var p:=_perimeter(r,t)
				draw_circle(p,7,Color(c,.3),true,-1,true);draw_circle(p,3,Color.WHITE,true,-1,true)

func _perimeter(r: Rect2,t: float)->Vector2:
	var distance:=t*2*(r.size.x+r.size.y)
	if distance<=r.size.x:return r.position+Vector2(distance,0)
	distance-=r.size.x
	if distance<=r.size.y:return Vector2(r.end.x,r.position.y+distance)
	distance-=r.size.y
	if distance<=r.size.x:return r.end-Vector2(distance,0)
	return Vector2(r.position.x,r.end.y-(distance-r.size.x))
