extends SceneTree
const Store=preload("res://app/run_records.gd")
var failures:Array=[]
var checks:int=0
func check(label:String,condition:bool)->void:
	checks+=1
	if not condition:failures.append(label);push_error(label)
func state(stage:int,index:int,status:String="battle",campaign:String="main")->Dictionary:
	return {"run":{"stage":stage,"spellIndex":index,"phase":status,"campaign":campaign,"difficulty":"normal","practice":false,"lives":3},"score":{"total":12340000,"stats":{"captured":1,"timeClears":1}}}
func _init()->void:call_deferred("run")
func run()->void:
	var dir:String="user://records-unit-p29-%s/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var path:String=dir+"scores.json"
	var store=Store.new();check("new-store",store.configure(path))
	check("active-no-false-result",Store.make_row(state(0,0),"a","test").is_empty())
	var row:Dictionary=Store.make_row(state(1,0),"a","test","abandoned")
	check("phase-progress-not-capture-count",row.cleared==6 and row.total==50 and row.percent==12)
	check("first-save",store.record(row))
	check("same-run-dedup",store.record(row) and store.recent().size()==1)
	var extra:Dictionary=Store.make_row(state(1,17,"won","extra"),"extra","test")
	check("extra-independent-total",extra.total==24 and extra.cleared==24 and extra.percent==100 and extra.difficulty=="extra")
	check("extra-save",store.record(extra))
	var practice:Dictionary=state(0,1,"won");practice.run.practice=true
	check("practice-excluded",Store.make_row(practice,"practice","test").is_empty())
	var end:Dictionary=Store.make_row(state(5,15,"won"),"clear","test")
	check("main-finish-100",end.total==50 and end.percent==100 and end.outcome=="clear")
	end.score=30000000;check("new-best",store.record(end) and store.bests()["main:normal"].score==30000000)
	end.score=100;check("late-lower-update",store.record(end) and store.bests()["main:normal"].score==row.score and store.recent().size()==3)
	var reload=Store.new();check("reload-valid",reload.configure(path))
	check("reload-records",JSON.stringify(reload.recent())==JSON.stringify(store.recent()))
	check("reload-bests",JSON.stringify(reload.bests())==JSON.stringify(store.bests()))
	check("backup-present",FileAccess.file_exists(path+".bak"))
	var changed:Dictionary=end.duplicate(true);changed.percent=999
	var bytes:PackedByteArray=FileAccess.get_file_as_bytes(path)
	check("bad-row-no-overwrite",not store.record(changed) and FileAccess.get_file_as_bytes(path)==bytes)
	var invalid:String=dir+"invalid.json";FileAccess.open(invalid,FileAccess.WRITE).store_string("{unrecognized old data}")
	var bad=Store.new();check("bad-file-preserved",not bad.configure(invalid) and not bad.record(row) and FileAccess.get_file_as_string(invalid)=="{unrecognized old data}")
	FileAccess.open("res://../verification/tests/support/records-unit.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
	print("P29_RECORDS checks=",checks," failures=",failures.size());quit(0 if failures.is_empty() else 1)
