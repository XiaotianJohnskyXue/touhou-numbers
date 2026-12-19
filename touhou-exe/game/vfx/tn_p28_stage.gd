extends Control
const STATUS=preload("res://vfx/tn_status_symbols.gd")
## Public P28 presentation only. Main supplies all clocks, pauses and outcomes.
signal entry_finished
const GEOMETRY=preload("res://core/tn_p28_geometry.gd")
const FATE=preload("res://core/tn_fate_coins.gd")
const MK=preload("res://core/tn_mokou.gd")
const PROJECTILE_GEOMETRY=preload("tn_projectile_visual_geometry.gd")
const FONT=preload("res://assets/fonts/ui.otf")
const ENTRY_SECONDS=2.4
const NAMES={"flandre":"芙兰朵露","yuyuko":"西行寺幽幽子","mokou":"藤原妹红","komachi":"小野塚小町"}
var _resolver:Callable
var _textures:Dictionary={}
var _state:Dictionary={}
var _actors:Dictionary={}
var _bounds:=Rect2()
var _now:=0.0
var _phase:=""
var _reduced:=false
var _pointer:=Vector2(-10000,-10000)
var _entry_key:=""
var _entry_age:=-1.0
var _bursts:Array[Dictionary]=[]
var _seen:Dictionary={}
var _coin_batch:MultiMeshInstance2D
var _coin_ids:PackedStringArray=[]
var _cache_updates:=0
var _phoenix_shapes:Array[Dictionary]=[]
var _projectile_geometry=PROJECTILE_GEOMETRY.new()

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	var image:=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y:int in 64:
		for x:int in 64:
			var p:=Vector2(x-31.5,y-31.5);var radius:=p.length()
			var alpha:=clampf(30-radius,0,1)
			var hole:=absf(p.x)<6 and absf(p.y)<6
			var color:=Color("ffd94f")
			if radius>24:color=Color("a95e14")
			elif radius>21:color=Color("fff1ad")
			elif hole:color=Color("463323")
			color.a=alpha;image.set_pixel(x,y,color)
	_coin_batch=MultiMeshInstance2D.new()
	var mesh:=QuadMesh.new();mesh.size=Vector2.ONE*2
	var batch:=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_2D;batch.use_colors=true;batch.mesh=mesh
	batch.instance_count=128;batch.visible_instance_count=0
	_coin_batch.multimesh=batch;_coin_batch.texture=ImageTexture.create_from_image(image);add_child(_coin_batch)
	_coin_ids.resize(128);_coin_ids.fill("")
	hide()

func bind_assets(resolver:Callable)->void:
	_resolver=resolver
	_textures.clear()
	for character:String in ["flandre","alice","yuyuko","mokou","komachi"]:
		for state:String in ["neutral","confident"]:_asset("portrait_"+character+"_"+state)
	for i:int in 5:_asset("prop_doll_"+str(i))

func _asset(id:String)->Texture2D:
	if _textures.has(id):return _textures[id]
	var result:Texture2D=_resolver.call(id) as Texture2D if _resolver.is_valid() else null
	if result==null and id.begins_with("portrait_") and not id.ends_with("_neutral"):
		var family:=id.rsplit("_",true,1)[0]
		result=_resolver.call(family+"_neutral") as Texture2D if _resolver.is_valid() else null
	_textures[id]=result;_cache_updates+=1
	return result

func sync_snapshot(snapshot:Dictionary,bounds:Rect2,reduced:bool=false,actor_visuals:Dictionary={})->void:
	var phase:String=str(snapshot.get("run",{}).get("phaseId",""))
	if phase!=_phase:
		_bursts.clear();_seen.clear();_entry_age=-1
		_projectile_geometry.clear()
		_phase=phase
	_state=snapshot.get("spell",{}).get("fateCoins",{})
	_projectile_geometry.retain(_state.get("projectiles",[]) if _state.get("active",false) else [])
	_bounds=bounds;_reduced=reduced;_actors=actor_visuals
	visible=bool(_state.get("active",false)) or phase in ["flandre-alone","flandre-mokou-tobe"]
	advance_timing(float(snapshot.get("timing",{}).get("nowMs",0)))

