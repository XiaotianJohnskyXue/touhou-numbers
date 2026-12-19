extends Control
const STATUS=preload("res://vfx/tn_status_symbols.gd")
## Public bullet trajectories only. Core owns hits, lives, RNG and drag interruption.
## Three shared texture/mesh batches; no per-bullet nodes, polygons, timers or input.
const GLYPH=preload("res://ui/chudama_visual.gd")
const TRAJECTORY=preload("res://core/tn_cursor_bullets.gd")
const MAX_BULLETS:=1024
const SHAPES:=["orb","diamond","rice"]
var _batches:Dictionary={}
var _front:Control
var _rows:Array=[]
var _state:Dictionary={}
var _bounds:=Rect2()
var _phase:=""
const TINTS:={"blue":Color(.20,.65,1),"purple":Color(.76,.38,1),"red":Color(1,.25,.36),"green":Color(.35,1,.48),"yellow":Color(1,.88,.24)}
var _cache_key:=""
var _row_cache:Dictionary={}
var _slot_ids:Array=[]
var _counts:=PackedInt32Array([0,0,0])
var _cull_bounds:=Rect2()
var row_builds:=0
var color_uploads:=0
var _pointer_safe:=false
var _pointer_blocked:=false
var _now_ms:=-1.0
var _reduced:=false
var _pointer:=Vector2(-10000,-10000)
var _dragging:=false
var _bursts:Array=[]
var _seen:Dictionary={}
var geometry_builds:=0
var position_updates:=0
var visible_bullets:=0
var truncated_bullets:=0
var _ribbon_nodes: Array[Dictionary] = []
var _ribbon_root: Control
var _ribbons: Array = []
var ribbon_updates := 0
var ribbon_geometry_builds := 0
var _ribbon_geometry: Dictionary = {}
var _formation_cache:Dictionary={}
var _formation_ids:PackedStringArray=[]
var _formation_rows:Array=[]
var formation_builds:=0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);set_process(false)
	var shader:=Shader.new()
	shader.code="shader_type canvas_item; render_mode unshaded; varying vec4 instance_tint; void vertex(){instance_tint=COLOR;} void fragment(){ vec4 source=texture(TEXTURE,UV); float saturation=max(source.r,max(source.g,source.b))-min(source.r,min(source.g,source.b)); vec3 hue=vec3(max(source.r,max(source.g,source.b)))*instance_tint.rgb; COLOR=vec4(mix(source.rgb,hue,clamp(saturation*1.6,0.0,1.0)),source.a*instance_tint.a); }"
	var material:=ShaderMaterial.new();material.shader=shader
	for shape:String in SHAPES:
		var node:=MultiMeshInstance2D.new();var mesh:=QuadMesh.new();mesh.size=Vector2.ONE*2
		var batch:=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_2D;batch.use_colors=true
		batch.mesh=mesh;batch.instance_count=MAX_BULLETS;batch.visible_instance_count=0
		node.multimesh=batch;node.texture=GLYPH.texture_for(shape);node.material=material;add_child(node);_batches[shape]=node
		var slots:=PackedStringArray();slots.resize(MAX_BULLETS);_slot_ids.append(slots)
	_front=Control.new();_front.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ribbon_root = Control.new()
	_ribbon_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_root.clip_contents = true
	add_child(_ribbon_root)
	# Thirty-pixel pitch / sixty-pixel bead diameter = exactly 50% overlap.
	var glyph := Image.create(30,64,false,Image.FORMAT_RGBA8)
	var cap_image:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 30:
			var r := Vector2(minf(float(x),30.0-x),y-31.5).length()/30
			var alpha := clampf((1-r)*7,0,1)
			var luminance := .65+.35*clampf((.7-r)*4,0,1)
			glyph.set_pixel(x,y,Color(luminance,luminance,luminance,alpha))
		for x:int in 64:
			var r:float=Vector2(x-31.5,y-31.5).length()/30
			var alpha:float=clampf((1-r)*7,0,1)
			var luminance:float=.65+.35*clampf((.7-r)*4,0,1)
			cap_image.set_pixel(x,y,Color(luminance,luminance,luminance,alpha))
	var texture := ImageTexture.create_from_image(glyph)
	var cap_texture:=ImageTexture.create_from_image(cap_image)
	for index: int in 8:
		var under := Line2D.new()
		under.antialiased = true
		under.begin_cap_mode = Line2D.LINE_CAP_ROUND
		under.end_cap_mode = Line2D.LINE_CAP_ROUND
		_ribbon_root.add_child(under)
		var beads := Line2D.new()
		beads.texture = texture
		beads.texture_mode = Line2D.LINE_TEXTURE_TILE
		beads.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		beads.antialiased = true
		_ribbon_root.add_child(beads)
		var cap_start:=Sprite2D.new();cap_start.texture=cap_texture;_ribbon_root.add_child(cap_start)
		var cap_end:=Sprite2D.new();cap_end.texture=cap_texture;_ribbon_root.add_child(cap_end)
		_ribbon_nodes.append({"under":under,"beads":beads,"capStart":cap_start,"capEnd":cap_end})
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);_front.draw.connect(_draw_front);add_child(_front);hide()

