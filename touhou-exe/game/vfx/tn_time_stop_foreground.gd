extends Control
## Drawn after the screen shader. No input, clock, rules, or local event generation.
const FONT=preload("res://assets/fonts/ui.otf")
const BEAM=preload("res://vfx/tn_beam_style.gd")
const CYAN=Color("c9f5ff")
var state: Dictionary={}

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func show_state(value: Dictionary)->void:
	state=value
	queue_redraw()

func _draw()->void:
	if state.is_empty():return
	var age: float=state.get("age",0.0)
	var reduced: bool=state.get("reduced",false)
	var mode: String=state.get("mode","")
	var tint:=Color("f1b6c4") if mode=="miss" else CYAN
	var points: PackedVector2Array=state.get("points",PackedVector2Array())
	if mode in ["step","miss"] and points.size()==3:
		if mode=="miss":
			for i in 2:draw_dashed_line(points[i],points[i+1],Color(tint,.85),4,13,true)
			var c: Vector2=points[2]
			draw_line(c-Vector2(22,22),c+Vector2(22,22),tint,4,true)
			draw_line(c-Vector2(22,-22),c+Vector2(22,-22),tint,4,true)
		else:
			var travel:=clampf(age/.62,0,1)
			var visible_path:=_partial_path(points,travel)
			if visible_path.size()>1:BEAM.paint(self,visible_path,CYAN,travel,{"reduced":reduced,"sourceRadius":45.0,"targetRadius":12.0 if travel<1 else 45.0})
			if travel<1:
				var tip:=BEAM.point_on_path(points,travel)
				draw_circle(tip,15,Color(CYAN,.18))
				draw_circle(tip,6,Color(1,1,1,.94))
	var actor: Rect2=state.get("actorRect",Rect2())
	if actor.has_area():
		var center:=actor.get_center()
		var radius:=minf(actor.size.x,actor.size.y)*.49
		var angle:=0.0 if reduced else age*.3
		draw_arc(center,radius,0,TAU,112,Color(CYAN,.28),1.5,true)
		for i in 12:
			var d:=Vector2.from_angle(TAU*i/12.0+angle)
			draw_line(center+d*(radius-6),center+d*(radius+7),Color(CYAN,.55),2,true)
	# Two (or Extra's three) slots are the sequence; no instructional panel.
	var count:int=maxi(1,int(state.get("stepCount",2)))
	var current:int=int(state.get("step",-1))
	var center:=Vector2(size.x*.5,147)
	for i:int in count:
		var at:=center+Vector2((i-(count-1)*.5)*46,0)
		var done:bool=i<current or mode=="end" or (i==current and age>=.62)
		draw_circle(at,15,Color(CYAN,.85 if done else .08))
		draw_arc(at,16,0,TAU,32,CYAN,3,true)
		if i==current and not done:draw_arc(at,22,-PI/2,-PI/2+TAU*clampf(age/.62,0,1),32,CYAN,3,true)
		if mode=="miss" and i==current:
			draw_line(at-Vector2(8,8),at+Vector2(8,8),tint,3,true)
			draw_line(at-Vector2(8,-8),at+Vector2(8,-8),tint,3,true)
	var formula:String=str(state.get("formula","")) if mode=="step" else ""
	draw_string_outline(FONT,center+Vector2(-250,55),formula,HORIZONTAL_ALIGNMENT_CENTER,500,29,5,Color(.025,.035,.06,.95))
	draw_string(FONT,center+Vector2(-250,55),formula,HORIZONTAL_ALIGNMENT_CENTER,500,29,Color("fff4d3"))


func _partial_path(points: PackedVector2Array,fraction: float)->PackedVector2Array:
	var out:=PackedVector2Array()
	if points.is_empty():return out
	out.append(points[0])
	var length:=0.0
	for i in range(points.size()-1):length+=points[i].distance_to(points[i+1])
	var remaining:=length*clampf(fraction,0,1)
	for i in range(points.size()-1):
		var segment:=points[i].distance_to(points[i+1])
		if remaining>=segment:out.append(points[i+1]);remaining-=segment
		else:
			if remaining>.001:out.append(points[i].lerp(points[i+1],remaining/maxf(.001,segment)))
			break
	return out
