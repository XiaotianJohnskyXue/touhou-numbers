extends "res://tests/ui/test_client_p26.gd"
const STAGE=preload("res://vfx/tn_p28_stage.gd")
const FIRE=preload("res://vfx/tn_mokou_hazards.gd")
const GEOMETRY=preload("res://core/tn_p28_geometry.gd")
const MK=preload("res://core/tn_mokou.gd")
const BC=preload("res://core/tn_cursor_bullets.gd")
var stage:Control
var fire:Control
var geometry_observations:Array=[]

func display(index:int)->Dictionary:
	var snap:Dictionary=service(index,"flandre").get_snapshot()
	view.show_route("battle");view.show_snapshot(snap);view.resume_battle_layout()
	await frames(8)
	var area:Rect2=view.fate_arena_rect(fire) if index==15 else view.battlefield_rect(fire).grow(-30)
	fire.sync_snapshot(snap,area,view._reduced_motion)
	stage.sync_snapshot(snap,area,view._reduced_motion,view.get_actor_visuals(stage))
	bullets.sync_snapshot(snap,Rect2(Vector2.ZERO,view.size) if index==5 else area,view._reduced_motion)
	return snap

func cases(prefix:String,reduced:bool)->void:
	view._reduced_motion=reduced
	var snap:Dictionary=await display(3)
	check(prefix+"/alone-target4",snap.playerUnits[0].hands.all(func(h:Dictionary)->bool:return h.goal==4))
	var texture_id:String=view._unit_views[snap.enemyUnits[0].id].portrait_asset_id
	check(prefix+"/bear-asset",texture_id=="prop_doll_0")
	check(prefix+"/entry-starts",stage.begin_entry(snap,view.battlefield_rect(stage).grow(-30),reduced,view.get_actor_visuals(stage)))
	view.set_p28_entry_active(true);stage.advance_visual(1.2)
	await shot(prefix+"-possession-entry")
	stage.advance_visual(1.3);view.set_p28_entry_active(false)
	check(prefix+"/entry-finished",stage.debug_state().entry<0)
	check(prefix+"/entry-no-repeat",not stage.begin_entry(snap,view.battlefield_rect(stage).grow(-30),reduced,view.get_actor_visuals(stage)))
	await shot(prefix+"-possession")
	snap=await display(5)
	var rows:Array=snap.spell.cursorBullets.ribbons
	check(prefix+"/maze-two-rays",rows.size()==2 and rows[0].rayCount==2)
	bullets.advance_timing(rows[0].warningAtMs+100)
	check(prefix+"/maze-warning-full",bullets._ribbon_nodes[0].under.points.size()==97 and bullets._ribbon_nodes[0].under.visible)
	await shot(prefix+"-maze-warning")
	bullets.advance_timing(rows[0].startedAtMs+1000)
	check(prefix+"/maze-solid",bullets._ribbon_nodes[0].under.default_color.a>.8)
	await shot(prefix+"-maze-solid")
	bullets.cancel_all()
	snap=await display(7)
	snap.spell.mokouHazards.birds=[{"id":"visual-phoenix","origin":[.5,.12],"velocity":[.00002,.000045],"startedAtMs":0,"expiresAtMs":33333,"angle":2.72}]
	snap.spell.mokouHazards.trails=snap.spell.mokouHazards.birds
	fire.sync_snapshot(snap,view.battlefield_rect(fire).grow(-30),reduced);fire.advance_timing(10000)
	await shot(prefix+"-phoenix-trail")
	snap=await display(11)
	var area:Rect2=view.battlefield_rect(fire).grow(-30)
	var base:Dictionary=view.get_interaction_hand_rects(fire)
	var outside:=0;var overlap:=0
	for sample:int in 241:
		view.advance_volcano_motion(MK.ms(60)*sample/240.0,true)
		var hands:Dictionary=view.get_hand_rects(fire);var gates:Dictionary=view.get_operator_rects(fire)
		for id:String in hands:
			if not area.encloses(hands[id]):outside+=1
			for gate:Rect2 in gates.values():
				if gate.intersects(hands[id]):overlap+=1
	check(prefix+"/fuji-base-layout-stable",base==view.get_interaction_hand_rects(fire))
	check(prefix+"/fuji-in-bounds",outside==0)
	check(prefix+"/fuji-numbers-never-overlap-operators",overlap==0)
	geometry_observations.append({"label":prefix,"fujiGateHandOverlapSamples":overlap,"outOfBoundsSamples":outside,"area":str(area),"base":str(base)})
	view.advance_volcano_motion(13000,true);fire.advance_timing(13000)
	await shot(prefix+"-fuji")
	snap=await display(13)
	check(prefix+"/coop-four-side-operators",view.get_side_operator_rects(stage).size()==4)
	var action:Dictionary={"source":snap.enemyUnits[0].hands[0].id,"target":snap.enemyUnits[1].hands[0].id,"op":"sub"}
	check(prefix+"/coop-actual-side-route",view.coop_operator_route(action,stage).get("active",false))
	action.source=snap.playerUnits[0].hands[0].id
	check(prefix+"/coop-player-keeps-main-route",view.coop_operator_route(action,stage).is_empty())
	await shot(prefix+"-cooperation")
	snap=await display(15)
	check(prefix+"/fate-no-number-nodes",view._unit_views.values().all(func(g:Control)->bool:return not g.visible) and view._op_buttons.values().all(func(g:Control)->bool:return not g.visible) and not view._sources_row.visible)
	snap.spell.fateCoins.collected=37
	var projectiles:Array=[]
	for i:int in 3:projectiles.append({"id":"p"+str(i),"kind":["orb","butterfly","phoenix"][i],"origin":[.2+i*.3,.45],"velocity":[0,.00002],"startedAtMs":0,"expiresAtMs":40000,"angle":PI})
	snap.spell.fateCoins.projectiles=projectiles
	snap.spell.fateCoins.coins=[]
	for i:int in 18:snap.spell.fateCoins.coins.append({"id":"c"+str(i),"kind":"coin","origin":[.07+i*.05,.72],"velocity":[0,0],"startedAtMs":0,"expiresAtMs":40000,"radius":.019})
	view.show_snapshot(snap);await frames(6)
	stage.sync_snapshot(snap,view.fate_arena_rect(stage),reduced,view.get_actor_visuals(stage));stage.advance_timing(3000)
	check(prefix+"/fate-coins-batched",stage.debug_state().coins==18 and stage.get_child_count()==1)
	var loads:int=stage.debug_state().textureLoads
	for i:int in 60:stage.advance_timing(3000+i*40)
	check(prefix+"/fate-no-per-frame-load",stage.debug_state().textureLoads==loads)
	await shot(prefix+"-fate")
	view.show_route("title");stage.cancel_all();fire.cancel_all();bullets.cancel_all();await frames()
	check(prefix+"/exit-restores",view._enemy_row.visible and view._player_row.visible and view._op_frame_space.visible and not stage.visible and not fire.visible)

func run()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=").trim_suffix("/")+"/"
		if arg=="--screenshots":screenshots=true
	out=ProjectSettings.globalize_path(out);DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1920,1080);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	catalog=CATALOG.new();catalog.load_catalog()
	view=VIEW.new();root.add_child(view);view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);view.bind_assets(catalog.resolve_asset)
	stage=STAGE.new();root.add_child(stage);stage.bind_assets(catalog.resolve_asset)
	fire=FIRE.new();root.add_child(fire)
	bullets=BULLETS.new();root.add_child(bullets);await frames(8)
	for resolution:Vector2i in [Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=resolution;await frames(8)
		for reduced:bool in [false,true]:await cases(str(resolution.x)+("-reduced" if reduced else "-full"),reduced)
	FileAccess.open(out+"report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty(),"assertions":checks,"screenshots":shots,"geometry":geometry_observations,"scope":"isolated public UI and shared geometry; synthetic projectile visual fixtures; no Main clock or win rate claim"},"  "))
	print("P28_CLIENT checks=",checks.size()," failures=",failures.size()," geometry=",geometry_observations)
	view.queue_free();stage.queue_free();fire.queue_free();bullets.queue_free();await frames(2);quit(0 if failures.is_empty() else 1)
