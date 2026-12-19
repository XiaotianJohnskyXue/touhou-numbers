extends Control
## One committed BOMB event, no numbers or clock mutations. Main owns its hold.
const FONT=preload("res://assets/fonts/ui.otf")
const GOLD=Color("ffe5a2")
const DURATION=1.10
const IMPACT_AT=.65
var _state: Dictionary={}
var _seen: Dictionary={}

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false);hide()

func play_event(event: Dictionary,actors: Dictionary,reduced: bool)->bool:
	if str(event.get("kind",""))!="bombUsed":return false
	var id:=str(event.get("id",""))
	if id.is_empty() or _seen.has(id):return false
	_seen[id]=true
	var snapshot: Dictionary=event.get("snapshot",{})
	var origin:=Vector2.ZERO
	var found:=false
	for unit: Dictionary in snapshot.get("playerUnits",[]):
		var unit_id:=str(unit.get("id",""))
		if actors.has(unit_id) and (not found or unit_id.contains("reimu")):
			var rect: Rect2=actors[unit_id].get("rect",Rect2())
			if rect.has_area():origin=rect.get_center();found=true
	var targets: Array[Dictionary]=[]
	for unit: Dictionary in snapshot.get("enemyUnits",[]):
		var unit_id:=str(unit.get("id",""))
		if actors.has(unit_id):
			var rect: Rect2=actors[unit_id].get("rect",Rect2())
			if rect.has_area():targets.append({"unitId":unit_id,"center":rect.get_center(),"radius":minf(rect.size.x,rect.size.y)*.37})
	_state={"id":id,"age":0.0,"origin":origin,"hasOrigin":found,"targets":targets,"reduced":reduced,"duration":DURATION,"impactAt":IMPACT_AT,"playerSeal":event.get("details",{}).get("playerSeal")}
	show();queue_redraw()
	return true

func advance(delta: float)->void:
	if _state.is_empty():return
	_state.age=float(_state.age)+delta
	if float(_state.age)>=DURATION:_state={};hide()
	queue_redraw()

func _draw()->void:
	if _state.is_empty():return
	var age: float=_state.age
	var reduced: bool=_state.reduced
	var fade:=clampf(age/.10,0,1)*clampf((DURATION-age)/.22,0,1)
	if reduced:fade=1.0
	# Black alpha dims the original colors; it never desaturates or samples the screen.
	draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.012,.028,.65*fade))
	var origin: Vector2=_state.origin
	if bool(_state.hasOrigin):
		draw_circle(origin,60,Color(GOLD,.08*fade))
		draw_arc(origin,40+(0.0 if reduced else 18*sin(clampf(age/IMPACT_AT,0,1)*PI)),0,TAU,64,Color(GOLD,.78*fade),3,true)
	for i in _state.targets.size():
		var target: Dictionary=_state.targets[i]
		var end: Vector2=target.center
		if reduced:
			_paper(end,0.0,1.0)
			draw_arc(end,float(target.radius),0,TAU,64,Color(GOLD,.85),3,true)
		elif bool(_state.hasOrigin) and age<IMPACT_AT:
			var travel:=clampf((age-.08)/(IMPACT_AT-.08),0,1)
			var bend: Vector2=(origin+end)*.5+Vector2((i%2*2-1)*80,-150-i*15)
			var at: Vector2=origin*(1-travel)*(1-travel)+bend*2*(1-travel)*travel+end*travel*travel
			var tangent: Vector2=(bend-origin)*(1-travel)+(end-bend)*travel
			for trail in 4:
				var back: Vector2=at-tangent.normalized()*float(trail)*16
				draw_circle(back,14-float(trail)*2,Color(GOLD,.12-float(trail)*.023))
			_paper(at,tangent.angle()+PI*.5,.95)
		else:
			var t:=clampf((age-IMPACT_AT)/(DURATION-IMPACT_AT),0,1)
			var radius:=22+float(target.radius)*t
			draw_circle(end,30+35*t,Color(GOLD,.20*(1-t)))
			draw_arc(end,radius,0,TAU,64,Color(GOLD,.95*(1-t)),5*(1-t)+1,true)
			for ray in 10:
				var d:=Vector2.from_angle(float(ray)*TAU/10)
				draw_line(end+d*(radius+4),end+d*(radius+25*(1-t)),Color(GOLD,.7*(1-t)),2,true)
	var title:="灵符 · 梦想封印"
	draw_string_outline(FONT,Vector2(size.x*.5-310,110),title,HORIZONTAL_ALIGNMENT_CENTER,620,36,5,Color(.06,.03,.08,fade))
	draw_string(FONT,Vector2(size.x*.5-310,110),title,HORIZONTAL_ALIGNMENT_CENTER,620,36,Color(GOLD,fade))


func _paper(at: Vector2,angle: float,alpha: float)->void:
	draw_set_transform(at,angle)
	draw_rect(Rect2(-13,-31,26,62),Color(1,.97,.83,alpha))
	draw_rect(Rect2(-13,-31,26,62),Color("cf354a"),false,2.0)
	draw_line(Vector2(-8,-22),Vector2(8,-22),Color("b92a42"),3,true)
	draw_line(Vector2(0,-17),Vector2(0,23),Color("b92a42"),3,true)
	for y in [-10,1,13]:draw_polyline(PackedVector2Array([Vector2(-7,y-4),Vector2(0,y),Vector2(7,y-4)]),Color("b92a42"),3,true)
	draw_set_transform(Vector2.ZERO)

func cancel_all()->void:
	_state={};hide();queue_redraw()

func debug_visual_state()->Dictionary:
	return {"active":visible,"state":_state.duplicate(true),"seenCount":_seen.size(),"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"selfProcessing":is_processing(),"desaturates":false}

func reset_session() -> void:
	cancel_all()
	_seen.clear()
