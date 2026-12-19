extends Control
const STATUS=preload("res://vfx/tn_status_symbols.gd")
## Public geometry only. Rules own potion collisions and deferred enemy operations.
## All flight/travel uses the supplied effective clock, including reduced motion.
const FONT = preload("res://assets/fonts/ui.otf")
const BEAM = preload("res://vfx/tn_beam_style.gd")
const STOP_SHADER = preload("res://vfx/tn_time_stop.gdshader")
const GLYPH = preload("tn_potion_glyph.gd")
const CHUDAMA = preload("res://ui/chudama_visual.gd")
const MAX_GLYPHS := 30
const REAL_MS_PER_CORE_MS := .18
const POTION = Color("d8a5ff")
const LINE = Color("ffd092")
var _snapshot: Dictionary = {}
var _potions: Dictionary = {}
var _eternity: Dictionary = {}
var _hands: Dictionary = {}
var _actors: Dictionary = {}
var _bounds := Rect2()
var _now_ms := 0.0
var _reduced := false
var _screen: ColorRect
var _front: Control
var _bottles: Array[Dictionary] = []
var _lines: Array[Dictionary] = []
var _breaks: Array[Dictionary] = []
var _collision: Dictionary = {}
var _line_cache: Dictionary = {}
var _cancelled_lines: Dictionary = {}
var _seen: Dictionary = {}
var _pointer := Vector2(-10000, -10000)
var _pointer_trail: Array[Vector2] = []
var _pointer_age := 0.0
var _bottle_layer: Control
var _bottle_glyphs: Array[RefCounted] = []
var _bottle_signature := -1
var _glyph_eternity := false
var _line_signature := -1
var _source_markers:=PackedVector2Array()
var _potion_origin:=Vector2.ZERO
var _outward:=false
var _frozen_shapes: Array[Dictionary] = []
var _geometry_signature := -1
var _timing_dirty := true
var _last_frozen := false
var _cut_blocked_until_ms := 0.0
var _blocked := false
var _blocked_tenths := -1
var _blocked_text := ""
var _recovery_until_ms := 0.0
var _front_dirty := true
var geometry_builds := 0
var position_updates := 0
var line_geometry_builds := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	_screen = ColorRect.new()
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = STOP_SHADER
	_screen.material = material
	add_child(_screen)
	material.set_shader_parameter("strength",1.0)
	_bottle_layer=Control.new();_bottle_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_bottle_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bottle_layer.draw.connect(_draw_bottles);add_child(_bottle_layer)
	# Thirty retained draw records, no per-bullet scene nodes. The shared
	# canvas batches one cached texture; only positions and rotations change.
	for index:int in MAX_GLYPHS:
		_bottle_glyphs.append(GLYPH.new())
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.draw.connect(_draw_front)
	add_child(_front)
	hide()

func sync_snapshot(snapshot: Dictionary, hands: Dictionary, bounds: Rect2, reduced: bool, actors: Dictionary = {}) -> void:
	var next_phase:String=str(snapshot.get("run",{}).get("phaseId",snapshot.get("spell",{}).get("id",snapshot.get("spell",{}).get("name",""))))
	var previous_phase:String=str(_snapshot.get("run",{}).get("phaseId",_snapshot.get("spell",{}).get("id",_snapshot.get("spell",{}).get("name",""))))
	if previous_phase!=next_phase:
		_breaks=[];_collision={};_line_cache={};_cancelled_lines={};_pointer_trail=[]
		_bottle_signature=-1;_line_signature=-1;_geometry_signature=-1
		_blocked=false;_blocked_tenths=-1;_recovery_until_ms=0
	_snapshot=snapshot
	# Borrow immutable public DTOs. Never edit their pending/bottle arrays.
	_potions=snapshot.get("spell",{}).get("potions",{})
	_eternity=snapshot.get("spell",{}).get("eternity",{})
	_hands=hands;_bounds=bounds;_actors=actors;_reduced=reduced
	_cut_blocked_until_ms=float(_eternity.get("cutBlockedUntilMs",0))
	_cache_bottles();_cache_lines();_cache_frozen_hands();_configure_stop_actor()
	if _outward and _hands.has("e-sakuya-l") and _hands.has("e-sakuya-r"):
		_potion_origin=(_hands["e-sakuya-l"].get_center()+_hands["e-sakuya-r"].get_center())*.5
	_timing_dirty=true;_front_dirty=true
	advance_timing(float(snapshot.get("timing",{}).get("nowMs",0)))

