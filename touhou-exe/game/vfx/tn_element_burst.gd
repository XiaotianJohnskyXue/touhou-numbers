extends Control
## One already-public reaction, advanced by FxLayer only.
var spec: Dictionary={}
var age: float=0.0
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
func configure(value: Dictionary)->void:spec=value.duplicate(true);queue_redraw()
func advance(delta: float)->void:age+=delta;queue_redraw()
func _draw()->void:
	var t:=clampf(age/float(spec.get("duration",.8)),0,1)
	var reduced: bool=spec.get("reduced",false)
	var centers: Array=spec.get("centers",[])
	for center: Vector2 in centers:
		match str(spec.get("kind","")):
			"steam":
				for i in 11:
					var spread:=float(i-5)*6.5
					var p:=center+Vector2(spread,(-16-t*67)*(1.0-absf(spread)/65.0))
					if reduced:p=center+Vector2(spread,-20-absf(spread)*.2)
					draw_circle(p,8+t*13,Color(.83,.94,1,(1-t)*.23))
				_shards(center,t,reduced,Color(.75,.94,1,.9))
			"explosion":
				var radius: float=48.0 if reduced else 26+160*(1-pow(1-t,3))
				draw_circle(center,radius*.54,Color(1,.23,.04,(1-t)*.20))
				for j in 3:draw_arc(center,radius-j*9,0,TAU,96,Color(1,.38+float(j)*.14,.08,(1-t)*(.75-j*.17)),4-j,true)
				_shards(center,t,reduced,Color(1,.69,.23,.9))
			"poison":
				var r:=42.0 if reduced else 27+45*t
				draw_arc(center,r,0,TAU,64,Color(.72,.49,.94,(1-t)*.9),4,true)
				for i in 6:draw_circle(center+Vector2.from_angle(TAU*i/6.0)*r,4,Color(.65,.94,.47,(1-t)*.8))

func _shards(center: Vector2,t: float,reduced: bool,color: Color)->void:
	for i in 14:
		var direction:=Vector2.from_angle(TAU*i/14.0+.3)
		var at: Vector2=center+direction*(42.0 if reduced else 24.0+95*t)
		var normal:=direction.orthogonal()
		draw_colored_polygon(PackedVector2Array([at+direction*9,at-direction*5+normal*3,at-direction*7-normal*3]),Color(color,(1-t)*color.a))
