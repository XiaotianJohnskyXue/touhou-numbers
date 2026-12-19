extends SceneTree
const E=preload("res://core/tn_engine.gd")
const S=preload("res://core/tn_battle_service.gd")
const C=preload("res://core/tn_content.gd")
var failures:Array=[]
var checks:int=0
var phases:Dictionary={}

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);push_error(label)

func configured()->RefCounted:
	var service=S.new()
	var result:Dictionary=service.configure({"version":C.VERSION,"rules":C.RULES,"pacing":C.PACING,"timing":C.TIMING,"operations":C.OPERATIONS,"bomb":C.BOMB,"difficulties":C.DIFFICULTIES,"encounters":C.ENCOUNTERS})
	check(result.ok,"configure")
	return service

func roundtrip(service:RefCounted,label:String)->void:
	var saved:Dictionary=service.export_save()
	var target:RefCounted=configured()
	var result:Dictionary=target.import_save(JSON.parse_string(JSON.stringify(saved)))
	check(result.ok,label+" import: "+str(result.error))
	if not result.ok:return
	check(target.export_save().state==saved.state,label+" state equality")
	check(target.export_save().eventNamespace==saved.eventNamespace,label+" event namespace")
	check(target.export_save().eventSerial==saved.eventSerial,label+" event serial")
	check(not result.has("migration"),label+" no migration")
	phases[saved.state.phase]=true

func reject_unchanged(service:RefCounted,payload:Dictionary,label:String,code:String)->void:
	var before:Dictionary=service.export_save()
	var result:Dictionary=service.import_save(payload)
	check(not result.ok and result.error.code==code,label+" rejected with "+code)
	check(service.export_save()==before,label+" no live-state mutation")

func _initialize()->void:call_deferred("run")
func run()->void:
	var service:RefCounted=configured()
	check(service._content_fingerprint=="51b3ebc899dab5cc7d5bd6e4c00c06766c3a33da90bbb41fe8d421008131306a","main content fingerprint unchanged")
	check(service._extra_content_fingerprint=="5d6f483df15bf3077538ebae1ede0aa986092c8e6ffabd60a9de944d3659800b","Extra content fingerprint unchanged")
	for difficulty:String in ["easy","normal","hard","lunatic"]:
		service.new_run({"difficulty":difficulty,"seed":303})
		roundtrip(service,difficulty+" fresh")
		var saved:Dictionary=service.export_save()
		var old:Dictionary=saved.duplicate(true);old.contentFingerprint="old-version-fingerprint"
		reject_unchanged(service,old,difficulty+" old fingerprint","unsupported_save_version")
		for key:String in ["p26Completed","p27CompletedSnapshot","p28CompletedSnapshot","p29CompletedSnapshot","legacyPhaseLimitMs"]:
			old=saved.duplicate(true);old.state[key]=1 if key=="legacyPhaseLimitMs" else saved.state.duplicate(true) if key in ["p28CompletedSnapshot","p29CompletedSnapshot"] else true
			reject_unchanged(service,old,difficulty+" "+key,"unsupported_save_version")
		for key:String in ["legacyLedger","currentDifficulty","legacyUnscored"]:
			old=saved.duplicate(true);old.state.score[key]={} if key=="legacyLedger" else "normal" if key=="currentDifficulty" else true
			reject_unchanged(service,old,difficulty+" "+key,"unsupported_save_version")
		old=saved.duplicate(true);old.state.lives="3"
		reject_unchanged(service,old,difficulty+" malformed live type","invalid_save")
		var bomb:Dictionary=service.dispatch({"kind":"bomb"})
		check(bomb.ok,difficulty+" legal BOMB")
		roundtrip(service,difficulty+" after BOMB")
	# Real API transitions: two BOMB actions seal the two player hands.
	service.new_run({"difficulty":"normal","seed":303})
	service.dispatch({"kind":"bomb"});service.dispatch({"kind":"bomb"})
	roundtrip(service,"post clear current API")
	# Synthetic sealed fixtures exercise the current deferred dialogue transitions.
	var state:Dictionary=E.create_run({"difficulty":"normal","seed":304})
	for phase:int in E.encounters(state)[0].spells.size():
		for unit:Dictionary in state.battle.playerUnits:
			for hand:Dictionary in unit.hands:hand.value=hand.goal;hand.sealed=true
		var events:Array=[]
		E.clear_phase(state,true,events)
		service._state=state
		roundtrip(service,"first-stage transition "+str(phase))
		if state.phase=="stageEnd":break
		state.spellIndex+=1;E.start_spell(state)
	service.new_practice({"difficulty":"normal","seed":303,"enemyId":"rumia","practiceMode":"spell","spellIndex":1})
	service.dispatch({"kind":"bomb"});service.dispatch({"kind":"bomb"})
	roundtrip(service,"spell practice won")
	service.new_extra({"seed":303})
	roundtrip(service,"Extra fresh internal compatibility")
	# A seeded idle run exercises settled defeat and its score ledger.
	service.new_run({"difficulty":"lunatic","seed":307})
	for i:int in 250:
		if service._state.phase!="battle":break
		var reply:Dictionary=E.advance_time(service._state,service._state.timing.nowMs+10000)
		check(not reply.has("error"),"idle advance "+str(i))
		service._state=reply.state
	check(service._state.phase=="lost","idle run reaches loss")
	roundtrip(service,"current defeated score ledger")
	var report:Dictionary={"passed":failures.is_empty(),"checks":checks,"failures":failures,"phases":phases.keys(),"scope":"Exact current fingerprints, JSON fresh and settled saves, live BOMB transitions, synthetic first-stage deferred transitions, explicit rejection of old fingerprints/historical ledgers, no mutation on rejection; no gameplay balance claim."}
	var args:PackedStringArray=OS.get_cmdline_user_args()
	if not args.is_empty():
		var file:=FileAccess.open(args[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(report,"  "));file.close()
	print(JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