func _cache_bottles() -> void:
	var blue:bool=bool(_eternity.get("active",false))
	if blue!=_glyph_eternity:
		_glyph_eternity=blue;_bottle_signature=-1
		_bottle_glyphs.clear()
		for index:int in MAX_GLYPHS:_bottle_glyphs.append(CHUDAMA.new() if blue else GLYPH.new())
	var bottles:Array=_potions.get("bottles",[]) if bool(_potions.get("active",false)) else []
	# Public DTOs also carry sampled `position`; ignore that moving diagnostic
	# value when comparing the immutable trajectory definition.
	var signature:int=hash(_bounds)
	for bottle:Dictionary in bottles:
		signature=hash([signature,bottle.get("id"),bottle.get("origin"),bottle.get("velocity"),bottle.get("startedAtMs"),bottle.get("radius"),bottle.get("mode","bounce"),bottle.get("expiresAtMs",INF)])
	if signature==_bottle_signature:return
	_bottle_signature=signature;_bottles=[];geometry_builds+=1
	for index:int in mini(MAX_GLYPHS,bottles.size()):
		var bottle:Dictionary=bottles[index]
		var origin:Array=bottle.get("origin",[.5,.5]);var velocity:Array=bottle.get("velocity",[0,0])
		_bottles.append({"id":str(bottle.get("id","")),"mode":str(bottle.get("mode","bounce")),"expiresAtMs":float(bottle.get("expiresAtMs",INF)),"origin":Vector2(float(origin[0]),float(origin[1])),"velocity":Vector2(float(velocity[0]),float(velocity[1])),"startedAtMs":float(bottle.get("startedAtMs",_potions.get("frozenUntilMs",_now_ms))),"radius":maxf(8,float(bottle.get("radius",.018))*_bounds.size.y),"position":Vector2.ZERO,"normalized":Vector2.ZERO,"frozen":false,"visible":false})
	_outward=not _bottles.is_empty() and _bottles[0].mode=="outward"
	_potion_origin=_bounds.position+_bottles[0].origin*_bounds.size if _outward else Vector2.ZERO
	for index:int in _bottle_glyphs.size():_bottle_glyphs[index].visible=false

func _cache_lines() -> void:
	var pending:Array=_eternity.get("pending",[]) if bool(_eternity.get("active",false)) else []
	var signature:int=hash([pending,_bounds])
	if signature==_line_signature:return
	_line_signature=signature;_lines=[];_source_markers=PackedVector2Array()
	var active_ids:Dictionary={}
	var source_ids:Dictionary={}
	for entry:Dictionary in pending:
		var id:String=str(entry.get("id",""))
		active_ids[id]=true
		if _cancelled_lines.has(id):continue
		var geometry_key:int=hash([entry.get("points",[]),_bounds,entry.get("startAtMs"),entry.get("endAtMs")])
		var line:Dictionary=_line_cache.get(id,{})
		if line.is_empty() or int(line.get("geometryKey",0))!=geometry_key:
			var points:=_decode_points(entry.get("points",[]))
			if points.size()<2:continue
			var lengths:=PackedFloat32Array();var total:=0.0
			for i:int in points.size()-1:
				var length:=points[i].distance_to(points[i+1]);lengths.append(length);total+=length
			line={"id":id,"unitId":str(entry.get("unitId","")),"points":points,"lengths":lengths,"totalLength":total,"visiblePoints":PackedVector2Array(),"progress":0.0,"startAtMs":float(entry.get("startAtMs",_now_ms)),"endAtMs":float(entry.get("endAtMs",_now_ms+1)),"geometryKey":geometry_key}
			_line_cache[id]=line;line_geometry_builds+=1
		_lines.append(line)
		var source:Vector2=line.points[0]
		if not source_ids.has(source):source_ids[source]=true;_source_markers.append(source)
	# Keep every active line even when several share one target. A little recent
	# history lets cut events arriving after their snapshot still find geometry.
	if _line_cache.size()>64:
		for id:String in _line_cache.keys():
			if not active_ids.has(id):_line_cache.erase(id)
			if _line_cache.size()<=64:break

