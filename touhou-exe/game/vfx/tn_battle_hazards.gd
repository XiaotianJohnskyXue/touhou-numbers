extends Control
## Read-only geometry for the reactor's public moving ice. Main owns effective time,
## input, commands and collision consequences; this node never edits a snapshot.
const ETERNITY=preload("tn_eternity_hazards.gd")
var _eternal: Control
const FONT=preload("res://assets/fonts/ui.otf")
var _nuclear: Dictionary={}
var _hands: Dictionary={}
var _bounds:=Rect2()
var _balls: Array[Dictionary]=[]
var _previous: Dictionary={}
var _fire:=Vector2.ZERO
var _fire_radius:=36.0
var _now_ms:=0.0
var _reduced:=false
var _age:=0.0
var _drag_id: String=""
var _drag_point:=Vector2.ZERO
var _breaks: Array[Dictionary]=[]
var _react: Dictionary={}
var _seen: Dictionary={}
var _ice_signature: int=-1
var _reactor_dirty:=true
var _reset_ball_previous:=true
var _last_reactor_ms: float=-1.0
var reactor_position_updates:=0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	_eternal=Control.new();_eternal.set_script(ETERNITY);add_child(_eternal)

func sync_snapshot(snapshot: Dictionary,hands: Dictionary,bounds: Rect2,reduced: bool=false,actors: Dictionary={})->void:
	if is_instance_valid(_eternal):_eternal.call("sync_snapshot",snapshot,hands,bounds,reduced,actors)
	var eternal_active:bool=is_instance_valid(_eternal) and bool(_eternal.visible)
	var previous_cycle:=int(_nuclear.get("cycle",-1))
	_nuclear=snapshot.get("spell",{}).get("nuclear",{})
	_hands=hands;_bounds=bounds;_reduced=reduced
	if str(_nuclear.get("mode",""))!="reactor":
		_balls=[];_previous={};_drag_id="";_ice_signature=-1;_last_reactor_ms=-1
		_now_ms=float(snapshot.get("timing",{}).get("nowMs",0));visible=eternal_active;queue_redraw();return
	show()
	if previous_cycle!=int(_nuclear.get("cycle",-1)):_drag_id="";_previous={}
	var hand_id:=str(_nuclear.get("fireHandId",""))
	_fire=_hands[hand_id].get_center() if _hands.has(hand_id) else Vector2(-1000,-1000)
	var balls:Array=_nuclear.get("iceBalls",[])
	var signature:int=hash([balls,_bounds,int(_nuclear.get("cycle",0))])
	if signature!=_ice_signature:
		_ice_signature=signature;_balls=[];_reset_ball_previous=true
		for ball:Dictionary in balls:
			var origin:Array=ball.get("origin",[.5,.5]);var velocity:Array=ball.get("velocity",[0,0])
			_balls.append({"id":str(ball.get("id","")),"origin":Vector2(float(origin[0]),float(origin[1])),"velocity":Vector2(float(velocity[0]),float(velocity[1])),"startedAtMs":float(ball.get("startedAtMs",snapshot.get("timing",{}).get("nowMs",0))),"position":Vector2.ZERO,"previous":Vector2.ZERO,"radius":27.0,"cycle":int(_nuclear.get("cycle",0))})
	_reactor_dirty=true
	_update_reactor(float(snapshot.get("timing",{}).get("nowMs",0)))
	if not _drag_id.is_empty() and not _balls.any(func(ball:Dictionary)->bool:return str(ball.id)==_drag_id):_drag_id=""

func _update_reactor(now_ms:float)->void:
	_now_ms=now_ms
	if str(_nuclear.get("mode",""))!="reactor":return
	if is_equal_approx(_last_reactor_ms,now_ms) and not _reactor_dirty:return
	var advanced:=not is_equal_approx(_last_reactor_ms,now_ms)
	_reactor_dirty=false;_last_reactor_ms=now_ms
	_fire_radius=35.0+_progress()*64.0
	for ball:Dictionary in _balls:
		var elapsed:=maxf(0,now_ms-float(ball.startedAtMs))
		var travel:Vector2=ball.origin+ball.velocity*elapsed
		var at:=_bounds.position+Vector2(_bounce(travel.x),_bounce(travel.y))*_bounds.size
		if _reset_ball_previous:ball.previous=at
		elif advanced:ball.previous=ball.position
		ball.position=at;_previous[ball.id]=at
	_reset_ball_previous=false;reactor_position_updates+=1
	queue_redraw()

func _bounce(value: float)->float:
	var phase:=fposmod(value,2.0)
	return phase if phase<=1 else 2.0-phase