func begin_entry(snapshot:Dictionary,bounds:Rect2,reduced:bool=false,actor_visuals:Dictionary={})->bool:
	if str(snapshot.get("run",{}).get("phaseId",""))!="flandre-alone":return false
	var key:=str(snapshot.run.phaseId)+":"+str(snapshot.timing.get("phaseStartMs",0))
	if key==_entry_key:return false
	sync_snapshot(snapshot,bounds,reduced,actor_visuals)
	_entry_key=key;_entry_age=0;show();queue_redraw()
	return true

func advance_visual(delta:float)->void:
	if not visible:return
	if _entry_age>=0:
		_entry_age+=maxf(0,delta)
		if _entry_age>=ENTRY_SECONDS:
			_entry_age=-1;entry_finished.emit()
	for i:int in range(_bursts.size()-1,-1,-1):
		_bursts[i].age+=maxf(0,delta)
		if _bursts[i].age>.8:_bursts.remove_at(i)
	queue_redraw()

func advance_timing(now_ms:float)->void:
	_now=now_ms
	if _coin_batch==null:return
	var count:=0
	if bool(_state.get("active",false)):
		for row:Dictionary in _state.get("coins",[]):
			if now_ms<float(row.startedAtMs) or now_ms>=float(row.expiresAtMs) or count>=128:continue
			var at:=_pixel(FATE.position_at(row,now_ms))
			var radius:float=maxf(12,float(row.get("radius",.019))*_bounds.size.y)
			_coin_batch.multimesh.set_instance_transform_2d(count,Transform2D(0,Vector2.ONE*radius,0,at))
			if _coin_ids[count]!=str(row.id):
				_coin_ids[count]=str(row.id);_coin_batch.multimesh.set_instance_color(count,Color.WHITE)
			count+=1
	_coin_batch.multimesh.visible_instance_count=count
	queue_redraw()

func set_pointer(point:Vector2)->void:
	_pointer=point

func play_event(event:Dictionary)->void:
	if event.get("kind") not in ["fateHit","fateCoinCollected"]:return
	var id:String=str(event.get("id",""))
	if _seen.has(id):return
	_seen[id]=true
	var d:Dictionary=event.get("details",{});var p:Array=d.get("position",[.5,.5])
	_bursts.append({"age":0.0,"position":_pixel(Vector2(p[0],p[1])),"hit":event.kind=="fateHit","amount":int(d.get("amount",1))})
	if _bursts.size()>20:_bursts.pop_front()
	queue_redraw()

func cancel_all()->void:
	_state={};_actors={};_entry_age=-1;_entry_key="";_bursts.clear();_seen.clear()
	_projectile_geometry.clear()
	if _coin_batch!=null:_coin_batch.multimesh.visible_instance_count=0
	hide();queue_redraw()

func _pixel(point:Vector2)->Vector2:return _bounds.position+point*_bounds.size

func _draw_texture(id:String,rect:Rect2,tint:Color=Color.WHITE)->void:
	var texture:Texture2D=_asset(id)
	if texture==null:return
	var ratio:float=float(texture.get_width())/texture.get_height()
	var target:=Rect2(Vector2(rect.get_center().x-rect.size.y*ratio*.5,rect.position.y),Vector2(rect.size.y*ratio,rect.size.y))
	draw_texture_rect(texture,target,false,tint)

func _draw()->void:
	if not visible or not _bounds.has_area():return
	if _phase=="flandre-alone":_draw_possession()
	elif _phase=="flandre-mokou-tobe":_draw_alice()
	if bool(_state.get("active",false)):_draw_fate()
	for burst:Dictionary in _bursts:
		var age:float=burst.age/.8;var color:Color=Color("ff826a") if burst.hit else Color("ffe68c")
		draw_arc(burst.position,15+age*65,0,TAU,32,Color(color,1-age),4,true)
		draw_string(FONT,burst.position+Vector2(-18,-25-age*35),"♥ −1" if burst.hit else "+1",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color(color,1-age))