func _cache_frozen_hands() -> void:
	var signature:int=hash([_hands,bool(_eternity.get("active",false)),_snapshot.get("playerUnits",[])])
	if signature==_geometry_signature:return
	_geometry_signature=signature;_frozen_shapes=[]
	if not bool(_eternity.get("active",false)):return
	for unit:Dictionary in _snapshot.get("playerUnits",[]):
		for hand:Dictionary in unit.get("hands",[]):
			var id:String=str(hand.get("id",""))
			if bool(hand.get("sealed",false)) or not _hands.has(id):continue
			var rect:Rect2=_hands[id];var center:=rect.get_center()
			var radius:=maxf(24,minf(rect.size.x,rect.size.y)*.56)
			var shape:=PackedVector2Array()
			for i:int in 6:shape.append(center+Vector2.from_angle(PI/6+i*TAU/6)*radius)
			var closed:=shape.duplicate();closed.append(shape[0])
			_frozen_shapes.append({"center":center,"radius":radius,"shape":shape,"closed":closed})

func advance_timing(now_ms: float) -> void:
	if is_equal_approx(_now_ms,now_ms) and not _timing_dirty:return
	_timing_dirty=false;_now_ms=now_ms
	var frozen:=bool(_potions.get("active",false)) and now_ms<float(_potions.get("frozenUntilMs",0))
	var safe:=now_ms<float(_potions.get("invulnerableUntilMs",0))
	for index:int in _bottles.size():
		var bottle:Dictionary=_bottles[index]
		var elapsed:=maxf(0,now_ms-float(bottle.startedAtMs))
		var travel:Vector2=bottle.origin+bottle.velocity*elapsed
		var normalized:Vector2=travel if bottle.mode=="outward" else Vector2(.03+.94*_bounce(travel.x),.03+.94*_bounce(travel.y))
		bottle.visible=bottle.mode!="outward" or (now_ms>=float(bottle.startedAtMs) and now_ms<float(bottle.expiresAtMs))
		bottle.normalized=normalized;bottle.position=_bounds.position+normalized*_bounds.size;bottle.frozen=frozen
		var glyph:RefCounted=_bottle_glyphs[index]
		glyph.position=bottle.position;glyph.visible=bool(bottle.visible)
		glyph.rotation=0.0 if frozen or _reduced else sin(now_ms*.00022+index*2.3)*.22
		glyph.configure(float(bottle.radius),safe)
	position_updates+=1
	for line:Dictionary in _lines:
		line.progress=clampf((now_ms-float(line.startAtMs))/maxf(1,float(line.endAtMs)-float(line.startAtMs)),0,1)
		line.visiblePoints=_partial_cached(line,float(line.progress))
	var was_blocked:=_blocked
	_blocked=bool(_eternity.get("active",false)) and now_ms<_cut_blocked_until_ms
	if _blocked:
		# The authoritative duration rounds up one internal millisecond. Remove
		# that sub-millisecond display residue before rounding the label upward.
		var tenths:=clampi(ceili((_cut_blocked_until_ms-now_ms-1.0)*REAL_MS_PER_CORE_MS/100.0),1,30)
		if tenths!=_blocked_tenths:_blocked_tenths=tenths;_blocked_text="禁切 %.1f秒"%(tenths/10.0)
		_recovery_until_ms=0
	elif was_blocked:
		_recovery_until_ms=now_ms+1000.0/REAL_MS_PER_CORE_MS
		_pointer_trail=[];_blocked_tenths=0
	_update_stop()
	visible=bool(_potions.get("active",false)) or bool(_eternity.get("active",false)) or not _breaks.is_empty() or not _collision.is_empty()
	_bottle_layer.visible=bool(_potions.get("active",false))
	if _bottle_layer.visible:_bottle_layer.queue_redraw()
	if _front_dirty or frozen!=_last_frozen or not _lines.is_empty() or _blocked or was_blocked or _recovery_until_ms>0:
		_front.queue_redraw();_front_dirty=false
	_last_frozen=frozen
	if _recovery_until_ms>0 and now_ms>=_recovery_until_ms:_recovery_until_ms=0

