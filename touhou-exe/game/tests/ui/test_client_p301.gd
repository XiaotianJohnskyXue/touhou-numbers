extends "res://tests/ui/test_client_p28.gd"
const IMPACT=preload("res://vfx/tn_impact_layer.gd")
const ETERNITY=preload("res://vfx/tn_eternity_hazards.gd")
const FX=preload("res://vfx/tn_fx_layer.gd")
const GUIDANCE=preload("res://vfx/tn_guidance_overlay.gd")
var impact:Control
var eternity:Control
var fx:Control
var guide:Control
var serial:=0
var completed_cases:=0

func event(kind:String,snap:Dictionary,details:Dictionary={})->Dictionary:
	serial+=1
	return {"id":"visual-"+str(serial),"kind":kind,"snapshot":snap,"details":details,"label":"历史记录保留，不应浮到战场"}

func reset_fx()->void:
	for layer:Control in [impact,eternity,fx,guide,fire,stage,bullets]:layer.cancel_all()

func present(enemy:String,index:int,reduced:bool)->Dictionary:
	reset_fx()
	var snap:Dictionary=service(index,enemy).get_snapshot()
	view.show_route("battle",{"reduced_motion":reduced});view.show_snapshot(snap);view.resume_battle_layout();await frames(8)
	fx.show_snapshot(snap,view.get_hand_rects(fx),reduced,view.get_operator_rects(fx))
	return snap

func cases(prefix:String,reduced:bool)->void:
	var snap:Dictionary=await present("rumia",3,reduced)
	check(prefix+"/no-response-guidance",view._notice.text.is_empty() and view._notice.modulate.a==0 and view._status.text.is_empty())
	var area:Rect2=view.battlefield_rect(view)
	var hands:Dictionary=view.get_hand_rects(view)
	view.show_feedback("无法执行 · 除法必须整除；0不能作为除数。".repeat(12));await frames()
	check(prefix+"/error-still-readable",view._status.text.contains("必须整除") and view._feedback_is_error)
	check(prefix+"/long-error-never-reflows",area==view.battlefield_rect(view) and hands==view.get_hand_rects(view))
	view._feedback_until=0;view._refresh_preview()
	guide.show_snapshot(snap,view.get_hand_rects(guide),reduced);guide.advance(.4)
	await shot(prefix+"-lamp-no-instructions")
	snap=await present("flandre",7,reduced)
	var target:String=snap.playerUnits[0].hands[0].id
	var source:String=snap.enemyUnits[0].hands[0].id
	var queued:Dictionary=snap.duplicate(true)
	queued.queuedOperation={"action":{"source":source,"target":target,"op":"sub"},"readyAtMs":12000}
	fx.show_snapshot(queued,view.get_hand_rects(fx),reduced,view.get_operator_rects(fx))
	check(prefix+"/queue-shown",fx._intent_lines._paths.size()==1)
	var moved:Dictionary=view.get_hand_rects(fx)
	moved[source].position+=Vector2(12,0)
	fx.refresh_moving_anchors(moved,view.get_operator_rects(fx))
	check(prefix+"/queue-cache-follows-moving-anchors",fx._intent_lines._last_paths[0].points[0].distance_to(moved[source].get_center())<.01)
	var cleared:Dictionary=snap.duplicate(true)
	cleared.spell.mokouHazards.blockedUntilMs=16667
	fx.show_snapshot(cleared,view.get_hand_rects(fx),reduced,view.get_operator_rects(fx))
	fx.play_event(event("queueCancelled",cleared),view.get_hand_rects(fx),reduced,view.get_operator_rects(fx))
	check(prefix+"/queue-null-before-event-still-dissolves",fx._intent_lines._cancel_paths.size()==1 and fx._intent_lines._paths.is_empty())
	var age:float=fx._intent_lines._cancel_age;await frames(8)
	check(prefix+"/paused-queue-effect-does-not-age",fx._intent_lines._cancel_age==age)
	var relocated:Dictionary=view.get_hand_rects(fx)
	relocated[target].position+=Vector2(0,-25)
	fx.show_snapshot(cleared,relocated,reduced,view.get_operator_rects(fx));fx.refresh_operation_geometry()
	check(prefix+"/paused-resize-rebases-cancel-path",fx._intent_lines._cancel_paths[0].points[-1].distance_to(relocated[target].get_center())<.01 and fx._intent_lines._cancel_age==age)
	fx.refresh_moving_anchors(view.get_hand_rects(fx),view.get_operator_rects(fx))
	check(prefix+"/motion-preserves-cancel-animation",fx._intent_lines._cancel_paths.size()==1 and fx._intent_lines._cancel_age==age)
	fx._process(.15)
	fire.sync_snapshot(cleared,view.battlefield_rect(fire).grow(-30),reduced)
	fire.set_pointer(Vector2(980,600),false);fire.advance_timing(6000)
	await shot(prefix+"-burn-and-cancel")
	fx._process(.6);check(prefix+"/queue-effect-bounded",fx._intent_lines._cancel_paths.is_empty())
	snap=await present("sakuya",5,reduced)
	check(prefix+"/no-frozen99-or-disabled-prose",view._unit_views.reimu.caption.text=="博丽灵梦 · 耐久" and view._unit_views.reimu.clock_label.text.is_empty() and view._hand_buttons["p-reimu-l"].status_label.text.is_empty())
	snap.spell.eternity.cutBlockedUntilMs=16667
	eternity.sync_snapshot(snap,view.get_hand_rects(eternity),view.battlefield_rect(eternity).grow(-30),reduced,view.get_actor_visuals(eternity))
	eternity.set_pointer(Vector2(1010,610));eternity.advance_timing(5000)
	impact.play_event(event("potionCollision",snap,{"effect":"cut-block"}),view.get_hand_rects(impact),view.get_operator_rects(impact),reduced,view.get_actor_visuals(impact))
	check(prefix+"/blue-hit-no-banner",impact._banner.is_empty())
	check(prefix+"/cursor-lock-persists",eternity._blocked)
	await shot(prefix+"-blue-lock-countdown")
	eternity.advance_timing(17000);check(prefix+"/lock-recovers",not eternity._blocked)
	await shot(prefix+"-blue-recovery")
	snap=await present("sakuya",1,reduced)
	impact.play_event(event("timeStopStart",snap,{"unitId":"sakuya","stepCount":2}),view.get_hand_rects(impact),view.get_operator_rects(impact),reduced,view.get_actor_visuals(impact))
	impact.play_event(event("enemyOperate",snap,{"unitId":"sakuya","step":0,"stepCount":2,"source":"p-reimu-l","target":"e-sakuya-l","op":"add","formula":"2＋5＝7"}),view.get_hand_rects(impact),view.get_operator_rects(impact),reduced,view.get_actor_visuals(impact))
	impact._process(.34);check(prefix+"/timestop-two-visible-slots",impact._time_stop._front.state.stepCount==2)
	await shot(prefix+"-timestop-progress")
	snap=await present("satori",3,reduced)
	impact.play_event(event("unconsciousTakeover",snap,{"action":{"source":"e-satori-l","target":"p-reimu-l","op":"add"}}),view.get_hand_rects(impact),view.get_operator_rects(impact),reduced,view.get_actor_visuals(impact))
	impact._process(.35);check(prefix+"/takeover-projectile-no-banner",impact._banner.is_empty() and not impact._takeover.is_empty())
	await shot(prefix+"-takeover")
	impact.cancel_all()
	impact.play_event(event("lifeLost",snap,{"unitId":"cursor"}),view.get_hand_rects(impact),view.get_operator_rects(impact),reduced,view.get_actor_visuals(impact))
	impact._process(.22);check(prefix+"/life-loss-symbol-no-banner",not impact._life_badge.is_empty() and impact._banner.is_empty())
	await shot(prefix+"-life-loss")
	impact.cancel_all();check(prefix+"/life-symbol-cleans",impact._life_badge.is_empty())
	snap=await present("flandre",3,reduced)
	snap.spell.cursorBullets.blockedUntilMs=8333
	bullets.sync_snapshot(snap,view.battlefield_rect(bullets).grow(-30),reduced)
	bullets.set_pointer(Vector2(1000,600));bullets.advance_timing(4000)
	await shot(prefix+"-alone-countdown")
	snap=await present("flandre",15,reduced)
	snap.spell.fateCoins.collectionBlockedUntilMs=11111
	stage.sync_snapshot(snap,view.fate_arena_rect(stage),reduced,view.get_actor_visuals(stage))
	stage.set_pointer(Vector2(1000,640));stage.advance_timing(3500)
	await shot(prefix+"-bonus-block")
	reset_fx();view.show_route("title");await frames()
	completed_cases+=1
	check(prefix+"/leave-no-stale-effects",impact._life_badge.is_empty() and fx._intent_lines._cancel_paths.is_empty() and not eternity.visible and not fire.visible and not stage.visible)