func _draw_possession()->void:
	var reimu:=Rect2(_pixel(Vector2(.5,.78))-Vector2(100,160),Vector2(200,320))
	var doll:=Rect2(_pixel(Vector2(.5,.26))-Vector2(110,110),Vector2(220,220))
	for id:String in _actors:
		if "reimu" in id:reimu=_actors[id].rect
		elif "doll" in id:doll=_actors[id].rect
	var progress:float=1.0 if _entry_age<0 else clampf(_entry_age/ENTRY_SECONDS,0,1)
	var ghost_rect:=Rect2(reimu.get_center()-Vector2(reimu.size.x*.85,reimu.size.y*.85),reimu.size*1.7)
	var arrive:float=smoothstep(.22,.82,progress)
	ghost_rect.position+=Vector2(_bounds.size.x*.35,-_bounds.size.y*.32)*(1-arrive)
	_draw_texture("portrait_flandre_confident",ghost_rect,Color(1,.85,.9,.42*arrive))
	if _entry_age>=0:
		var bear_progress:float=smoothstep(0,.5,progress)
		var position:Vector2=doll.position+Vector2(_bounds.size.x*.55,0)*(1-bear_progress)
		_draw_texture("prop_doll_0",Rect2(position,doll.size),Color(1,1,1,bear_progress))
		var center:Vector2=reimu.get_center()
		draw_arc(center,80+sin(progress*PI)*90,-PI,PI,64,Color(1,.55,.7,.6*sin(progress*PI)),8,true)
		for i:int in 8:
			var angle:float=i*TAU/8+progress*TAU
			var p:=center+Vector2(cos(angle),sin(angle))*(60+130*(1-progress))
			draw_circle(p,5,Color(1,.75,.86,sin(progress*PI)))

func _draw_alice()->void:
	var rect:=alice_rect()
	_draw_texture("portrait_alice_confident",rect)
	var hand:=rect.position+rect.size*Vector2(.65,.52)
	for i:int in 4:
		var gate:=_pixel(Vector2(.42,.34+i*.11))
		draw_line(hand,gate,Color(.7,.84,1,.24),5,true)
		draw_line(hand,gate,Color(.87,.94,1,.9),1.4,true)
		draw_arc(gate,33,0,TAU,24,Color(.65,.8,1,.45),2,true)

func alice_rect()->Rect2:
	# Keep the puppeteer above her four side gates, below the complete HUD.
	var scale:float=minf(1.0,_bounds.size.x/1820.0)
	return Rect2(_pixel(Vector2(.42,.23))-Vector2(40,60)*scale,Vector2(80,120)*scale)