func _partial_cached(line:Dictionary,fraction:float) -> PackedVector2Array:
	var points:PackedVector2Array=line.points
	var result:=PackedVector2Array([points[0]])
	var remaining:float=float(line.totalLength)*fraction
	for i:int in points.size()-1:
		var length:float=line.lengths[i]
		if remaining>=length:result.append(points[i+1]);remaining-=length
		else:
			if remaining>.001:result.append(points[i].lerp(points[i+1],remaining/maxf(.001,length)))
			break
	return result

func _bounce(value: float) -> float:
	return 1.0 - absf(fposmod(value, 2.0) - 1.0)

func _decode_points(values: Variant) -> PackedVector2Array:
	var points := PackedVector2Array()
	if not values is Array: return points
	for value: Variant in values:
		if value is Array and value.size() >= 2:
			points.append(_bounds.position + Vector2(float(value[0]), float(value[1])) * _bounds.size)
	return points

func _configure_stop_actor() -> void:
	if not is_instance_valid(_screen):return
	var actor:Dictionary=_actors.get("sakuya",{})
	var rect:Rect2=actor.get("rect",Rect2())
	var texture:Texture2D=actor.get("texture")
	var material:=_screen.material as ShaderMaterial
	if texture!=null:material.set_shader_parameter("actor_mask",texture)
	else:rect=Rect2()
	material.set_shader_parameter("actor_rect",Vector4(rect.position.x/maxf(size.x,1),rect.position.y/maxf(size.y,1),rect.size.x/maxf(size.x,1),rect.size.y/maxf(size.y,1)))

func _update_stop() -> void:
	if not is_instance_valid(_screen):return
	var frozen:=bool(_potions.get("active",false)) and _now_ms<float(_potions.get("frozenUntilMs",0))
	_screen.visible=frozen
	if not frozen:return
	var remaining:=maxf(0,float(_potions.get("frozenUntilMs",0))-_now_ms)
	(_screen.material as ShaderMaterial).set_shader_parameter("contraction",0.0 if _reduced else .018*sin(clampf(remaining/6945.0,0,1)*PI))

func advance_visual(delta: float) -> void:
	var dirty:=not _breaks.is_empty() or not _collision.is_empty()
	_pointer_age+=delta
	if _pointer_age>.16 and not _pointer_trail.is_empty():_pointer_trail=[];dirty=true
	for index:int in range(_breaks.size()-1,-1,-1):
		_breaks[index].age+=delta
		if float(_breaks[index].age)>=.60:_breaks.remove_at(index)
	if not _collision.is_empty():
		_collision.age+=delta
		if float(_collision.age)>.75:_collision={}
	if dirty and is_instance_valid(_front) and visible:_front.queue_redraw()

func set_pointer(point: Vector2, moving: bool = true) -> void:
	_pointer = point
	if moving and bool(_eternity.get("active", false)):
		_pointer_age = 0.0
		_pointer_trail.append(point)
		while _pointer_trail.size() > 5: _pointer_trail.pop_front()
	else:
		_pointer_trail = []
	if is_instance_valid(_front) and visible: _front.queue_redraw()

func reset_pointer() -> void:
	_pointer = Vector2(-10000, -10000); _pointer_trail = []; _pointer_age = 0.0
	if is_instance_valid(_front):_front.queue_redraw()