func run()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=").trim_suffix("/")+"/"
		if arg=="--screenshots":screenshots=true
	out=ProjectSettings.globalize_path(out);DirAccess.make_dir_recursive_absolute(out)
	root.borderless=true;root.position=Vector2i.ZERO;root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	catalog=CATALOG.new();catalog.load_catalog()
	view=VIEW.new();root.add_child(view);view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);view.bind_assets(catalog.resolve_asset)
	stage=STAGE.new();root.add_child(stage);stage.bind_assets(catalog.resolve_asset)
	fire=FIRE.new();root.add_child(fire);bullets=BULLETS.new();root.add_child(bullets)
	impact=IMPACT.new();root.add_child(impact);impact.set_process(false)
	eternity=ETERNITY.new();root.add_child(eternity)
	fx=FX.new();root.add_child(fx);fx.set_process(false)
	guide=GUIDANCE.new();root.add_child(guide);await frames(8)
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await frames(8)
		for reduced:bool in [false,true]:await cases(str(resolution.x)+("-reduced" if reduced else "-full"),reduced)
	check("all-four-cases-finished",completed_cases==4)
	FileAccess.open(out+"report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"assertions":checks,"screenshots":shots,"scope":"isolated public DTO visual fixtures; no core/rules modifications"},"  "))
	print("P301_CLIENT checks=",checks.size()," failures=",failures.size())
	reset_fx();for node:Control in [view,stage,fire,bullets,impact,eternity,fx,guide]:node.queue_free()
	await frames();quit(0 if failures.is_empty() else 1)