func sync_snapshot(snapshot:Dictionary,bounds:Rect2,reduced:bool=false)->void:
	var run:Dictionary=snapshot.get("run",{})
	var phase:=str(run.get("phaseId",""))
	if phase!=_phase:cancel_all();_phase=phase
	_state=snapshot.get("spell",{}).get("cursorBullets",{})
	_ribbons = _state.get("ribbons",[])
	_ribbon_root.position = bounds.position
	_ribbon_root.size = bounds.size
	var epoch:int=int(snapshot.get("timing",{}).get("phaseStartMs",0))
	var key:=str(_state.get("trajectoryKey",[phase,epoch,run.get("difficulty"),_state.get("mode"),bounds.size]))
	# Core guarantees immutable row geometry within this phase/epoch/aspect key.
	# No position data is hashed; immutable tints, bases and row objects are reused.
	var reset:bool=key!=_cache_key or bounds!=_bounds
	if reset:
		_row_cache.clear();_ribbon_geometry.clear();_formation_cache.clear();_formation_ids.clear();_formation_rows.clear();_cache_key=key;geometry_builds+=1
		for i:int in _slot_ids.size():_slot_ids[i].fill("")
		for pair:Dictionary in _ribbon_nodes:pair.key=""
	_bounds=bounds;_reduced=reduced;_cull_bounds=bounds.grow(maxf(8,bounds.size.y*.06))
	var incoming:Array=_state.get("bullets",[]) if _state.get("active",false) else []
	if _state.has("formations") and bool(_state.get("active",false)):
		var ids:=PackedStringArray()
		for formation:Dictionary in _state.formations:
			var id:String=str(formation.id);ids.append(id)
			if not _formation_cache.has(id):
				_formation_cache[id]=TRAJECTORY.formation_trajectories(formation)
				formation_builds+=1
		if ids!=_formation_ids:
			_formation_ids=ids;_formation_rows=[]
			for id:String in ids:_formation_rows.append_array(_formation_cache[id])
			for id:String in _formation_cache.keys():
				if id not in ids:_formation_cache.erase(id)
		incoming=_formation_rows
	var next_rows:Array=[];var membership_changed:bool=reset or incoming.size()!=_rows.size()
	if not membership_changed:
		for index:int in incoming.size():
			if str(incoming[index].get("id",index)) != _rows[index].id:
				membership_changed=true;break
	if not membership_changed:
		advance_timing(float(snapshot.get("timing",{}).get("nowMs",_state.get("nowMs",0))))
		visible=bool(_state.get("active",false)) or not _bursts.is_empty()
		if is_instance_valid(_front):_front.queue_redraw()
		return
	truncated_bullets=maxi(0,incoming.size()-MAX_BULLETS)
	for index:int in mini(incoming.size(),MAX_BULLETS):
		var row:Dictionary=incoming[index];var id:=str(row.get("id",index))
		if not _row_cache.has(id):
			var raw_shape:=str(row.get("shape","orb"))
			var shape:String=raw_shape if raw_shape in SHAPES else "orb"
			var origin:Array=row.get("origin",row.get("position",[.5,.5]));var velocity:Array=row.get("velocity",[0,0])
			var v:=Vector2(float(velocity[0]),float(velocity[1]));var angle:float=0 if shape=="orb" else v.angle()+PI/2
			var radius:float=maxf(1,float(row.get("radius",.016))*bounds.size.y)
			var basis:=Transform2D(angle,Vector2.ONE*radius*1.5,0,Vector2.ZERO)
			_row_cache[id]={"id":id,"shape":shape,"shapeIndex":SHAPES.find(shape),"color":str(row.get("color","blue")),"tint":TINTS.get(str(row.get("color","blue")),TINTS.blue),"trajectory":{"origin":origin,"velocity":velocity,"startedAtMs":row.get("startedAtMs",0)},"start":float(row.get("startedAtMs",0)),"end":float(row.get("expiresAtMs",INF)),"radius":radius,"axisX":basis.x,"axisY":basis.y,"batch":_batches[shape].multimesh,"position":Vector2.ZERO,"visible":false}
			row_builds+=1
		var cached:Dictionary=_row_cache[id]
		next_rows.append(cached)
		if not membership_changed and (_rows.size()<=index or _rows[index].id!=id):membership_changed=true
	_rows=next_rows
	var now:float=float(snapshot.get("timing",{}).get("nowMs",_state.get("nowMs",0)))
	if _row_cache.size()>MAX_BULLETS*2:
		for id:String in _row_cache.keys():
			if float(_row_cache[id].end)<now:_row_cache.erase(id)
	if membership_changed:_now_ms=-1
	advance_timing(now)
	visible=bool(_state.get("active",false)) or not _bursts.is_empty()
	if is_instance_valid(_front):_front.queue_redraw()