func play_event(event: Dictionary) -> void:
	var kind := str(event.get("kind", ""))
	if kind not in ["potionCollision", "enemyLineCut", "enemyLineCancelled", "bombUsed", "spellBreak", "lifeLost"]: return
	var event_id := str(event.get("id", ""))
	if not event_id.is_empty() and _seen.has(event_id): return
	if not event_id.is_empty(): _seen[event_id] = true
	var details: Dictionary = event.get("details", {})
	if kind == "potionCollision":
		var center := _bounds.get_center()
		for bottle: Dictionary in _bottles:
			if str(bottle.id) == str(details.get("bottleId", "")): center = bottle.position
		var changed_ids: PackedStringArray = []
		for changed: Dictionary in details.get("changed", []):
			var id := str(changed.get("id", ""))
			if id.begins_with("p-") and not bool(changed.get("wasSealed", false)):
				changed_ids.append(id)
		_collision = {"age":0.0, "center":center, "changedIds":changed_ids}
		if details.get("effect","")=="cut-block":
			_cut_blocked_until_ms=maxf(_cut_blocked_until_ms,float(details.get("cutBlockedUntilMs",0)))
			_timing_dirty=true;advance_timing(_now_ms)
	elif kind == "enemyLineCut":
		var cached: Dictionary = _line_cache.get(str(details.get("id", details.get("pendingId", ""))), {})
		var points := _decode_points(details.get("points", []))
		if points.is_empty(): points = cached.get("points", PackedVector2Array())
		var progress := float(details.get("progress", cached.get("progress", 0.0)))
		var started: Variant = details.get("startAtMs", cached.get("startAtMs"))
		var ended: Variant = details.get("endAtMs", cached.get("endAtMs"))
		if details.has("cutAtMs") and started != null and ended != null:
			progress = clampf((float(details.cutAtMs)-float(started))/maxf(1,float(ended)-float(started)),0,1)
		if points.size() > 1: _breaks.append({"points":_partial_path(points, progress), "age":0.0})
		_cancelled_lines[str(details.get("id", details.get("pendingId", "")))] = true
		_line_cache.erase(str(details.get("id", details.get("pendingId", ""))))
		_lines = _lines.filter(func(line: Dictionary) -> bool: return str(line.id) != str(details.get("id", details.get("pendingId", ""))))
	elif kind == "enemyLineCancelled":
		var id := str(details.get("id", details.get("pendingId", "")))
		_cancelled_lines[id] = true
		_line_cache.erase(id)
		_lines = _lines.filter(func(line: Dictionary) -> bool: return str(line.id) != id)
	else:
		for pending: Dictionary in _eternity.get("pending", []): _cancelled_lines[str(pending.get("id", ""))] = true
		_line_cache = {}; _lines = []; _breaks = []; _line_signature=-1
	if is_instance_valid(_front): _front.queue_redraw()

func _draw_front() -> void:
	if _front == null: return
	var frozen := bool(_potions.get("active", false)) and _now_ms < float(_potions.get("frozenUntilMs", 0))
	if bool(_potions.get("active", false)):
		if frozen: _draw_medicine_ring()
		elif _outward:_draw_outward_emitter()
	if bool(_eternity.get("active", false)):
		_draw_frozen_player()
		_draw_line_sources()
		for line: Dictionary in _lines: _draw_active_line(line)
		if _pointer_trail.size() > 1:
			_front.draw_polyline(PackedVector2Array(_pointer_trail), Color(.84,.42,1,.48) if _blocked else Color(.72,.96,1,.42), 13, true)
			_front.draw_polyline(PackedVector2Array(_pointer_trail), Color(.95,.70,1,.95) if _blocked else Color(1,1,1,.95), 3, true)
	for broken: Dictionary in _breaks: _draw_cut(broken)
	if not _collision.is_empty(): _draw_collision()
	_draw_pointer_status()

func _draw_bottles() -> void:
	for glyph:RefCounted in _bottle_glyphs:glyph.paint(_bottle_layer)
	_bottle_layer.draw_set_transform(Vector2.ZERO)

func _draw_medicine_ring() -> void:
	var actor: Dictionary = _actors.get("eirin", {})
	var rect: Rect2 = actor.get("rect", Rect2())
	var center := rect.get_center() if rect.has_area() else _bounds.get_center()
	var radius := minf(95, minf(_bounds.size.x, _bounds.size.y) * .17)
	_front.draw_arc(center, radius, 0, TAU, 80, Color(POTION, .40), 3, true)
	_front.draw_arc(center, radius + 12, 0, TAU, 80, Color(POTION, .18), 8, true)
	_front.draw_string_outline(FONT, center + Vector2(-110, radius+35), "永琳 · 长生不老药", HORIZONTAL_ALIGNMENT_CENTER, 220, 22, 5, Color("161024"))
	_front.draw_string(FONT, center + Vector2(-110, radius+35), "永琳 · 长生不老药", HORIZONTAL_ALIGNMENT_CENTER, 220, 22, Color("f2dcff"))

