extends Control
const STATUS=preload("res://vfx/tn_status_symbols.gd")
## Stateless visible geometry mirrors the authoritative Mokou hazard module.
const RULES = preload("res://core/tn_mokou.gd")
const FONT = preload("res://assets/fonts/ui.otf")
var _state: Dictionary = {}
var _bounds := Rect2()
var _now := 0.0
var _phase := ""
var _reduced := false
var _pointer := Vector2(-10000,-10000)
var _bursts: Array[Dictionary] = []
var _seen: Dictionary = {}
var _bird_cache: Dictionary = {}
var _mountain := PackedVector2Array()
var _mountain_key := Rect2()
var geometry_builds := 0
var frame_updates := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	hide()

func sync_snapshot(snapshot: Dictionary, bounds: Rect2, reduced: bool = false) -> void:
	var phase: String = str(snapshot.get("run",{}).get("phaseId",""))
	if phase != _phase:
		cancel_all()
		_phase = phase
	_state = snapshot.get("spell",{}).get("mokouHazards",{})
	_bounds = bounds
	_reduced = reduced
	if not _state.get("active",false):
		cancel_all()
		return
	if _mountain_key != _bounds:
		_mountain_key = _bounds
		_mountain.clear()
		for point: Vector2 in RULES.volcano_points(): _mountain.append(_pixel(point))
		geometry_builds += 1
	show()
	advance_timing(float(snapshot.get("timing",{}).get("nowMs",0)))

func _pixel(point: Vector2) -> Vector2:
	return _bounds.position + point * _bounds.size

func advance_timing(now_ms: float) -> void:
	if not visible: return
	_now = now_ms
	frame_updates += 1
	queue_redraw()

func advance_visual(delta: float) -> void:
	if not visible or _bursts.is_empty(): return
	for burst: Dictionary in _bursts: burst.age += maxf(0,delta)
	while not _bursts.is_empty() and float(_bursts[0].age)>1.08: _bursts.pop_front()
	queue_redraw()

func collision_with_path(path: PackedVector2Array) -> Dictionary:
	if not visible or path.size()<2:return {}
	if _state.get("mode","") == "phoenix":
		for row: Dictionary in _state.get("trails",_state.get("birds",[])):
			var trace: PackedVector2Array = RULES.trail_points(row,_now,_bounds.size.x/_bounds.size.y)
			if trace.size()<2:continue
			var a: Vector2=_pixel(trace[0]);var b: Vector2=_pixel(trace[-1])
			for i: int in range(1,path.size()):
				var hit: Variant=Geometry2D.segment_intersects_segment(path[i-1],path[i],a,b)
				if hit!=null:return {"position":hit}
				for point: Vector2 in [path[i-1],path[i]]:
					var close:=Geometry2D.get_closest_point_to_segment(point,a,b)
					if point.distance_to(close)<=RULES.TRAIL_RADIUS*_bounds.size.y:return {"position":close}
		return {}
	if _state.get("mode","") != "volcano":return {}
	for i: int in range(1,path.size()):
		var a: Vector2=path[i-1];var b: Vector2=path[i]
		if not RULES.segment_polygon(a,b,_mountain):continue
		if Geometry2D.is_point_in_polygon(a,_mountain):return {"position":a}
		var closest: Variant=null
		for j: int in _mountain.size():
			var hit: Variant=Geometry2D.segment_intersects_segment(a,b,_mountain[j],_mountain[(j+1)%_mountain.size()])
			if hit!=null and (closest==null or a.distance_squared_to(hit)<a.distance_squared_to(closest)):closest=hit
		return {"position":closest if closest!=null else b}
	return {}

func play_line_burn(path: PackedVector2Array, position: Vector2) -> void:
	_bursts.append({"age":0.0,"point":position,"path":path,"line":true})
	if _bursts.size()>12:_bursts.pop_front()
	queue_redraw()

func set_pointer(local: Vector2, _dragging: bool = false) -> void:
	_pointer = local

