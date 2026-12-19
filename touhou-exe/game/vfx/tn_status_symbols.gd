extends RefCounted
## Small, bounded status symbols shared by existing overlays. No Nodes/timers.
const FONT=preload("res://assets/fonts/ui.otf")
const HEART= [Vector2(0,.84),Vector2(-.77,.12),Vector2(-.94,-.32),Vector2(-.81,-.65),Vector2(-.45,-.76),Vector2(-.14,-.56),Vector2(0,-.35),Vector2(.14,-.56),Vector2(.45,-.76),Vector2(.81,-.65),Vector2(.94,-.32),Vector2(.77,.12)]

static func lock(canvas:CanvasItem,center:Vector2,color:Color,scale:float=1)->void:
	canvas.draw_arc(center+Vector2(0,-6)*scale,8*scale,PI,TAU,18,color,3*scale,true)
	canvas.draw_rect(Rect2(center+Vector2(-11,-7)*scale,Vector2(22,19)*scale),color)
	canvas.draw_circle(center+Vector2(0,0)*scale,2.5*scale,Color("261b35"))
	canvas.draw_line(center+Vector2(0,1)*scale,center+Vector2(0,6)*scale,Color("261b35"),3*scale,true)

static func seconds(canvas:CanvasItem,center:Vector2,value:float,color:Color)->void:
	var text:="%.1f"%maxf(0,value)
	canvas.draw_string_outline(FONT,center+Vector2(-32,7),text,HORIZONTAL_ALIGNMENT_CENTER,64,21,5,Color(.02,.025,.05,.95))
	canvas.draw_string(FONT,center+Vector2(-32,7),text,HORIZONTAL_ALIGNMENT_CENTER,64,21,color)

static func heart(canvas:CanvasItem,center:Vector2,radius:float,color:Color,split:float=0)->void:
	if split<=0:
		var points:=PackedVector2Array()
		for point:Vector2 in HEART:points.append(center+point*radius)
		canvas.draw_colored_polygon(points,color)
	else:
		for side:int in [-1,1]:
			var points:=PackedVector2Array([center+Vector2(side*split,-.35*radius)])
			if side<0:
				for i:int in range(5,-1,-1):points.append(center+HEART[i]*radius+Vector2(-split,0))
			else:
				for i:int in range(7,12):points.append(center+HEART[i]*radius+Vector2(split,0))
				points.append(center+HEART[0]*radius+Vector2(split,0))
			points.append(center+Vector2(side*split,.15*radius))
			canvas.draw_colored_polygon(points,color)

static func direction(canvas:CanvasItem,center:Vector2,reversed:bool,color:Color)->void:
	var rotation:float=PI if reversed else 0
	for sign:float in [-1,1]:
		var a:Vector2=center+Vector2(-17,sign*7).rotated(rotation)
		var b:Vector2=center+Vector2(17,sign*7).rotated(rotation)
		canvas.draw_line(a,b,color,3,true)
		canvas.draw_polyline(PackedVector2Array([b+Vector2(-7,-6).rotated(rotation),b,b+Vector2(-7,6).rotated(rotation)]),color,3,true)