func _progress()->float:
	var started:=float(_nuclear.get("startedAtMs",_now_ms))
	var deadline:=float(_nuclear.get("deadlineMs",_now_ms+1))
	return clampf((_now_ms-started)/maxf(1,deadline-started),0,1)

func advance_battle(_delta: float)->void:
	# advance_timing owns flight; this compatibility hook never changes positions.
	pass

func advance_visual(delta: float)->void:
	if is_instance_valid(_eternal):_eternal.call("advance_visual",delta)
	if not _reduced:_age+=delta
	for item: Dictionary in _breaks:item.age+=delta
	_breaks=_breaks.filter(func(item:Dictionary)->bool:return float(item.age)<.65)
	if not _react.is_empty():
		_react.age+=delta
		if float(_react.age)>.9:_react={}
	if str(_nuclear.get("mode",""))=="reactor" or not _breaks.is_empty() or not _react.is_empty():queue_redraw()

func ice_positions()->Array[Dictionary]:
	return _balls.duplicate(true)

func begin_ice_drag(point: Vector2)->bool:
	if not visible:return false
	var best: Dictionary={}
	var distance:=52.0
	for ball: Dictionary in _balls:
		var gap:=point.distance_to(ball.position)
		if gap<distance:best=ball;distance=gap
	if best.is_empty():return false
	_drag_id=str(best.id);_drag_point=point;queue_redraw();return true

func update_ice_drag(point: Vector2)->void:
	_drag_point=point;queue_redraw()

func end_ice_drag(point: Vector2)->Dictionary:
	var result: Dictionary={"hit":not _drag_id.is_empty() and not bool(_nuclear.get("quenched",false)) and point.distance_to(_fire)<=_fire_radius+28,"iceId":_drag_id,"cycle":int(_nuclear.get("cycle",-1))}
	_drag_id="";queue_redraw();return result

func cancel_ice_drag()->void:
	_drag_id="";queue_redraw()

func collision_with_path(points: PackedVector2Array)->Dictionary:
	if not visible or points.size()<2:return {}
	for ball: Dictionary in _balls:
		if str(ball.id)==_drag_id:continue
		for i in range(points.size()-1):
			var closest:=Geometry2D.get_closest_point_to_segment(ball.position,points[i],points[i+1])
			var old_closest:=Geometry2D.get_closest_point_to_segment(ball.previous,points[i],points[i+1])
			var crossing: Variant=Geometry2D.segment_intersects_segment(ball.previous,ball.position,points[i],points[i+1])
			if closest.distance_to(ball.position)<=float(ball.radius)+6 or old_closest.distance_to(ball.previous)<=float(ball.radius)+6 or crossing!=null:
				return {"iceId":ball.id,"position":ball.position,"cycle":ball.cycle}
	return {}

func play_line_break(points: PackedVector2Array,ice_point: Vector2)->void:
	if points.size()<2:return
	_breaks.append({"points":points.duplicate(),"center":ice_point,"age":0.0})
	queue_redraw()

func play_event(event: Dictionary)->void:
	if is_instance_valid(_eternal):_eternal.call("play_event",event)
	var kind:=str(event.get("kind",""))
	if kind not in ["reactorQuenched","nuclearExplosion"]:return
	var id:=str(event.get("id",""))
	if _seen.has(id):return
	_seen[id]=true
	_react={"kind":kind,"age":0.0,"center":_fire}
	queue_redraw()

func cancel_all()->void:
	if is_instance_valid(_eternal):_eternal.call("cancel_all")
	_nuclear={};_hands={};_balls=[];_previous={};_drag_id="";_breaks=[];_react={};_seen={}
	_ice_signature=-1;_reactor_dirty=true;_reset_ball_previous=true;_last_reactor_ms=-1
	hide();queue_redraw()

func _draw()->void:
	if str(_nuclear.get("mode",""))=="reactor":
		if not bool(_nuclear.get("quenched",false)) and _fire.x>-500:_fireball()
		for i in _balls.size():
			var ball: Dictionary=_balls[i]
			var point: Vector2=_drag_point if str(ball.id)==_drag_id else ball.position
			_iceball(point,i,str(ball.id)==_drag_id)
	for item: Dictionary in _breaks:_broken_line(item)
	if not _react.is_empty():_reaction()

