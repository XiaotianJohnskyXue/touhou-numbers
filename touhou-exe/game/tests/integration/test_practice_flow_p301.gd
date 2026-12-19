extends SceneTree
const Story=preload("res://app/story_flow.gd")
const Content=preload("res://core/tn_p23_content.gd")
var checks:Array=[]
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
	checks.append(label)
	if not ok: failures.append(label);push_error(label)
func configured()->RefCounted:
	var flow=Story.new()
	flow.configure(JSON.parse_string(FileAccess.get_file_as_string("res://content/story/story.zh-CN.json")),JSON.parse_string(FileAccess.get_file_as_string("res://content/story/dialogue_routes.json")),JSON.parse_string(FileAccess.get_file_as_string("res://content/story/stage_directions.json")))
	return flow
func event(stage:int,index:int,kind:String)->Dictionary:
	return {"kind":kind,"details":{"stage":stage},"snapshot":{"run":{"campaign":"main","practice":true,"stage":stage,"spellIndex":index}}}
func drain(flow:RefCounted)->Array:
	var played:Array=[]
	for i:int in 32:
		if not flow.has_story():break
		var scene:Dictionary=flow.next_scene();played.append(scene.id);flow.finish(scene.id)
	return played
func run()->void:
	for stage:int in Content.ENCOUNTERS.size():
		var flow=configured();flow.begin("stage-test",true,"main",{"stage":stage,"practiceMode":"stage"})
		check("stage-intro-"+str(stage),drain(flow)==["stage%d_intro"%(stage+1)])
		for index:int in Content.ENCOUNTERS[stage].spells.size():
			flow.consume_events([event(stage,index,"spellStart"),event(stage,index,"spellStart")])
			var played:Array=drain(flow)
			if Content.ENCOUNTERS[stage].spells[index].kind=="spell":check("stage-spell-dialogue-"+str(stage)+"-"+str(index),played.size()==1)
		flow.consume_events([event(stage,Content.ENCOUNTERS[stage].spells.size()-1,"stageClear")])
		var outro:Array=["stage%d_clear"%(stage+1),"ending"] if stage==5 else ["stage%d_clear"%(stage+1)]
		check("stage-outro-no-next-stage-"+str(stage),drain(flow)==outro)
		for index:int in Content.ENCOUNTERS[stage].spells.size():
			if Content.ENCOUNTERS[stage].spells[index].kind!="spell":continue
			flow=configured();flow.begin("spell-test",true,"main",{"stage":stage,"spellIndex":index,"practiceMode":"spell"})
			flow.consume_events([event(stage,index,"spellStart")])
			var ledger:Dictionary=flow.export_ledger();var restored=configured()
			check("practice-ledger-"+str(stage)+"-"+str(index),restored.import_ledger(ledger) and restored.pending==flow.pending)
			var ids:Array=drain(flow)
			check("spell-has-stage-and-instructions-"+str(stage)+"-"+str(index),ids[0]=="stage%d_intro"%(stage+1) and ids.any(func(id:String)->bool:return id.begins_with("spell_intro_")))
			flow.consume_events([event(stage,index,"victory")]);ids=drain(flow)
			check("spell-outro-only-last-"+str(stage)+"-"+str(index),ids==(outro if index==Content.ENCOUNTERS[stage].spells.size()-1 else []))
	var old=configured();old.begin("legacy",true)
	check("old-empty-practice-ledger",configured().import_ledger(old.export_ledger()))
	FileAccess.open("res://../verification/tests/support/practice-flow.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures},"  "))
	print("P301_PRACTICE_FLOW checks=",checks.size()," failures=",failures.size());quit(0 if failures.is_empty() else 1)
