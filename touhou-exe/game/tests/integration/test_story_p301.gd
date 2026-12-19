extends SceneTree
const Story=preload("res://app/story_flow.gd")
var checks:Array=[]
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
	checks.append({"label":label,"passed":ok})
	if not ok:failures.append(label);push_error(label)
func data(path:String)->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(path))
func drain(flow:RefCounted)->void:
	for i:int in 12:
		if not flow.has_story():break
		flow.finish(flow.next_scene().id)
func event(index:int,kind:String="spellStart")->Dictionary:
	return {"kind":kind,"details":{"stage":5},"snapshot":{"run":{"campaign":"main","practice":false,"stage":5,"spellIndex":index}}}
func run()->void:
	var story:Dictionary=data("res://content/story/story.zh-CN.json")
	var routing:Dictionary=data("res://content/story/dialogue_routes.json")
	var staging:Dictionary=data("res://content/story/stage_directions.json")
	var assets:Dictionary={}
	for row:Dictionary in data("res://data/assets-manifest.json").assets:assets[row.id]=row.file
	check("revision",story.storyRevision=="STORY-24")
	check("62-scenes",story.scenes.size()==62)
	var total:int=0
	for scene:Dictionary in story.scenes:
		total+=scene.lines.size()
		for line:Dictionary in scene.lines:
			for portrait:String in line.get("portraits",{}).values():
				check("portrait-"+scene.id+"-"+portrait,assets.has(portrait) and FileAccess.file_exists("res://"+str(assets.get(portrait,""))))
	check("391-lines",total==391)
	for item:Array in [[6,"mokou_intro"],[7,"spell_intro_mokou_phoenix"],[9,"spell_intro_mokou_honest"],[11,"spell_intro_mokou_volcano"],[12,"stage6_coop_intro"],[13,"spell_intro_mokou_tobe"],[14,"stage6_fate_warning"],[15,"spell_intro_mokou_sisyphus"]]:
		var flow=Story.new();flow.configure(story,routing,staging);flow.begin("p28-story",false);drain(flow)
		flow.consume_events([event(item[0]),event(item[0])])
		check(str(item[1])+"-once",flow.pending==[item[1]])
		var scene:Dictionary=flow.next_scene()
		check(str(item[1])+"-paused-skippable",scene.pauseBattle and scene.skippable)
		for line:Dictionary in scene.lines:
			check(str(item[1])+"-no-early-robot",not "robot_reimu" in str(line) and not "机器人" in line.text)
		var saved:Dictionary=JSON.parse_string(JSON.stringify(flow.export_ledger()))
		var restored=Story.new();restored.configure(story,routing,staging)
		check(str(item[1])+"-ledger",restored.import_ledger(saved) and restored.next_scene().id==item[1])
		flow.finish(item[1]);flow.consume_events([event(item[0])]);check(str(item[1])+"-no-replay",not flow.has_story())
		flow.begin("p28-practice",true);flow.consume_events([event(item[0])]);check(str(item[1])+"-practice-skip",not flow.has_story())
	var content=preload("res://core/tn_p23_content.gd").ENCOUNTERS
	for stage:int in content.size():
		for index:int in content[stage].spells.size():
			if content[stage].spells[index].kind!="spell":continue
			var matching:Array=routing.routes.filter(func(row:Dictionary)->bool:return row.get("enabled",false) and row.get("flow")=="main" and row.get("trigger",{}).get("kind")=="spellStart" and row.trigger.get("match",{}).get("stageIndex")==stage and row.trigger.get("match",{}).get("spellIndex")==index)
			check("all-spells-introduced-"+str(content[stage].spells[index].id),matching.size()==1)
	var end=Story.new();end.configure(story,routing,staging);end.begin("p28-ending",false);drain(end)
	end.consume_events([event(5,"stageClear")]);check("old-stage6-end-not-reveal",not end.has_story())
	end.consume_events([event(15,"stageClear")]);check("new-final-reveal",end.pending==["stage6_clear"])
	var ending:Dictionary=end.next_scene();check("reveal-third-line",ending.lines[2].text=="你是机器人呀。")
	check("mokou-in-ending",ending.lines.any(func(line:Dictionary)->bool:return line.speaker=="mokou"))
	end.finish("stage6_clear");check("ending-keeps-extra-route",end.revealed and end.has_story())
	FileAccess.open("res://../verification/tests/support/story.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks.size(),"failures":failures,"passed":failures.is_empty()},"  "))
	print("P301_STORY checks=",checks.size()," failures=",failures.size());quit(0 if failures.is_empty() else 1)