func _iceball(center: Vector2,index: int,held: bool)->void:
	var time:=0.0 if _reduced else _age
	for i in range(4,0,-1):draw_circle(center,27+i*6,Color(.34,.84,1,.025*float(5-i)))
	var shape:=PackedVector2Array()
	for i in 6:shape.append(center+Vector2.from_angle(float(i)*TAU/6+time*.14+index*.6)*27)
	draw_colored_polygon(shape,Color(.28,.62,.83,.9))
	var closed:=shape.duplicate();closed.append(shape[0])
	draw_polyline(closed,Color("d5fbff"),3,true)
	for i in 6:
		draw_line(center,shape[i],Color(.76,.96,1,.76),1.4,true)
		var branch:=center.lerp(shape[i],.52)
		draw_line(branch,branch+(shape[(i+1)%6]-center)*.20,Color(.88,1,1,.85),1.4,true)
	draw_circle(center,5,Color(.91,1,1,.9))
	if held:draw_arc(center,37,0,TAU,64,Color(.80,.97,1,.7),2,true)

func _fireball()->void:
	var center:=_fire
	var radius:=_fire_radius
	var time:=0.0 if _reduced else _age
	for i in range(6,0,-1):draw_circle(center,radius+i*10,Color(1,.31,.025,.016*float(7-i)))
	for i in 17:
		var angle:=float(i)*TAU/17+time*.6
		var direction:=Vector2.from_angle(angle)
		var side:=direction.orthogonal()
		var length:=radius*(1.23+.20*sin(time*3+i*2.1))
		draw_colored_polygon(PackedVector2Array([center+direction*radius*.65-side*radius*.22,center+direction*length+side*sin(time*4+i)*9,center+direction*radius*.65+side*radius*.22]),Color(1,.28,.035,.75))
	draw_circle(center,radius,Color(1,.40,.035,.90))
	draw_circle(center,radius*.78,Color(1,.72,.09,.96))
	draw_circle(center,radius*.48,Color(1,.96,.68,.96))
	draw_arc(center,radius+6,-PI/2,-PI/2+TAU*_progress(),96,Color("fff2b4"),4,true)
	var at:=center+Vector2(-84,radius+26)

func _broken_line(item: Dictionary)->void:
	var age: float=item.age
	var points: PackedVector2Array=item.points
	if age<.24 or _reduced:
		draw_polyline(points,Color(.44,.84,1,.7*(1-age/.65)),14,true)
		draw_polyline(points,Color(.88,1,1,.92*(1-age/.65)),3,true)
		for i in range(points.size()-1):
			for j in 8:
				var at:=points[i].lerp(points[i+1],float(j)/8)
				draw_line(at-Vector2(6,9),at+Vector2(6,9),Color(.85,1,1,.8),2,true)
	else:
		var t: float=(age-.24)/.41
		for i in range(points.size()-1):
			for j in 15:
				var at:=points[i].lerp(points[i+1],float(j)/15)+Vector2(sin(j*2.4+i)*45*t,30*t+65*t*t)
				draw_colored_polygon(PackedVector2Array([at+Vector2(-4,-7),at+Vector2(7,0),at+Vector2(-2,6)]),Color(.72,.94,1,1-t))

func _reaction()->void:
	var t:=clampf(float(_react.age)/.9,0,1)
	var center: Vector2=_react.center
	if str(_react.kind)=="reactorQuenched":
		for i in 15:
			var at:=center+Vector2((i-7)*13,-35-t*(80+i%3*21))
			draw_circle(at,22+30*t,Color(.86,.97,1,(1-t)*.32))
	else:
		var r:=80.0 if _reduced else 45+280*(1-pow(1-t,3))
		draw_circle(center,r*.60,Color(1,.47,.07,(1-t)*.30))
		for i in 4:draw_arc(center,r-i*12,0,TAU,100,Color(1,.5+float(i)*.12,.09,(1-t)*(.8-i*.12)),5-i,true)

func debug_visual_state()->Dictionary:
	return {"eternityHazards":_eternal.call("debug_visual_state") if is_instance_valid(_eternal) else {},"balls":ice_positions(),"fireCenter":_fire,"fireRadius":_fire_radius,"heatProgress":_progress(),"dragId":_drag_id,"breakCount":_breaks.size(),"reaction":_react.duplicate(true),"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"selfProcessing":is_processing(),"bounds":_bounds,"reactorPositionUpdates":reactor_position_updates}

func advance_timing(now_ms: float)->void:
	if is_instance_valid(_eternal):_eternal.call("advance_timing",now_ms)
	_update_reactor(now_ms)

func set_pointer(point: Vector2,moving: bool=true)->void:
	if is_instance_valid(_eternal):_eternal.call("set_pointer",point,moving)

func reset_pointer()->void:
	if is_instance_valid(_eternal):_eternal.call("reset_pointer")