func _draw_outward_emitter()->void:
	# A stable launch ring identifies Sakuya as the source; no extra particles,
	# texture generation, or random visual trajectories are introduced.
	_front.draw_arc(_potion_origin,28,0,TAU,32,Color(POTION,.20),12,true)
	_front.draw_arc(_potion_origin,28,0,TAU,32,Color(POTION,.92),3,true)
	_front.draw_circle(_potion_origin,7,Color("fff1ff"))

func _draw_line_sources()->void:
	# High-frequency lines share two player sources. Draw their halos once,
	# rather than stacking 32 copies over the same numbers.
	for at:Vector2 in _source_markers:
		_front.draw_arc(at,24,0,TAU,32,Color(LINE,.20),10,true)
		_front.draw_arc(at,24,0,TAU,32,Color(LINE,.92),2.5,true)

func _draw_active_line(line: Dictionary) -> void:
	var points:PackedVector2Array=line.visiblePoints
	if points.size()<2:return
	# Three clear beam layers and an advancing head remain visible in reduced
	# mode. No future path, operator halos or repeated source rings are drawn.
	_front.draw_polyline(points,Color(LINE,.12),20,true)
	_front.draw_polyline(points,Color(LINE,.42),8,true)
	_front.draw_polyline(points,Color("fff5d4"),2.8,true)
	var tip:Vector2=points[-1]
	_front.draw_circle(tip,16,Color(LINE,.20))
	_front.draw_circle(tip,6,Color("fff7db"))

func _draw_frozen_player() -> void:
	for shape:Dictionary in _frozen_shapes:
		_front.draw_colored_polygon(shape.shape,Color(.34,.75,1,.12))
		_front.draw_polyline(shape.closed,Color(.72,.95,1,.92),3,true)


func _draw_pointer_status() -> void:
	if _pointer.x<-500 or not bool(_eternity.get("active",false)):return
	var recovering:=not _blocked and _now_ms<_recovery_until_ms
	if not _blocked and not recovering:return
	var color:=Color("d891ff") if _blocked else Color("a3ffe0")
	var radius:=40.0
	if not _reduced:radius+=sin(_now_ms*.0018)*2.0
	_front.draw_arc(_pointer,radius,0,TAU,64,Color(color,.20),18,true)
	_front.draw_arc(_pointer,radius,0,TAU,64,Color(color,.90),5,true)
	_front.draw_circle(_pointer,23,Color(.12,.035,.20,.94))
	if _blocked:
		var fraction:=clampf((_cut_blocked_until_ms-_now_ms)*REAL_MS_PER_CORE_MS/3000.0,0,1)
		_front.draw_arc(_pointer,radius+8,-PI/2,-PI/2+TAU*fraction,64,Color("ffe0ff"),4,true)
		STATUS.lock(_front,_pointer,Color("fff0ff"),1.4)
		STATUS.seconds(_front,_pointer+Vector2(0,66),(_cut_blocked_until_ms-_now_ms)*REAL_MS_PER_CORE_MS/1000.0,Color("fff0ff"))
	else:
		_front.draw_line(_pointer+Vector2(-11,0),_pointer+Vector2(-3,10),color,5,true)
		_front.draw_line(_pointer+Vector2(-3,10),_pointer+Vector2(14,-11),color,5,true)


func _draw_cut(entry: Dictionary) -> void:
	var points: PackedVector2Array = entry.points
	if points.size() < 2: return
	var age: float = entry.age
	if age < .18 or _reduced:
		_front.draw_polyline(points,Color(.4,.85,1,(1-age/.60)*.68),16,true)
		_front.draw_polyline(points,Color(.89,1,1,1-age/.60),3,true)
		for i in range(points.size()-1):
			for n in 8:
				var at := points[i].lerp(points[i+1],float(n)/8)
				_front.draw_line(at-Vector2(4,8),at+Vector2(4,8),Color(.8,.98,1,.85),2,true)
	else:
		var fraction := (age-.18)/.42
		for i in range(points.size()-1):
			for n in 13:
				var at := points[i].lerp(points[i+1],float(n)/13)+Vector2(sin(n*1.9)*50*fraction,40*fraction+55*fraction*fraction)
				_front.draw_colored_polygon(PackedVector2Array([at+Vector2(-4,-7),at+Vector2(6,0),at+Vector2(-3,5)]),Color(.7,.96,1,1-fraction))