func play_event(event: Dictionary, path: PackedVector2Array = PackedVector2Array()) -> void:
	var details: Dictionary = event.get("details",{})
	if event.get("kind","") != "cursorBulletHit" or details.get("effect","") not in ["mokou-burn","burn-drag"]: return
	var id: String = str(event.get("id",""))
	if _seen.has(id): return
	_seen[id] = true
	var p: Array = details.get("position",[.5,.5])
	_bursts.append({"age":0.0,"point":_pixel(Vector2(p[0],p[1])),"path":path,"line":details.get("effect")=="burn-drag"})
	if _bursts.size() > 12: _bursts.pop_front()
	queue_redraw()

func cancel_all() -> void:
	_state = {}
	_bursts.clear()
	_seen.clear()
	_bird_cache.clear()
	_pointer = Vector2(-10000,-10000)
	hide()
	queue_redraw()

func debug_state() -> Dictionary:
	return {"active":visible,"mode":_state.get("mode",""),"birds":_state.get("birds",[]).size(),"lasers":_state.get("lasers",[]).size(),"burns":_bursts.size(),"geometryBuilds":geometry_builds,"frameUpdates":frame_updates,"nowMs":_now,"bounds":str(_bounds)}

func _draw() -> void:
	if not visible or _bounds.size.y <= 0: return
	if _state.get("mode","") == "volcano": _draw_volcano()
	for row: Dictionary in _state.get("trails",_state.get("birds",[])): _draw_trail(row)
	for row: Dictionary in _state.get("birds",[]): _draw_bird(row)
	for row: Dictionary in _state.get("lasers",[]): _draw_laser(row)
	for burst: Dictionary in _bursts: _draw_burn(burst)
	var blocked: float = float(_state.get("blockedUntilMs",0)) - _now
	if blocked > 0:
		var pulse: float = 1 if _reduced else .85+.15*sin(_now*.003)
		draw_circle(_pointer,24,Color(1,.16,.025,.22*pulse))
		draw_arc(_pointer,18,-PI/2,-PI/2+TAU*clampf(blocked/(8333.0 if _state.get("mode")=="laser" else 16667.0),0,1),32,Color(1,.67,.18),4,true)
		STATUS.seconds(self,_pointer+Vector2(0,44),blocked*.00018,Color("ffe6b5"))
		for i: int in 5:
			var a: float = i*TAU/5
			_flame(_pointer+Vector2(cos(a),sin(a))*16,Vector2(0,-1),10,24,pulse)

func _draw_trail(row: Dictionary) -> void:
	var points: PackedVector2Array=RULES.trail_points(row,_now,_bounds.size.x/_bounds.size.y)
	if points.size()<2:return
	for i: int in points.size():points[i]=_pixel(points[i])
	var width: float=RULES.TRAIL_RADIUS*_bounds.size.y*2
	draw_polyline(points,Color(1,.12,.015,.22),width*1.5,true)
	draw_polyline(points,Color(1,.25,.025,.8),width,true)
	draw_polyline(points,Color(1,.83,.24,.92),maxf(5,width*.28),true)
	for i: int in 14:
		var t: float=float(i)/13
		var at: Vector2=points[0].lerp(points[-1],t)
		var pulse: float=1 if _reduced else .85+.15*sin(_now*.002+i*1.7)
		_flame(at,Vector2(0,-1),width*.7,width*1.4*pulse,.8)

