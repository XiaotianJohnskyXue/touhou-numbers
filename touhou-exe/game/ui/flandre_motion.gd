extends RefCounted
## Presentation-only analytic orbit. Internal time is supplied by Main, never wall time.
const SCALE:=.78
const GROUP_SIZE:=Vector2(350,306)
const BEAD_CENTER:=Vector2(175,185)
const BEAD_RADIUS:=59.0*SCALE
var arena:=Rect2()
var gates:=Rect2()
var player_top:=0.0
var layout_revision:=0
var layout_builds:=0
var _center:=Vector2.ZERO
var _amplitude:=Vector2.ZERO

func configure(next_arena:Rect2,next_gates:Rect2,next_player_top:float)->bool:
	if arena==next_arena and gates==next_gates and is_equal_approx(player_top,next_player_top):return false
	arena=next_arena;gates=next_gates;player_top=next_player_top
	var top:float=arena.position.y+BEAD_CENTER.y*SCALE+20
	var bottom:float=minf(player_top-BEAD_RADIUS-14,arena.end.y-(GROUP_SIZE.y-BEAD_CENTER.y)*SCALE-12)
	bottom=maxf(top+20,bottom)
	_center=Vector2(arena.get_center().x,(top+bottom)*.5)
	_amplitude=Vector2(maxf(12,arena.size.x*.5-GROUP_SIZE.x*SCALE*.5-22),maxf(10,(bottom-top)*.5))
	layout_builds+=1;layout_revision+=1
	return true

func position_at(index:int,elapsed_ms:float)->Vector2:
	var seconds:float=maxf(0,elapsed_ms)*.00018
	var phase:float=TAU*float(index)/4.0+PI*.25
	# Four phase offsets plus gentle individual modulation, with no stateful drift.
	var angle:float=seconds*TAU/20.0+phase+.045*sin(seconds*.71+phase*1.7)
	var center:=_center+Vector2(sin(angle)*_amplitude.x,-cos(angle)*_amplitude.y)
	# Approach the operator band smoothly from above/below, never cover a gate.
	# The sign changes only on the far side of the orbit, outside the influence.
	var half:float=gates.size.x*.5+130.0
	var influence:float=1.0-smoothstep(half,half+120.0,absf(center.x-gates.get_center().x))
	var safe_y:float=minf(center.y,gates.position.y-BEAD_RADIUS-12) if center.y<gates.get_center().y else maxf(center.y,gates.end.y+BEAD_RADIUS+12)
	center.y=lerpf(center.y,safe_y,influence)
	var result:Vector2=center-BEAD_CENTER*SCALE
	return Vector2(clampf(result.x,arena.position.x+8,arena.end.x-GROUP_SIZE.x*SCALE-8),clampf(result.y,arena.position.y+18,arena.end.y-GROUP_SIZE.y*SCALE-8))
