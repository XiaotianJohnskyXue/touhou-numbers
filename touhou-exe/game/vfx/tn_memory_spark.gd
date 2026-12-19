extends Control
## Single public target only. A portrait/cannon presentation, never a settlement.
const FONT=preload("res://assets/fonts/ui.otf")
var _portrait: Texture2D
var _state: Dictionary={}
var _seen: Dictionary={}

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	hide()

func set_portrait(texture: Texture2D)->void:
	_portrait=texture

func play_event(event: Dictionary,rects: Dictionary,actors: Dictionary,reduced: bool)->void:
	if str(event.get("kind",""))!="memoryLaser":return
	var snapshot: Dictionary=event.get("snapshot",{})
	if str(snapshot.get("run",{}).get("campaign","main"))=="extra" and int(snapshot.get("run",{}).get("stage",0))==0:return
	var id:=str(event.get("id",""))
	if _seen.has(id):return
	_seen[id]=true
	var details: Dictionary=event.get("details",{})
	var target:=str(details.get("target",""))
	if not rects.has(target):return
	var actor_rect:=Rect2()
	var actor_id:=""
	for unit: Dictionary in snapshot.get("enemyUnits",[]):
		var character:=str(unit.get("character",""))
		if character=="satori" or character.contains("robot") or str(unit.get("id","")).contains("robot"):
			actor_id=str(unit.get("id",""));break
	if actors.has(actor_id):actor_rect=actors[actor_id].get("rect",Rect2())
	if not actor_rect.has_area():return # No guessed emitter or alternate hand.
	var target_rect: Rect2=rects[target]
	var origin:=actor_rect.position+actor_rect.size*Vector2(.52,.53)
	_state={"age":0.0,"duration":1.65,"fireAt":.65,"cancelled":bool(details.get("cancelled",false)),"targetId":target,"targetRect":target_rect,"origin":origin,"actorRect":actor_rect,"actorId":actor_id,"reduced":reduced,"eventId":id}
	show();queue_redraw()

func advance(delta: float)->void:
	if _state.is_empty():return
	_state.age=float(_state.age)+delta
	if float(_state.age)>=1.65:_state={};hide()
	queue_redraw()

func cancel_all()->void:
	_state={};hide();queue_redraw()

func _draw()->void:
	if _state.is_empty():return
	var age: float=_state.age
	var reduced: bool=_state.reduced
	var actor: Rect2=_state.actorRect
	var origin: Vector2=_state.origin
	var target: Vector2=_state.targetRect.get_center()
	var fade:=clampf(age/.20,0,1)*(1-clampf((age-1.30)/.35,0,1))
	# Opaque portrait stage covers the actual Satori region, no unrelated cut-in panel.
	var shadow:=StyleBoxFlat.new()
	shadow.bg_color=Color(.07,.035,.12,.93*fade)
	shadow.set_corner_radius_all(42)
	shadow.shadow_color=Color(.07,.035,.12,.55*fade)
	shadow.shadow_size=23
	shadow.anti_aliasing=true
	shadow.anti_aliasing_size=14
	draw_style_box(shadow,actor)
	if _portrait!=null:draw_texture_rect(_portrait,actor,false,Color(1,1,1,fade))
	var charge:=clampf(age/.65,0,1)
	var radius: float=22+45*charge
	for i in range(6,0,-1):draw_circle(origin,radius+i*10,Color(1,.79,.3,.022*float(7-i)*fade))
	var turn:=0.0 if reduced else age*1.8
	var octagon:=PackedVector2Array()
	for i in 8:octagon.append(origin+Vector2.from_angle(float(i)*TAU/8+turn)*radius)
	var closed:=octagon.duplicate();closed.append(octagon[0])
	draw_colored_polygon(octagon,Color(.24,.12,.07,.88*fade))
	draw_polyline(closed,Color(1,.88,.48,fade),4,true)
	draw_arc(origin,radius*.72,0,TAU,80,Color(1,.95,.75,fade),3,true)
	for i in 8:
		var direction:=Vector2.from_angle(float(i)*TAU/8+turn)
		draw_line(origin+direction*radius*.82,origin+direction*radius*.95,Color(1,1,.86,fade),5,true)
	if age<.65:
		for i in 18:
			var angle:=float(i)*2.399+turn
			var at:=origin+Vector2.from_angle(angle)*(radius+95*(1-charge))
			draw_circle(at,3+charge*3,Color(1,.9,.5,fade))
		draw_circle(origin,radius*.4,Color(1,1,.84,.8*charge))
	else:
		if bool(_state.cancelled):
			# A sealed target absorbs no beam; the cannon fizzles at its own muzzle.
			draw_arc(origin,radius+35*(age-.65),0,TAU,80,Color(1,.9,.58,fade*.6),3,true)

		else:
			var fire_t:=clampf((age-.65)/.10,0,1)*(1-clampf((age-1.18)/.38,0,1))
			var normal:=(target-origin).normalized().orthogonal()
			var widths: Array=[95,80,65,49,32]
			var colors: Array=[Color(.52,.30,1,.25),Color(.25,.72,1,.36),Color(1,.49,.19,.64),Color(1,.91,.42,.91),Color(1,1,.95,1)]
			for i in widths.size():
				var width: float=float(widths[i])*fire_t*(.77 if reduced else 1)
				draw_colored_polygon(PackedVector2Array([origin-normal*width*.42,target-normal*width,target+normal*width,origin+normal*width*.42]),colors[i])
			for i in 9:
				var at:=origin.lerp(target,float(i)/9)
				draw_line(at-normal*45*fire_t,at+normal*45*fire_t,Color(1,1,.9,.18*fire_t),2,true)
			var impact_radius:=64.0+35*fire_t
			draw_circle(target,impact_radius,Color(1,.82,.35,.19*fire_t))
			draw_arc(target,impact_radius,0,TAU,96,Color(1,.95,.67,.85*fire_t),7,true)
			if not reduced:
				for i in 20:
					var direction:=Vector2.from_angle(float(i)*TAU/20+age)
					draw_line(target+direction*impact_radius,target+direction*(impact_radius+25+18*sin(i*2.1)),Color(1,.91,.56,.85*fire_t),3,true)
	_label(Vector2(maxf(20,actor.position.x-20),maxf(64,actor.position.y+22)),"恐怖的回忆 · MASTER SPARK",maxf(390,actor.size.x+40),Color("fff0ad"),fade)

func _label(at: Vector2,text: String,width: float,color: Color,alpha: float)->void:
	draw_string_outline(FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,width,24,6,Color(.08,.025,.11,alpha))
	draw_string(FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,width,24,Color(color,alpha))

func debug_visual_state()->Dictionary:
	return {"active":visible,"state":_state.duplicate(true),"hasPortrait":_portrait!=null,"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"selfProcessing":is_processing()}

func reset_session() -> void:
	cancel_all()
	_seen.clear()