func _draw_bird(row: Dictionary) -> void:
	if _now < float(row.get("startedAtMs",0)) or _now >= float(row.get("expiresAtMs",0)): return
	var points: PackedVector2Array = RULES.bird_points(row,_now,_bounds.size.x/_bounds.size.y)
	if points.size() < 3: return
	var pixels := PackedVector2Array()
	var center := Vector2.ZERO
	for point: Vector2 in points:
		var p := _pixel(point)
		pixels.append(p)
		center += p
	center /= pixels.size()
	var direction := Vector2(float(row.get("velocity",[0,1])[0])*_bounds.size.x,float(row.get("velocity",[0,1])[1])*_bounds.size.y).normalized()
	if direction.is_zero_approx(): direction = Vector2.DOWN
	var glow := PackedVector2Array()
	for p: Vector2 in pixels: glow.append(center+(p-center)*1.18)
	draw_colored_polygon(glow,Color(1,.17,.015,.22))
	draw_colored_polygon(pixels,Color(1,.26,.035,.94))
	var inner := PackedVector2Array()
	for p: Vector2 in pixels: inner.append(center+(p-center)*.67)
	draw_colored_polygon(inner,Color(1,.8,.27,.98))
	var closed: PackedVector2Array = pixels.duplicate();closed.append(pixels[0])
	draw_polyline(closed,Color(1,.91,.59),2.8,true)
	# Three long tail tongues and broad opposing feather fans, all bounded draws.
	var side := direction.orthogonal()
	var s: float = _bounds.size.y*.022*2.5
	for i: int in [-1,0,1]:
		_flame(center-direction*s*.6+side*i*s*.65,-direction,s*.55,s*(3.3 if i==0 else 2.6),.8)
	for sign: int in [-1,1]:
		for j: int in 4:
			var root_point := center-direction*s*.15+side*sign*s*.22
			var tip := center+side*sign*s*(1.5+j*.42)-direction*s*(.15+j*.24)
			var feather := PackedVector2Array([root_point,tip,tip-direction*s*.35-side*sign*s*.3])
			draw_colored_polygon(feather,Color(1,.75+j*.055,.28+j*.1,.93))
	# Curved neck, distinct head and beak keep the silhouette a bird, not an arrow.
	var neck := PackedVector2Array([center-direction*s*.4,center+direction*s*.2+side*s*.18,center+direction*s*.8])
	draw_polyline(neck,Color(1,.98,.71),maxf(4,s*.32),true)
	var head := center+direction*s*.85
	draw_circle(head,maxf(4,s*.34),Color(1,1,.83))
	draw_colored_polygon(PackedVector2Array([head+side*s*.18,head+direction*s*.58,head-side*s*.18]),Color(1,.62,.13))
	draw_circle(head+side*s*.16+direction*s*.07,maxf(1,s*.07),Color(.39,.12,.04))

func _draw_laser(row: Dictionary) -> void:
	if _now < float(row.get("startedAtMs",0)) or _now >= float(row.get("expiresAtMs",0)): return
	var x: float = _bounds.position.x + RULES.laser_x(row,_now)*_bounds.size.x
	var armed: bool = _now >= float(row.get("armedAtMs",0))
	var w: float = maxf(12,float(row.get("width",.022))*_bounds.size.x)
	var top: float = _bounds.position.y
	var bottom: float = _bounds.end.y
	if armed:
		draw_rect(Rect2(x-w*1.7,top,w*3.4,_bounds.size.y),Color(1,.14,.025,.16))
		draw_rect(Rect2(x-w*.8,top,w*1.6,_bounds.size.y),Color(1,.3,.055,.75))
		draw_rect(Rect2(x-w*.5,top,w,_bounds.size.y),Color(1,.96,.68,.98))
		draw_line(Vector2(x,top),Vector2(x,bottom),Color(1,1,.95),maxf(3,w*.25),true)
	else:
		# Translucent newborn beam; no directional arrows. Safe light is visibly
		# hollow and amber, while the active state above has a solid white core.
		draw_rect(Rect2(x-w*.5,top,w,_bounds.size.y),Color(1,.72,.25,.09))
		draw_line(Vector2(x-w*.5,top),Vector2(x-w*.5,bottom),Color(1,.80,.42,.42),2,true)
		draw_line(Vector2(x+w*.5,top),Vector2(x+w*.5,bottom),Color(1,.80,.42,.42),2,true)

