extends Control
## Public geometry only. Parent advances visuals; no physics, input, RNG or rules.
const FONT = preload("res://assets/fonts/ui.otf")
var _snapshot: Dictionary = {}
var _hands: Dictionary = {}
var _lamps: Array = []
var _fog_hands: Array[String] = []
var _pointer := Vector2(-1000,-1000)
var _keyboard_hand := ""
var _age := 0.0
var _radius := 100.0
var _reduced := false
static var _cloud_texture: ImageTexture
static var _bake_us:=0
var _cloud_draws:=0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	_ensure_cloud_texture()

func show_snapshot(snapshot: Dictionary,hand_rects: Dictionary,reduced: bool=false) -> void:
	_snapshot=snapshot;_hands=hand_rects;_reduced=reduced
	var spell: Dictionary=snapshot.get("spell",{})
	_lamps=spell.get("lamp",{}).get("sourceIds",[]).duplicate()
	if _lamps.is_empty() and not str(spell.get("lamp",{}).get("sourceId","")).is_empty():_lamps.append(spell.lamp.sourceId)
	_fog_hands=[]
	_radius=float(spell.get("fog",{}).get("radiusPx",100))
	if bool(spell.get("fog",{}).get("enabled",false)):
		for owner: String in ["playerUnits","enemyUnits"]:
			for unit: Dictionary in snapshot.get(owner,[]):
				for hand: Dictionary in unit.get("hands",[]):
					if not bool(hand.get("sealed",false)):_fog_hands.append(str(hand.id))
	queue_redraw()

func set_pointer(point: Vector2,keyboard_hand_id: String="") -> void:
	_pointer=point;_keyboard_hand=keyboard_hand_id
	queue_redraw()

func advance(delta: float) -> void:
	if not _reduced:_age+=delta
	if not _lamps.is_empty() or not _fog_hands.is_empty():queue_redraw()

func cancel_all() -> void:
	_snapshot={};_hands={};_lamps=[];_fog_hands=[];_keyboard_hand=""
	queue_redraw()

func _draw() -> void:
	_cloud_draws=0
	for id: Variant in _lamps:
		if _hands.has(str(id)):_lamp(_hands[str(id)],str(id).begins_with("p-"))
	if _fog_hands.is_empty():return
	var light: Vector2=_hands[_keyboard_hand].get_center() if _hands.has(_keyboard_hand) else _pointer
	for id: String in _fog_hands:
		if _hands.has(id):_cloud(_hands[id],light)
	if light.x<-500:return
	# A visible lantern travels with the pointer, independent of number reveal.
	for i in range(7,0,-1):draw_circle(light,_radius*.15+i*_radius*.13,Color(1,.86,.47,.013*float(8-i)))
	draw_circle(light,11,Color(1,.93,.65,.34))
	draw_circle(light,4,Color(1,1,.88,.95))
	draw_arc(light,18,0,TAU,40,Color(1,.9,.56,.55),1.6,true)
	for i in 5:
		var at:=light+Vector2.from_angle(_age*.8+i*TAU/5)*(23+i*4)
		draw_circle(at,1.6,Color(1,.93,.63,.75))

func _lamp(rect: Rect2,player: bool) -> void:
	var center:=rect.get_center()
	var pulse:=1.0 if _reduced else 1+.10*sin(_age*3.7)
	var radius:=maxf(rect.size.x,rect.size.y)*.62
	for i in range(7,0,-1):draw_circle(center,(radius+float(i)*8)*pulse,Color(.94,1,.31,.018*float(8-i)))
	draw_arc(center,radius*.92,0,TAU,96,Color(.91,1,.33,.94),4,true)
	draw_arc(center,radius+8,0,TAU,96,Color(1,1,.65,.42),7,true)
	for i in 17:
		var angle:=float(i)*2.399+_age*(.25+float(i%3)*.13)
		var at:=center+Vector2.from_angle(angle)*(radius+11+float(i%4)*8)
		var alpha:=.65+.30*sin(_age*4+float(i))
		draw_circle(at,6,Color(.87,1,.31,.14*alpha));draw_circle(at,2.4,Color(.98,1,.64,alpha))
	# Chunky outlined arrow stays outside the numerical disk and visibly breathes.
	var anchor:=center+Vector2(radius+29,0) if player else center+Vector2(0,-radius-29)
	var scale:=1.0 if _reduced else 1+.09*sin(_age*4.8)
	var arrow:=PackedVector2Array([Vector2(-9,-27),Vector2(9,-27),Vector2(9,-13),Vector2(21,-13),Vector2(0,7),Vector2(-21,-13),Vector2(-9,-13)])
	for i in arrow.size():arrow[i]=anchor+(arrow[i].rotated(PI*.5) if player else arrow[i])*scale
	var closed:=arrow.duplicate();closed.append(arrow[0])
	draw_polyline(closed,Color(.10,.14,.025,.98),8,true)
	draw_colored_polygon(arrow,Color("eaff58"))
	draw_polyline(closed,Color("fff7c2"),2,true)


func _cloud(rect: Rect2,light: Vector2) -> void:
	var center:=rect.get_center()
	var radius:=maxf(rect.size.x,rect.size.y)*.66
	var reveal:=clampf((center.distance_to(light)-_radius*.72)/(_radius*.28),0,1)
	if reveal<=.001:return
	# The opaque middle masks the full number. One cached smoke sprite replaces
	# 220 overlapping soft circles per hand per frame; no per-frame image upload.
	var side:=radius*2.8
	var pulse:=1.0 if _reduced else 1.0+.012*sin(_age*.7+center.x*.01)
	draw_texture_rect(_cloud_texture,Rect2(center-Vector2.ONE*side*pulse*.5,Vector2.ONE*side*pulse),false,Color(1,1,1,reveal))
	_cloud_draws+=1

func _ensure_cloud_texture()->void:
	if _cloud_texture!=null:return
	var started:=Time.get_ticks_usec()
	var edge:=192
	var image:=Image.create(edge,edge,false,Image.FORMAT_RGBA8)
	var lobes: Array[Vector3]=[]
	for i in 11:
		var angle:=float(i)*TAU/11
		var c:=Vector2.from_angle(angle)*(.55+.10*sin(float(i)*2.1))
		lobes.append(Vector3(c.x,c.y,.46+.07*sin(float(i)*1.7)))
	for y in edge:
		for x in edge:
			var p:=Vector2((x+.5)/edge-.5,(y+.5)/edge-.5)*2.8
			var distance:=p.length()
			var density:=1.0-smoothstep(.70,.89,distance)
			for lobe: Vector3 in lobes:
				var d:=p.distance_to(Vector2(lobe.x,lobe.y))/lobe.z
				density=maxf(density,(1.0-smoothstep(.72,1.2,d))*.97)
			# Low-frequency deterministic wisps; no random stream and no texture IO.
			var wisp:=(sin(p.x*11+p.y*4)*sin(p.y*9-p.x*3)+1)*.5
			var rim:=smoothstep(.45,.95,distance)*(.018+.038*wisp)
			image.set_pixel(x,y,Color(.012+rim,.014+rim,.023+rim*1.18,density))
	_cloud_texture=ImageTexture.create_from_image(image)
	_bake_us=Time.get_ticks_usec()-started

func debug_visual_state() -> Dictionary:
	return {"lamps":_lamps.duplicate(),"fogHands":_fog_hands.duplicate(),"pointer":_pointer,"radius":_radius,"age":_age,"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"selfProcessing":is_processing(),"cloudDraws":_cloud_draws,"textureBakeUs":_bake_us,"textureCached":_cloud_texture!=null}