func advance_timing(now_ms:float)->void:
	if is_equal_approx(_now_ms,now_ms):return
	_now_ms=now_ms;position_updates+=1;visible_bullets=0;_counts.fill(0)
	_update_ribbons(now_ms)
	for row:Dictionary in _rows:
		row.visible=bool(_state.get("active",false)) and now_ms>=row.start and now_ms<row.end
		if not row.visible:continue # Public lookahead rows must never appear early.
		row.position=_bounds.position+TRAJECTORY.position_at(row.trajectory,now_ms)*_bounds.size
		if not _cull_bounds.has_point(row.position):row.visible=false;continue
		var shape:int=row.shapeIndex;var slot:int=_counts[shape];_counts[shape]=slot+1;visible_bullets+=1
		var batch:MultiMesh=row.batch
		batch.set_instance_transform_2d(slot,Transform2D(row.axisX,row.axisY,row.position))
		if _slot_ids[shape][slot]!=row.id:
			_slot_ids[shape][slot]=row.id;batch.set_instance_color(slot,row.tint);color_uploads+=1
	for index:int in SHAPES.size():_batches[SHAPES[index]].multimesh.visible_instance_count=_counts[index]
	var safe:bool=now_ms<float(_state.get("invulnerableUntilMs",0))
	var blocked: bool = now_ms < float(_state.get("blockedUntilMs",0))
	if blocked != _pointer_blocked:
		_pointer_blocked = blocked
		if is_instance_valid(_front): _front.queue_redraw()
	if safe!=_pointer_safe:
		_pointer_safe=safe
		if is_instance_valid(_front):_front.queue_redraw()

func set_pointer(point:Vector2,dragging:bool=false)->void:
	if _pointer==point and _dragging==dragging:return
	_pointer=point;_dragging=dragging
	if is_instance_valid(_front):_front.queue_redraw()

