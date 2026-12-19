extends Control
const STATUS=preload("res://vfx/tn_status_symbols.gd")
## Foreground gameplay boundaries. Cached geometry, bounded vector effects.
const VIOLET:=Color("c17bff")
const GOLD:=Color("ffe7a1")
const CYAN:=Color("68f5ff")
const CORE_WIDTH:=9.0
var _mode: String=""
var _arena:=Rect2()
var _frames: Array=[]
var _protected: Array=[]
var _segments: Array[Dictionary]=[]
var _reduced:=false
var _phase:=0.0
var _pointer:=Vector2(INF,INF)
var _zone:=0
var _bursts: Array[Dictionary]=[]
var _counters: Dictionary={}
var metrics: Dictionary={"geometryBuilds":0,"pointerUpdates":0,"maxBursts":0}

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false);visible=false

func sync(active: bool,arena: Rect2,reduced: bool,protected: Array=[])->void:
	_configure("periodic" if active else "",arena,[],protected,reduced)

func sync_nested(active: bool,arena: Rect2,frames: Array,protected: Array,reduced: bool)->void:
	_configure("nested" if active and frames.size()==2 else "",arena,frames,protected,reduced)

func _configure(mode: String,arena: Rect2,frames: Array,protected: Array,reduced: bool)->void:
	if arena.size.x<=0 or arena.size.y<=0:mode=""
	if mode.is_empty():
		_mode="";visible=false;set_process(false);_bursts.clear();_counters.clear();return
	var changed:=mode!=_mode
	var rebuild:=changed or arena!=_arena or frames!=_frames or protected!=_protected
	_mode=mode;_arena=arena;_frames=frames.duplicate();_protected=protected.duplicate();_reduced=reduced
	visible=true
	if changed:_bursts.clear();_counters.clear();_pointer=Vector2(INF,INF);_zone=0
	if rebuild:_rebuild()
	set_process(not reduced or not _bursts.is_empty())
	if rebuild or reduced:queue_redraw()

func set_pointer(point: Vector2,state: Dictionary={})->void:
	if _mode.is_empty():return
	metrics.pointerUpdates+=1;_pointer=point
	var zone:=int(state.get("zone",0))
	if _mode=="nested" and zone!=_zone:_burst(point,CYAN if zone!=1 else VIOLET)
	_zone=zone
	for key: String in ["warps","clamps"]:
		if int(state.get(key,0))>int(_counters.get(key,state.get(key,0))):
			_burst(point,GOLD if key=="warps" else VIOLET)
			if key=="warps":_burst(Vector2(_arena.end.x if point.x<_arena.get_center().x else _arena.position.x,point.y),GOLD)
	_counters=state.duplicate();queue_redraw()

func _burst(at: Vector2,color: Color)->void:
	if not _bursts.is_empty() and _bursts[-1].point.distance_squared_to(at)<144 and float(_bursts[-1].age)<.08:return
	if _bursts.size()>=8:_bursts.pop_front()
	_bursts.append({"point":at,"color":color,"age":0.0})
	metrics.maxBursts=maxi(int(metrics.maxBursts),_bursts.size());set_process(true)

func _process(delta: float)->void:
	_phase=fposmod(_phase+delta,60)
	for i: int in range(_bursts.size()-1,-1,-1):
		_bursts[i].age+=delta
		if _bursts[i].age>.45:_bursts.remove_at(i)
	queue_redraw()
	if _reduced and _bursts.is_empty():set_process(false)

func _rebuild()->void:
	metrics.geometryBuilds+=1;_segments.clear()
	if _mode=="periodic":
		for x: float in [_arena.position.x,_arena.get_center().x,_arena.end.x]:
			_add_line(Vector2(x,_arena.position.y),Vector2(x,_arena.end.y),VIOLET if x==_arena.get_center().x else GOLD)
	elif _frames.size()==2:
		for i: int in 2:
			var r: Rect2=_frames[i];var color:=VIOLET if i==0 else CYAN
			_add_line(r.position,Vector2(r.end.x,r.position.y),color)
			_add_line(Vector2(r.end.x,r.position.y),r.end,color)
			_add_line(r.end,Vector2(r.position.x,r.end.y),color)
			_add_line(Vector2(r.position.x,r.end.y),r.position,color)

func _add_line(a: Vector2,b: Vector2,color: Color)->void:
	var parts: Array=[PackedVector2Array([a,b])]
	for raw: Rect2 in _protected:
		var r:=raw.grow(8);var next: Array=[]
		for pair: PackedVector2Array in parts:
			var start:=pair[0];var end:=pair[1];var vertical:=is_equal_approx(start.x,end.x)
			var lo:=minf(start.y,end.y) if vertical else minf(start.x,end.x)
			var hi:=maxf(start.y,end.y) if vertical else maxf(start.x,end.x)
			var hit:=start.x>=r.position.x and start.x<=r.end.x if vertical else start.y>=r.position.y and start.y<=r.end.y
			var cut_lo:=maxf(lo,r.position.y if vertical else r.position.x)
			var cut_hi:=minf(hi,r.end.y if vertical else r.end.x)
			if not hit or cut_lo>=cut_hi:next.append(pair);continue
			if cut_lo>lo:next.append(PackedVector2Array([Vector2(start.x,lo),Vector2(start.x,cut_lo)]) if vertical else PackedVector2Array([Vector2(lo,start.y),Vector2(cut_lo,start.y)]))
			if cut_hi<hi:next.append(PackedVector2Array([Vector2(start.x,cut_hi),Vector2(start.x,hi)]) if vertical else PackedVector2Array([Vector2(cut_hi,start.y),Vector2(hi,start.y)]))
		parts=next
	for pair: PackedVector2Array in parts:_segments.append({"points":pair,"color":color})

