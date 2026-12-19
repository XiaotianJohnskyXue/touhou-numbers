extends Control
## Only the player queue remains visible. Enemy intentions are intentionally ignored.
const BEAM=preload("res://vfx/tn_beam_style.gd")
const PORTAL=preload("res://vfx/tn_portal_style.gd")
var _paths: Array[Dictionary]=[]
var _last_paths:Array[Dictionary]=[]
var _cancel_paths:Array[Dictionary]=[]
var _cancel_age:=1.0
var _cancel_color:=Color("b6efff")
var _phase_key:=""
var _now_ms:=0.0
var _reduced:=false
var _path_router: Callable
var _operation_router: Callable

func bind_operation_router(router: Callable)->void:
	_operation_router=router

func bind_path_router(router: Callable)->void:
	_path_router=router

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)

func show_snapshot(snapshot: Dictionary,rects: Dictionary,operators: Dictionary,reduced: bool)->void:
	var key:=str(snapshot.get("run",{}).get("phaseId",""))+"/"+str(snapshot.get("timing",{}).get("phaseStartMs",0))
	if key!=_phase_key:
		_last_paths=[];_cancel_paths=[];_phase_key=key
	_paths=[];_reduced=reduced
	var timing: Dictionary=snapshot.get("timing",{})
	_now_ms=float(timing.get("nowMs",0))
	var queue: Variant=snapshot.get("queuedOperation")
	if queue is Dictionary:
		var action: Dictionary=queue.get("action",{})
		var period:=float(timing.get("player",{}).get("periodMs",1))
		if str(action.get("source",""))=="one":period=maxf(period,float(timing.get("publicOne",{}).get("periodMs",1)))
		_add("player",action,float(queue.get("readyAtMs",_now_ms)),period,rects,operators)
		# Keep this tiny public geometry array by reference. Moving-anchor refresh
		# updates it too; the next snapshot replaces _paths without erasing it.
		_last_paths=_paths
	advance_timing(_now_ms)
	queue_redraw() # An executed/empty queue must erase its cached canvas commands.

func play_cancel(snapshot:Dictionary)->void:
	_cancel_paths=_last_paths.duplicate(true)
	_last_paths=[];_cancel_age=0.0
	var fire:Dictionary=snapshot.get("spell",{}).get("mokouHazards",{})
	_cancel_color=Color("ffbb59") if float(fire.get("blockedUntilMs",0))>float(snapshot.get("timing",{}).get("nowMs",0)) else Color("b6efff")
	queue_redraw()

func advance_visual(delta:float)->void:
	if _cancel_paths.is_empty():return
	_cancel_age+=delta
	if _cancel_age>=.52:_cancel_paths=[]
	queue_redraw()

func _add(owner: String,action: Dictionary,ready: float,period: float,rects: Dictionary,operators: Dictionary)->void:
	var source:=str(action.get("source",""));var target:=str(action.get("target",""));var op:=str(action.get("op",""))
	if not rects.has(source) or not rects.has(target) or not operators.has(op):return
	_paths.append({"owner":owner,"source":source,"target":target,"op":op,"readyAtMs":ready,"periodMs":maxf(1,period),
		"points":PackedVector2Array([rects[source].get_center(),operators[op].get_center(),rects[target].get_center()]),"progress":0.0,"intensity":.1})
	if _operation_router.is_valid():
		var route: Dictionary=_operation_router.call(action,self,false)
		if bool(route.get("active",false)):
			_paths[-1]["portalRoute"]=true
			_paths[-1]["segments"]=route.get("segments",[])
			_paths[-1]["transfers"]=route.get("transfers",[])
			return
	if _path_router.is_valid(): _paths[-1]["segments"]=_path_router.call(_paths[-1].points,self)

func advance_timing(now_ms: float)->void:
	_now_ms=now_ms
	for path: Dictionary in _paths:
		path.progress=clampf(1-(float(path.readyAtMs)-now_ms)/float(path.periodMs),0,1)
		path.intensity=.12+.88*float(path.progress)
	if not _paths.is_empty():queue_redraw()

func refresh_geometry(rects:Dictionary,operators:Dictionary,include_cancel:bool=false)->void:
	# Preserve readyAtMs, progress and intensity while anchors move.
	var groups:Array=[_paths]
	if include_cancel:
		groups.append(_cancel_paths)
		if _paths.is_empty():groups.append(_last_paths)
	for paths:Array in groups:
		for path:Dictionary in paths:_relayout_path(path,rects,operators)
	if not _paths.is_empty() or not _cancel_paths.is_empty():queue_redraw()

func _relayout_path(path:Dictionary,rects:Dictionary,operators:Dictionary)->void:
	if not rects.has(path.source) or not rects.has(path.target) or not operators.has(path.op):return
	path.points=PackedVector2Array([rects[path.source].get_center(),operators[path.op].get_center(),rects[path.target].get_center()])
	path.erase("portalRoute");path.erase("transfers");path.erase("segments")
	if _operation_router.is_valid():
		var route:Dictionary=_operation_router.call({"type":"operate","source":path.source,"target":path.target,"op":path.op},self,false)
		if bool(route.get("active",false)):
			path.portalRoute=true;path.segments=route.get("segments",[]);path.transfers=route.get("transfers",[]);return
	if _path_router.is_valid():path.segments=_path_router.call(path.points,self)

func _draw()->void:
	for path:Dictionary in _cancel_paths:
		var segments:Array=path.get("segments",[])
		if segments.is_empty():segments=[path.points]
		var t:float=clampf(_cancel_age/.52,0,1)
		for points:PackedVector2Array in segments:
			for i:int in range(1,points.size()):
				for fragment:int in 12:
					var f:float=fragment/12.0
					var shift:=Vector2(sin(fragment*2.7)*24,20+fragment%3*10)*t if not _reduced else Vector2.ZERO
					var a:Vector2=points[i-1].lerp(points[i],f)+shift
					var b:Vector2=points[i-1].lerp(points[i],minf(1,f+.045*(1-t)))+shift
					draw_line(a,b,Color(_cancel_color,(1-t)*.95),5,true)
					draw_circle(a,4*(1-t),Color(_cancel_color,(1-t)*.4))
	for path: Dictionary in _paths:
		if not bool(path.get("portalRoute",false)) or not path.get("segments",[]).is_empty():
			BEAM.paint_paths(self,path.get("segments",[]),path.points,Color("9cecf2"),0.0,
				{"queued":true,"reduced":true,"intensity":float(path.intensity),"sourceRadius":35.0,"targetRadius":35.0})
		PORTAL.paint(self,path.get("transfers",[]),0.0,true,true,true,float(path.intensity))

func cancel_all()->void:
	_paths=[];_last_paths=[];_cancel_paths=[];_phase_key="";queue_redraw()

func debug_visual_state()->Dictionary:
	return {"paths":_paths.duplicate(true),"cachedPaths":_last_paths.size(),"cancelPaths":_cancel_paths.size(),"cancelAge":_cancel_age,"nowMs":_now_ms,"mouseIgnore":mouse_filter==Control.MOUSE_FILTER_IGNORE,"selfProcessing":is_processing()}
