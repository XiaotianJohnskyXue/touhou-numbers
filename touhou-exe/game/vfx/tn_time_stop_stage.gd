extends Control
## Presentation only. Main owns event ordering and holds; parent owns animation time.
const SHADER=preload("res://vfx/tn_time_stop.gdshader")
const FOREGROUND=preload("res://vfx/tn_time_stop_foreground.gd")
var _screen: ColorRect
var _front: Control
var _state: Dictionary={}
var _history: Array[Dictionary]=[]
var _seen: Dictionary={}
var _unit: String=""
var _steps: int=2

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	_screen=ColorRect.new()
	_screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material:=ShaderMaterial.new()
	material.shader=SHADER
	_screen.material=material
	add_child(_screen)
	_front=Control.new()
	_front.set_script(FOREGROUND)
	add_child(_front)
	hide()

func play_event(event: Dictionary,rects: Dictionary,operators: Dictionary,reduced: bool,actors: Dictionary)->void:
	var kind:=str(event.get("kind",""))
	var d: Dictionary=event.get("details",{})
	if kind not in ["timeStopStart","timeStopEnd","enemyOperate","forecastMiss"]:return
	if kind in ["enemyOperate","forecastMiss"] and (_state.is_empty() or not d.has("step") or str(_state.get("mode",""))=="end" or str(d.get("unitId",""))!=_unit):return
	var id:=str(event.get("id",""))
	if not id.is_empty() and _seen.has(id):return
	if not id.is_empty():_seen[id]=true
	if kind=="timeStopStart":
		_unit=str(d.get("unitId",""))
		_steps=maxi(1,int(d.get("stepCount",d.get("forecast",[]).size())))
		var actor: Dictionary=actors.get(_unit,{})
		var rect: Rect2=actor.get("rect",Rect2())
		var texture: Texture2D=actor.get("texture")
		_state={"mode":"start","age":0.0,"duration":.65,"reduced":reduced,"actorRect":rect,"step":-1,"stepCount":_steps,
			"title":"时停 · %s"%_unit_name(event.get("snapshot",{})),"formula":"%d 次运算即将依次执行"%_steps,
			"caption":"时间暂停 · 跟随来源、算符和落点观察每一步","points":PackedVector2Array()}
		if texture!=null:(_screen.material as ShaderMaterial).set_shader_parameter("actor_mask",texture)
		else:_state.actorRect=Rect2()
		show()
	elif kind=="timeStopEnd":
		if _state.is_empty():return
		_state.mode="end";_state.age=0.0;_state.duration=.35
		_state.points=PackedVector2Array();_state.erase("source");_state.erase("target");_state.erase("op")
		_state.formula="%d 式已完成"%_steps
		_state.title="时停结束 · 时间恢复"
		_state.caption="本轮连续运算已经结束"
	else:
		var miss:=kind=="forecastMiss"
		var plan: Dictionary=d.get("plan",{})
		var action: Dictionary=d.get("action",plan.get("action",{}))
		var source:=str(d.get("source",action.get("source","")))
		var target:=str(d.get("target",action.get("target","")))
		var op:=str(d.get("op",action.get("op","")))
		var points:=PackedVector2Array()
		if rects.has(source) and rects.has(target) and operators.has(op):points=PackedVector2Array([rects[source].get_center(),operators[op].get_center(),rects[target].get_center()])
		var step:=int(d.get("step",0))
		_state.mode="miss" if miss else "step";_state.age=0.0;_state.duration=1.0
		_state.step=step;_state.stepCount=maxi(_steps,int(d.get("stepCount",_steps)))
		_state.title="时停 · 第 %d / %d 式%s"%[step+1,int(_state.stepCount)," · 落空" if miss else ""]
		# Exact audited formula only. Concealed events remain concealed.
		_state.formula="暗数参与 · 结果？" if bool(d.get("concealed",false)) else str(d.get("formula",plan.get("formula","预告失效" if miss else "公开运算已执行")))
		_state.caption="原预告已无法执行 · 本式没有改变数字" if miss else "光束抵达落点后显示本式结果"
		_state.points=points;_state.source=source;_state.target=target;_state.op=op
	_history.append({"kind":kind,"step":_state.get("step",-1),"formula":_state.get("formula",""),"eventId":id})
	if _history.size()>24:_history.pop_front()
	_update_visuals()

func advance(delta: float)->void:
	if _state.is_empty():return
	_state.age=float(_state.age)+delta
	if str(_state.mode)=="end" and float(_state.age)>=.35:
		_state={};hide();return
	_update_visuals()

func _update_visuals()->void:
	if _state.is_empty() or not is_instance_valid(_screen):return
	var r: Rect2=_state.get("actorRect",Rect2())
	var material:=_screen.material as ShaderMaterial
	material.set_shader_parameter("actor_rect",Vector4(r.position.x/maxf(size.x,1),r.position.y/maxf(size.y,1),r.size.x/maxf(size.x,1),r.size.y/maxf(size.y,1)))
	var age: float=_state.age
	var mode: String=_state.mode
	var reduced: bool=_state.reduced
	var strength:=1.0
	var contraction:=0.0
	if not reduced:
		if mode=="start":strength=clampf(age/.16,0,1);contraction=.065*sin(clampf(age/.65,0,1)*PI)
		elif mode=="end":strength=1-clampf(age/.35,0,1);contraction=.014*strength
		else:contraction=0.0 # Keep each settled board crisp while reading its exact formula.
	material.set_shader_parameter("strength",strength)
	material.set_shader_parameter("contraction",contraction)
	var presented:=_state.duplicate(true)
	if mode=="step" and age<.62:
		var formula:=str(presented.get("formula",""))
		var equal:=formula.find("=")
		if equal<0:equal=formula.find("＝")
		if equal>=0:presented.formula=formula.substr(0,equal)+"＝ …"
	elif mode=="step":presented.caption="本式已完成 · 查看落点的新数字"
	_front.call("show_state",presented)

func _unit_name(snapshot: Dictionary)->String:
	for unit: Dictionary in snapshot.get("enemyUnits",[]):
		if str(unit.get("id",""))==_unit:return str(unit.get("name","咲夜"))
	return "咲夜"

func cancel_all()->void:
	_state={};_history=[];_unit=""
	if is_instance_valid(_front):_front.call("show_state",{})
	hide()

func debug_visual_state()->Dictionary:
	return {"active":visible,"state":_state.duplicate(true),"history":_history.duplicate(true),"seenCount":_seen.size(),"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"selfProcessing":is_processing()}

func reset_session() -> void:
	cancel_all()
	_seen.clear()