func _draw_collision() -> void:
	var age: float = _collision.age
	var fraction := clampf(age/.75,0,1)
	var center: Vector2 = _collision.center
	if age < .09 and not _reduced:
		_front.draw_rect(Rect2(Vector2.ZERO,size),Color(1,.82,.94,(1-age/.09)*.25))
	_front.draw_arc(center,45+190*fraction,0,TAU,80,Color(POTION,1-fraction),5,true)
	for id: String in _collision.get("changedIds", []):
		if not _hands.has(id): continue
		var rect: Rect2 = _hands[id]
		var at := rect.get_center()
		_front.draw_arc(at,35+45*fraction,0,TAU,48,Color(POTION,(1-fraction)*.8),3,true)
		_front.draw_string_outline(FONT,at+Vector2(-55,-25-25*fraction),"99",HORIZONTAL_ALIGNMENT_CENTER,110,38,6,Color(.18,.04,.27,1-fraction))
		_front.draw_string(FONT,at+Vector2(-55,-25-25*fraction),"99",HORIZONTAL_ALIGNMENT_CENTER,110,38,Color(1,.83,1,1-fraction))

func _partial_path(points: PackedVector2Array, fraction: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	if points.is_empty(): return result
	result.append(points[0])
	var total := 0.0
	for i in range(points.size()-1): total += points[i].distance_to(points[i+1])
	var remaining := total * clampf(fraction,0,1)
	for i in range(points.size()-1):
		var segment := points[i].distance_to(points[i+1])
		if remaining >= segment:
			result.append(points[i+1]);remaining-=segment
		else:
			if remaining > .001: result.append(points[i].lerp(points[i+1],remaining/maxf(.001,segment)))
			break
	return result

func cancel_all() -> void:
	_snapshot={};_potions={};_eternity={};_bottles=[];_lines=[];_breaks=[];_collision={};_line_cache={};_cancelled_lines={};_seen={}
	_bottle_signature=-1;_line_signature=-1;_geometry_signature=-1;_frozen_shapes=[];_source_markers=PackedVector2Array();_outward=false;_timing_dirty=true
	_blocked=false;_cut_blocked_until_ms=0;_blocked_tenths=-1;_blocked_text="";_recovery_until_ms=0
	for glyph:RefCounted in _bottle_glyphs:glyph.visible=false
	reset_pointer()
	if is_instance_valid(_screen):_screen.hide()
	hide()

func debug_visual_state() -> Dictionary:
	return {"active":visible,"bounds":_bounds,"nowMs":_now_ms,"bottles":_bottles.duplicate(true),"lines":_lines.duplicate(true),"breakCount":_breaks.size(),"collision":_collision.duplicate(true),"pointerTrailCount":_pointer_trail.size(),"timeStopActive":is_instance_valid(_screen) and _screen.visible,"playerFrozen":bool(_eternity.get("active",false)),"reduced":_reduced,"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"selfProcessing":is_processing(),"cutBlocked":_blocked,"cutBlockedUntilMs":_cut_blocked_until_ms,"cutLabel":_blocked_text,"recoveryVisible":_now_ms<_recovery_until_ms,"glyphCount":_bottle_glyphs.size(),"geometryBuilds":geometry_builds,"positionUpdates":position_updates,"lineGeometryBuilds":line_geometry_builds,"bottleDrawBuilds":_glyph_build_count(),"visibleBottleCount":_bottles.filter(func(row:Dictionary)->bool:return row.visible).size(),"sourceMarkerCount":_source_markers.size(),"lineCacheSize":_line_cache.size()}

func _glyph_build_count() -> int:
	var total:=0
	for glyph:RefCounted in _bottle_glyphs:total+=int(glyph.geometry_builds)
	return total