func reset_pointer()->void:set_pointer(Vector2(-10000,-10000),false)

func play_event(event:Dictionary)->void:
	if str(event.get("kind",""))!="cursorBulletHit":return
	var details:Dictionary=event.get("details",{})
	var token:=str(event.get("id",str(event.get("atMs",_now_ms))+"/"+str(details.get("bulletId",""))))
	if _seen.has(token):return
	_seen[token]=true
	var point:Array=details.get("position",[.5,.5])
	_bursts.append({"position":_bounds.position+Vector2(float(point[0]),float(point[1]))*_bounds.size,"age":0.0,"life":details.get("effect")=="life-loss"})
	while _bursts.size()>8:_bursts.pop_front()
	if is_instance_valid(_front):_front.queue_redraw()

func advance_visual(delta:float)->void:
	if _bursts.is_empty():return
	for index:int in range(_bursts.size()-1,-1,-1):
		_bursts[index].age+=delta
		if _bursts[index].age>=.65:_bursts.remove_at(index)
	_front.queue_redraw()

func cancel_all()->void:
	_state={};_rows=[];_row_cache.clear();_ribbon_geometry.clear();_formation_cache.clear();_formation_ids.clear();_formation_rows.clear();_cache_key="";_now_ms=-1;_bursts=[];_seen={};visible_bullets=0
	reset_pointer()
	_ribbons = []
	for pair: Dictionary in _ribbon_nodes:
		pair.key=""
		pair.under.hide()
		pair.beads.hide();pair.capStart.hide();pair.capEnd.hide()
	for node:MultiMeshInstance2D in _batches.values():node.multimesh.visible_instance_count=0
	hide()

func _draw_front()->void:
	if _now_ms < float(_state.get("blockedUntilMs",0)) and _bounds.has_point(_pointer):
		_front.draw_circle(_pointer,22,Color(.15,.28,.48,.9))
		var left:float=float(_state.blockedUntilMs)-_now_ms
		_front.draw_arc(_pointer,32,-PI/2,-PI/2+TAU*clampf(left/8333.0,0,1),48,Color("a8e9ff"),5,true)
		STATUS.seconds(_front,_pointer+Vector2(0,48),left*.00018,Color("d1f6ff"))
		for angle: float in [0.0,PI/3,PI*2/3]:
			var d := Vector2(cos(angle),sin(angle))*18
			_front.draw_line(_pointer-d,_pointer+d,Color("d1f6ff"),3,true)
	if bool(_state.get("active",false)) and _bounds.has_point(_pointer):
		var danger:bool=_state.get("mode")=="life" or _dragging
		var safe:bool=_now_ms<float(_state.get("invulnerableUntilMs",0))
		var color:=Color("ffcda1") if danger and not safe else Color("9ef4ff")
		_front.draw_circle(_pointer,4.5,Color("10234c"));_front.draw_circle(_pointer,2.3,Color.WHITE)
		_front.draw_arc(_pointer,10.5,0,TAU,24,color,2.6,true)
		if danger:_front.draw_arc(_pointer,15,0,TAU,32,Color(color,.55),1.5,true)
	for burst:Dictionary in _bursts:
		var p:Vector2=burst.position;var age:float=burst.age/.65
		var color:=Color("ff9b7b") if burst.life else Color("aeeeff")
		var radius:float=28 if _reduced else 12+age*82
		_front.draw_arc(p,radius,0,TAU,48,Color(color,1-age),5*(1-age)+1,true)
		_front.draw_line(p+Vector2(-18,-18),p+Vector2(18,18),Color(color,1-age),3,true)
		_front.draw_line(p+Vector2(18,-18),p+Vector2(-18,18),Color(color,1-age),3,true)