func _draw_fate()->void:
	var phase_start:float=float(_state.get("phaseStartMs",0))
	var aspect:float=_bounds.size.x/maxf(1,_bounds.size.y)
	for row:Dictionary in _state.get("actors",[]):
		var character:String=str(row.character)
		var center:=_pixel(GEOMETRY.actor_position(character,_now,phase_start))
		var h:float=minf(220,_bounds.size.y*.28)
		_draw_texture("portrait_"+character+"_confident",Rect2(center-Vector2(h/3,h*.5),Vector2(h*2/3,h)))
		draw_string(FONT,center+Vector2(-65,h*.5+15),str(NAMES.get(character,character)),HORIZONTAL_ALIGNMENT_CENTER,130,18,Color("f2dfcc"))
	for row:Dictionary in _state.get("projectiles",[]):
		if _now<float(row.startedAtMs) or _now>=float(row.expiresAtMs):continue
		var points:PackedVector2Array=FATE.projectile_points(row,_now,aspect)
		for i:int in points.size():points[i]=_pixel(points[i])
		if points.size()<3:continue
		var center:=_pixel(FATE.position_at(row,_now))
		if row.kind=="orb":_paint_orb(center,_bounds.size.y*.043*(2.0 if _state.get("bonus",false) else 1.0))
		elif row.kind=="butterfly":_paint_butterfly(row,center,points)
		else:_paint_phoenix(row,center,points)
	if _bounds.has_point(_pointer):
		var blocked:bool=_now<float(_state.get("collectionBlockedUntilMs",0))
		var color:=Color("ff765c") if blocked else Color("ffe68c")
		# Tiny central damage point stays unchanged; outer ring is pickup-only.
		var pickup_radius:float=maxf(19,_bounds.size.y*float(_state.get("pickupRadius",.0375)))
		draw_circle(_pointer,6,color)
		draw_circle(_pointer,pickup_radius,Color(color,.08))
		draw_arc(_pointer,pickup_radius,0,TAU,48,color,2.5,true)
		if blocked:
			draw_line(_pointer+Vector2(-16,-16),_pointer+Vector2(16,16),Color.WHITE,4,true)
			draw_line(_pointer+Vector2(-16,16),_pointer+Vector2(16,-16),Color.WHITE,4,true)

	var remaining:float=maxf(0,float(_state.get("collectionBlockedUntilMs",0))-_now)
	if remaining>0:
		var width:float=minf(400,_bounds.size.x*.34)
		var panel:=Rect2(_bounds.get_center()-Vector2(width*.5+18,45),Vector2(width+36,104))
		draw_rect(panel,Color(.12,.025,.045,.94))
		draw_rect(panel,Color(1,.41,.28,.9),false,2)
		STATUS.lock(self,panel.position+Vector2(46,29),Color("ffe3cc"),1.3)
		STATUS.seconds(self,panel.position+Vector2(panel.size.x*.5,29),remaining*.00018,Color("ffe3cc"))
		var bar:=Rect2(panel.position+Vector2(18,57),Vector2(width,21))
		draw_rect(bar,Color(.22,.10,.15))
		draw_rect(Rect2(bar.position,Vector2(bar.size.x*clampf(remaining/(2.0/.00018),0,1),bar.size.y)),Color("ff9464"))

func _paint_orb(center:Vector2,radius:float)->void:
	# Broad colored aura, then a white-hot nucleus; all rings are fixed draws.
	for i:int in range(4,0,-1):draw_circle(center,radius*(1+i*.10),Color(.50,.35,1,.035*i))
	draw_circle(center,radius,Color(.54,.40,1,.92))
	draw_arc(center,radius*.87,0,TAU,48,Color(.78,.75,1,.94),3,true)
	draw_circle(center,radius*.66,Color(.85,.83,1,.96))
	draw_circle(center,radius*.43,Color(1,.99,1))
	draw_circle(center-Vector2(radius*.30,radius*.30),radius*.15,Color.WHITE)

func _paint_butterfly(row:Dictionary,center:Vector2,hull:PackedVector2Array)->void:
	# Upper and lower rounded wing lobes make this a butterfly, not an arrow.
	draw_colored_polygon(hull,Color(1,.4,.76,.22))
	var geometry:Dictionary=_projectile_geometry.geometry(row,_bounds.size.y,bool(_state.get("bonus",false)),_phoenix_shapes)
	draw_set_transform(center)
	center=Vector2.ZERO
	var angle:float=float(row.angle)
	for wing:Dictionary in geometry.wings:
		draw_colored_polygon(wing.rings[0],Color(.65,.12,.54,.97))
		draw_colored_polygon(wing.rings[1],Color(1,.52,.82,.97))
		draw_colored_polygon(wing.rings[2],Color(1,.88,.96,.98))
		var tip:Vector2=wing.tip
		draw_line(center,tip,Color(1,.94,.97,.9),2,true)
		if wing.upper:draw_circle(tip,maxf(2,_bounds.size.y*.004),Color(.56,.06,.40))
	var scale:float=2.0 if _state.get("bonus",false) else 1.0
	var forward:=Vector2(0,-1).rotated(angle)*scale
	var lateral:=forward.orthogonal()
	draw_line(center-forward*_bounds.size.y*.025,center+forward*_bounds.size.y*.018,Color(1,.97,.90),maxf(4,_bounds.size.y*.006),true)
	for side:int in [-1,1]:
		var base:Vector2=center+forward*_bounds.size.y*.010
		draw_polyline(PackedVector2Array([base,base+forward*_bounds.size.y*.008+lateral*side*_bounds.size.y*.005,base+forward*_bounds.size.y*.012+lateral*side*_bounds.size.y*.009]),Color(1,.89,.97),2,true)
	draw_set_transform(Vector2.ZERO)