func _draw()->void:
	if _mode.is_empty() or not _arena.has_area():return
	var pulse:=1.0 if _reduced else .92+.08*sin(_phase*2.2)
	for row: Dictionary in _segments:
		var p: PackedVector2Array=row.points;var c: Color=row.color
		draw_line(p[0],p[1],Color(.025,.008,.055,.9),16,true)
		draw_line(p[0],p[1],Color(c,.16*pulse),52,true)
		draw_line(p[0],p[1],Color(c,.3*pulse),28,true)
		draw_line(p[0],p[1],Color(c,.95*pulse),CORE_WIDTH,true)
		draw_line(p[0],p[1],Color(c.lerp(Color.WHITE,.8),.98),3.5,true)
		if not _reduced:
			var count:=clampi(int(p[0].distance_to(p[1])/150),1,8)
			for i: int in count:_diamond(p[0].lerp(p[1],fposmod(float(i)/count+_phase*.13,1)),6,c)
	if _mode=="periodic":_draw_periodic()
	elif _frames.size()==2:_draw_nested()
	for burst: Dictionary in _bursts:
		var t:=float(burst.age)/.45;var at: Vector2=burst.point;var c: Color=burst.color
		draw_arc(at,16+48*t,0,TAU,32,Color(c,1-t),5.5,true)
		for i: int in 8:
			var d:=Vector2.from_angle(float(i)*TAU/8)
			draw_line(at+d*(10+16*t),at+d*(23+48*t),Color(c,1-t),3,true)

func _draw_periodic()->void:
	for y: float in [_arena.position.y+24,_arena.end.y-24]:_diamond(Vector2(_arena.get_center().x,y),13,GOLD)
	for x: float in [_arena.position.x,_arena.end.x]:
		var inward:=1.0 if x==_arena.position.x else -1.0
		for t: float in [.13,.5,.87]:
			for d: float in [15,30]:
				var p:=Vector2(x+inward*d,lerpf(_arena.position.y,_arena.end.y,t))
				draw_polyline(PackedVector2Array([p+Vector2(inward*10,-11),p,p+Vector2(inward*10,11)]),GOLD,4,true)
		var eye:=Vector2(x+inward*12,lerpf(_arena.position.y,_arena.end.y,.3))
		draw_set_transform(eye,0,Vector2(.55,1.7))
		draw_circle(Vector2.ZERO,14,Color("190d2e"),true,-1,true)
		draw_arc(Vector2.ZERO,14,0,TAU,32,VIOLET,3,true)
		draw_circle(Vector2.ZERO,5,GOLD,true,-1,true)
		draw_set_transform(Vector2.ZERO)

func _draw_nested()->void:
	for i: int in 2:
		var r: Rect2=_frames[i];var c:=VIOLET if i==0 else CYAN
		for corner: Vector2 in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:_diamond(corner,13,c)
	# The compact frame encloses number beads; place legends above its top edge.
	var outer: Rect2=_frames[0]
	STATUS.direction(self,outer.position+Vector2(30,-24),true,VIOLET)
	STATUS.direction(self,Vector2(outer.end.x-40,outer.position.y-24),false,CYAN)
	if _pointer.is_finite() and _arena.has_point(_pointer):
		var c:=VIOLET if _zone==1 else CYAN
		draw_arc(_pointer,20,0,TAU,32,Color("10091f"),7,true)
		draw_arc(_pointer,20,0,TAU,32,c,3.5,true)
		var at:=Vector2(clampf(_pointer.x+32,_arena.position.x+8,_arena.end.x-172),clampf(_pointer.y-38,_arena.position.y+32,_arena.end.y-14))
		STATUS.direction(self,at,_zone==1,c)

func _badge(at: Vector2,label: String,color: Color,width: float)->void:
	var r:=Rect2(at-Vector2(6,24),Vector2(width,36))
	draw_rect(r,Color(.025,.012,.065,.96));draw_rect(r,color,false,2)
	draw_string(get_theme_default_font(),at,label,HORIZONTAL_ALIGNMENT_LEFT,width-10,21,color)

func _diamond(at: Vector2,radius: float,color: Color)->void:
	var p:=PackedVector2Array([at+Vector2(0,-radius),at+Vector2(radius,0),at+Vector2(0,radius),at+Vector2(-radius,0),at+Vector2(0,-radius)])
	draw_polyline(p,Color("150b26"),6,true);draw_polyline(p,color,2.5,true)
