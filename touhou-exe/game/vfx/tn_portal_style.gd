extends RefCounted
## Shared entry/exit feedback. Never draws a chord through a teleport gap.
const COLORS={"orange":Color("ffb24e"),"blue":Color("53cdff"),"purple":Color("d692ff")}
static func color(name: String)->Color:return COLORS.get(name,Color("d692ff"))
static func paint(canvas: CanvasItem,transfers: Array,age: float,persistent: bool,reduced: bool,queued: bool=false,intensity: float=1.0)->void:
	for transfer: Dictionary in transfers:
		var tint:=color(str(transfer.get("color","purple")))
		var role:=str(transfer.get("role","source"))
		var offset:=float({"source":0.0,"operator":.13,"op":.13,"target":.26}.get(role,0.0))
		var t:=.5 if reduced else clampf((age-offset)/.40,0,1)
		if not persistent and not reduced and (age<offset or t>=1):continue
		var alpha:=intensity*(.8 if persistent else 1.0-t*.65)
		for side: String in ["entry","exit"]:
			if not transfer.get(side) is Vector2:continue
			var p: Vector2=transfer[side]
			var wave: float=(.5 if reduced else .5+.5*sin(age*4.0)) if persistent else t
			var radius: float=26.0 if queued else lerpf(46,18,wave) if side=="entry" else lerpf(18,46,wave)
			canvas.draw_arc(p,radius,0,TAU,40,Color(tint,.18*alpha),14,true)
			canvas.draw_arc(p,radius,0,TAU,40,Color(tint,.95*alpha),4,true)
			canvas.draw_arc(p,radius+5,0,TAU,40,Color(tint.lerp(Color.WHITE,.75),.85*alpha),1.8,true)
			if not queued:
				for i: int in 4:
					var d:=Vector2.from_angle(TAU*float(i)/4.0+(0.0 if reduced else age*.8))
					canvas.draw_line(p+d*(radius+7),p+d*(radius+16),Color(tint,alpha),3,true)