func _prepare_phoenix()->void:
	if not _phoenix_shapes.is_empty():return
	var base:=MK.bird_points({"origin":[0,0],"velocity":[0,0],"startedAtMs":0,"angle":0},0,1)
	# Build rounded flame-feathers once; clip only once against the frozen hit shape.
	for sign:int in [-1,1]:
		for feather:int in 7:
			var f:float=feather/6.0
			var tip:=Vector2(sign*lerpf(.207,.050,f),lerpf(.062,.046,f))
			var root:=Vector2(sign*.009,.012+f*.004)
			var polygon:=PackedVector2Array()
			for i:int in 12:
				var t:float=i/11.0
				var bend:=Vector2(sign*.006,-.008)
				polygon.append(root.lerp(tip,t)+bend*sin(t*PI))
			for i:int in range(11,-1,-1):
				var t:float=i/11.0
				polygon.append(root.lerp(tip,t)+Vector2(-sign*.004,.010)*sin(t*PI))
			for clipped:PackedVector2Array in Geometry2D.intersect_polygons(polygon,base):
				_phoenix_shapes.append({"points":clipped,"color":Color(1,.50+f*.065,.12+f*.06,.98)})
		for feather:int in 4:
			var root:=Vector2(sign*.014,.025)
			var tip:=Vector2(sign*(.026-feather*.008),.080+feather*.025)
			var polygon:=PackedVector2Array()
			for i:int in 10:
				var t:float=i/9.0
				polygon.append(root.lerp(tip,t)+Vector2(sign*.009,-.006)*sin(t*PI))
			for i:int in range(9,-1,-1):
				var t:float=i/9.0
				polygon.append(root.lerp(tip,t)-Vector2(sign*.006,0)*sin(t*PI))
			for clipped:PackedVector2Array in Geometry2D.intersect_polygons(polygon,base):
				_phoenix_shapes.append({"points":clipped,"color":Color(1,.64+feather*.08,.10,.96)})

func _paint_phoenix(row:Dictionary,center:Vector2,hull:PackedVector2Array)->void:
	_prepare_phoenix()
	var geometry:Dictionary=_projectile_geometry.geometry(row,_bounds.size.y,bool(_state.get("bonus",false)),_phoenix_shapes)
	var angle:float=float(row.angle)
	var forward:=Vector2.UP.rotated(angle)
	var side:=forward.orthogonal();var unit:float=_bounds.size.y*.055
	# The low orange envelope still discloses the entire authority collision shape.
	draw_colored_polygon(hull,Color(1,.20,.025,.26))
	var closed:PackedVector2Array=hull.duplicate();closed.append(hull[0])
	draw_polyline(closed,Color(1,.38,.06,.50),2,true)
	draw_set_transform(center)
	center=Vector2.ZERO
	for shape:Dictionary in geometry.feathers:
		draw_colored_polygon(shape.points,shape.color)
	var head:Vector2=center+forward*unit*.32
	draw_colored_polygon(geometry.body,Color(1,.98,.73))
	draw_circle(head,unit*.18,Color(1,1,.86))
	draw_colored_polygon(PackedVector2Array([head+side*unit*.12,head+forward*unit*.35,head-side*unit*.12]),Color(1,.72,.13))
	draw_circle(head+forward*unit*.03+side*unit*.08,maxf(1.6,unit*.05),Color(.35,.08,.025))
	draw_set_transform(Vector2.ZERO)

func debug_state()->Dictionary:
	return {"active":visible,"entry":_entry_age,"phase":_phase,"coins":_coin_batch.multimesh.visible_instance_count if _coin_batch!=null else 0,"textureLoads":_cache_updates,"projectiles":_state.get("projectiles",[]).size(),"projectileGeometryBuilds":_projectile_geometry.builds,"cachedProjectileGeometry":_projectile_geometry.size(),"nowMs":_now}