func _draw_volcano() -> void:
	if _mountain.size() < 3: return
	var center := _bounds.get_center()
	var peak := _mountain[0]
	for p: Vector2 in _mountain:
		if p.y < peak.y: peak=p
	draw_circle(peak+Vector2(0,15),_bounds.size.y*.14,Color(1,.16,.025,.10))
	draw_colored_polygon(_mountain,Color(.10,.26,.48,.98))
	var snow_left: Vector2=peak.lerp(_mountain[2],.31)
	var snow_right: Vector2=peak.lerp(_mountain[1],.31)
	var snow := PackedVector2Array([peak,snow_right,snow_right.lerp(snow_left,.18)+Vector2(0,-9),snow_right.lerp(snow_left,.39)+Vector2(0,14),snow_right.lerp(snow_left,.61)+Vector2(0,-7),snow_right.lerp(snow_left,.83)+Vector2(0,10),snow_left])
	draw_colored_polygon(snow,Color(.88,.95,1,.98))
	var closed: PackedVector2Array = _mountain.duplicate();closed.append(_mountain[0])
	draw_polyline(closed,Color(1,.31,.065,.35),16,true)
	draw_polyline(closed,Color(1,.64,.21,.95),4,true)
	var bottom: float = -INF
	for p: Vector2 in _mountain: bottom=maxf(bottom,p.y)
	for i: int in range(-3,4):
		var start := peak+Vector2(i*12,18+abs(i)*4)
		var end := Vector2(center.x+i*_bounds.size.x*.032,bottom-8)
		var bend := start.lerp(end,.52)+Vector2(sin(i*2.3)*25,0)
		var crack := PackedVector2Array([start,bend,end])
		draw_polyline(crack,Color(1,.15,.025,.4),16,true)
		draw_polyline(crack,Color(1,.52,.09,.95),6,true)
		draw_polyline(crack,Color(1,.95,.5,.9),2,true)
	var pulse: float = 1 if _reduced else .9+.1*sin(_now*.0013)
	for i: int in range(-4,5): _flame(peak+Vector2(i*8,12+abs(i)*2),Vector2(i*.14,-1).normalized(),16,(_bounds.size.y*.17-abs(i)*9)*pulse,.9)
	for i: int in 18:
		var t: float = fposmod(_now*.00009+i/18.0,1)
		var x: float = sin(i*7.1)*_bounds.size.x*.12*t
		var p := peak+Vector2(x,-_bounds.size.y*.27*sin(t*PI))
		var radius: float=6+(i%4)*2
		draw_circle(p,radius*1.8,Color(1,.16,.015,(1-t)*.16))
		draw_circle(p,radius,Color(1,.39,.035,1-t*.55))
		draw_circle(p+Vector2(-radius*.2,-radius*.25),radius*.45,Color(1,.95,.45,1-t*.4))


func _flame(base: Vector2, direction: Vector2, width: float, height: float, alpha: float) -> void:
	var side := direction.orthogonal()
	var shape := PackedVector2Array([base-side*width*.5,base-side*width*.65+direction*height*.42,base+direction*height,base+side*width*.45+direction*height*.34,base+side*width*.5])
	draw_colored_polygon(shape,Color(1,.27,.025,alpha))
	var inner := PackedVector2Array([base-side*width*.22,base+direction*height*.72,base+side*width*.25])
	draw_colored_polygon(inner,Color(1,.88,.36,alpha))

func _draw_burn(burst: Dictionary) -> void:
	var age: float = clampf(float(burst.age)/1.08,0,1)
	var alpha: float = 1-age
	if not burst.line:draw_rect(_bounds,Color(1,.22,.025,alpha*(.04 if _reduced else .10)))
	var path: PackedVector2Array = burst.path
	if burst.line and path.size()>1:
		for i: int in range(1,path.size()):
			var a: Vector2=path[i-1];var b: Vector2=path[i]
			draw_line(a.lerp(b,age),b,Color(1,.39,.065,alpha),7,true)
			for j: int in 8:
				var t: float=float(j)/7
				_flame(a.lerp(b,t),Vector2(0,-1),10,25+18*sin(t*PI),alpha)
	var at: Vector2=burst.point
	draw_circle(at,26+age*70,Color(1,.25,.035,alpha*.2))
	draw_arc(at,18+age*65,0,TAU,40,Color(1,.83,.35,alpha),4,true)
	for i: int in 8:
		var a: float=i*TAU/8
		_flame(at+Vector2(cos(a),sin(a))*age*48,Vector2(cos(a),sin(a)),11,24,alpha)