func debug_visual_state()->Dictionary:
	var rows:Array=[]
	for row:Dictionary in _rows:
		var value:Dictionary=row.duplicate();value.erase("batch");rows.append(value)
	return {"ribbonCount":_ribbons.size(),"ribbonUpdates":ribbon_updates,"ribbonGeometryBuilds":ribbon_geometry_builds,"formationBuilds":formation_builds,"cachedFormations":_formation_cache.size(),"active":visible,"phase":_phase,"mode":_state.get("mode",""),"nowMs":_now_ms,"bounds":_bounds,"rows":rows,"visibleBullets":visible_bullets,"truncatedBullets":truncated_bullets,"geometryBuilds":geometry_builds,"rowBuilds":row_builds,"colorUploads":color_uploads,"cachedRows":_row_cache.size(),"positionUpdates":position_updates,"batchCount":_batches.size(),"selfProcessing":is_processing(),"reduced":_reduced,"dragging":_dragging,"pointer":_pointer}

func _update_ribbons(now_ms: float) -> void:
	# The core curve is a rigid rotation in pixel space. Cache each complete
	# 97-point curve once per row, then let CanvasItem rotate the fixed GPU strip.
	var aspect := _bounds.size.x/maxf(1,_bounds.size.y)
	for i: int in _ribbon_nodes.size():
		var pair: Dictionary = _ribbon_nodes[i]
		if i >= _ribbons.size():
			pair.under.hide(); pair.beads.hide();pair.capStart.hide();pair.capEnd.hide(); continue
		var row: Dictionary = _ribbons[i]
		var visible_path := now_ms >= float(row.get("warningAtMs",row.startedAtMs)) and now_ms < float(row.expiresAtMs)
		pair.under.visible = visible_path
		pair.beads.visible = visible_path
		pair.capStart.visible=visible_path;pair.capEnd.visible=visible_path
		if not visible_path: continue
		var key:String=str(row.id)
		if not _ribbon_geometry.has(key):
			var points:PackedVector2Array=TRAJECTORY.ribbon_points(row,float(row.startedAtMs),aspect)
			for j:int in points.size():points[j]=(points[j]-Vector2(.5,.5))*_bounds.size
			_ribbon_geometry[key]=points
			ribbon_geometry_builds+=1
		if pair.get("key","")!=key:
			pair.key=key
			pair.under.points=_ribbon_geometry[key]
			pair.beads.points=_ribbon_geometry[key]
			pair.under.position=_bounds.size*.5
			pair.beads.position=_bounds.size*.5
		var angle:float=float(row.direction)*TAU*2.5*maxf(0,now_ms-float(row.startedAtMs))/float(row.spinMs)
		pair.under.rotation=angle;pair.beads.rotation=angle
		var color:Color=TINTS.get(str(row.get("color","blue")),TINTS.blue)
		var width:=maxf(5,float(row.get("radius",.011))*_bounds.size.y*2)
		var warning:bool=now_ms<float(row.startedAtMs)
		pair.under.width=width*(.55 if warning else 1.0)
		pair.under.default_color=Color(color,.16 if warning else .30)
		pair.beads.width=width*(.90 if warning else 1.45)
		pair.beads.modulate=Color(color.lightened(.50),.45 if warning else 1.0)
		# Two cached endpoint sprites complete the first/last bead; the strip
		# itself starts at half a repeated texture and would crop the center cap.
		pair.capStart.position=pair.beads.position+pair.beads.points[0].rotated(angle)
		pair.capEnd.position=pair.beads.position+pair.beads.points[-1].rotated(angle)
		for cap:Sprite2D in [pair.capStart,pair.capEnd]:
			cap.scale=Vector2.ONE*pair.beads.width/64.0;cap.modulate=pair.beads.modulate
		ribbon_updates+=1
	if _ribbon_geometry.size()>16:
		var current:Dictionary={}
		for row:Dictionary in _ribbons:current[str(row.id)]=true
		for key:String in _ribbon_geometry.keys():
			if not current.has(key):_ribbon_geometry.erase(key)
