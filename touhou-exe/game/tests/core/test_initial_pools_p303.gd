extends SceneTree
const E=preload("res://core/tn_engine.gd")
const S=preload("res://core/tn_battle_service.gd")
const D=preload("res://core/tn_p23_content.gd")
const C=preload("res://core/tn_content.gd")
var failures: Array=[]
var checks:int=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label);push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var begun:int=Time.get_ticks_usec()
	var setups:int=0
	var content:Dictionary={"version":C.VERSION,"rules":C.RULES,"pacing":C.PACING,"timing":C.TIMING,"operations":C.OPERATIONS,"bomb":C.BOMB,"difficulties":C.DIFFICULTIES,"encounters":C.ENCOUNTERS}
	var service=S.new();service.configure(content)
	for campaign:String in ["main","extra"]:
		for diff:String in (["easy","normal","hard","lunatic"] if campaign=="main" else ["hard"]):
			var encounters:Array=D.ENCOUNTERS if campaign=="main" else D.EXTRA_ENCOUNTERS
			for stage:int in encounters.size():
				for phase:int in encounters[stage].spells.size():
					var definition:Dictionary=encounters[stage].spells[phase]
					var label:String=campaign+"/"+diff+"/"+definition.id
					for pool:int in D.START_POOLS[definition.id].size():
						var state:Dictionary=E.create_run({"difficulty":diff,"seed":303,"campaign":campaign})
						state.practice=true;state.practiceMode="spell" if definition.kind!="nonspell" else "stage"
						state.stage=stage;state.spellIndex=phase;state.erase("score")
						E.start_spell(state,D.origin(definition.id,pool,diff))
						var reason:String=E.state_error(state)
						check(reason.is_empty(),label+"/"+str(pool)+"/initial:"+reason)
						var before:Dictionary=state.duplicate(true)
						var reply:Dictionary=E.advance_time(state,state.timing.nowMs+4000)
						check(state==before,label+"/no input mutation")
						check(not reply.has("error"),label+"/advance:"+str(reply.get("error")))
						if reply.has("error"):continue
						reason=E.state_error(reply.state)
						check(reason.is_empty(),label+"/advanced:"+reason)
						service._state=reply.state
						var saved:Dictionary=service.export_save()
						var result:Dictionary=service.import_save(JSON.parse_string(JSON.stringify(saved)))
						check(result.ok,label+"/serialized import:"+str(result.error))
						setups+=1
	var stats:Dictionary={"checks":checks,"failures":failures,"passed":failures.is_empty(),"initialBoards":setups,"durationSeconds":float(Time.get_ticks_usec()-begun)/1000000,"mainFingerprint":service._content_fingerprint,"extraFingerprint":service._extra_content_fingerprint,"scope":"All current initial pools, four main difficulties and fixed Extra difficulty; 4000 internal ms transitions, immutable input, JSON save roundtrip. No Main/UI or human-win-rate claim."}
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE);f.store_string(JSON.stringify(stats,"  "));f.close()
	print(JSON.stringify(stats))
	quit(0 if failures.is_empty() else 1)
