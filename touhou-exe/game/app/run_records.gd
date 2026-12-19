extends RefCounted
## Local results only. No battle state, continuation, or practice records.
const CONTENT=preload("res://core/tn_p23_content.gd")
const AtomicJson=preload("res://app/atomic_json.gd")
const SCHEMA="tn-run-records-1"
const MAX_RECENT=1000
var _path:String=""
var _rows:Array=[]
var _bests:Dictionary={}
var _writable:bool=true
var error:String=""

func configure(path:String)->bool:
	_path=path;_rows=[];_bests={};_writable=true;error=""
	if not FileAccess.file_exists(path):return true
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>8*1024*1024:return _reject("原成绩文件无法读取，已保留且不会覆盖。")
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK:return _reject("原成绩格式无法识别，已保留且不会覆盖。")
	var parsed:Variant=parser.data
	if not parsed is Dictionary or parsed.get("schema")!=SCHEMA or not parsed.get("records") is Array or not parsed.get("bests") is Dictionary:return _reject("原成绩格式无法识别，已保留且不会覆盖。")
	if parsed.records.size()>MAX_RECENT:return _reject("原成绩条目超过当前格式范围，原文件已保留。")
	var ids:Dictionary={}
	for row:Variant in parsed.records:
		if not _valid_row(row) or ids.has(row.runId):return _reject("原成绩未通过检查，已保留且不会覆盖。")
		ids[row.runId]=true
	for key:Variant in parsed.bests:
		var row:Variant=parsed.bests[key]
		if not key is String or not _valid_row(row) or key!=_key(row):return _reject("原最高分记录无效，已保留且不会覆盖。")
	for row:Dictionary in parsed.records:_rows.append(_normalize_row(row))
	for key:String in parsed.bests:_bests[key]=_normalize_row(parsed.bests[key])
	return true

func _reject(message:String)->bool:
	_writable=false;error=message;return false

static func make_row(snapshot:Dictionary,run_id:String,version:String,outcome:String="")->Dictionary:
	var run:Dictionary=snapshot.get("run",{})
	if run.is_empty() or run.get("practice",false) or run_id.is_empty():return {}
	var campaign:String=str(run.get("campaign","main"))
	var content:Array=CONTENT.EXTRA_ENCOUNTERS if campaign=="extra" else CONTENT.ENCOUNTERS
	var stage:int=int(run.get("stage",-1));var phase_index:int=int(run.get("spellIndex",-1))
	if stage<0 or stage>=content.size() or phase_index<0 or phase_index>=content[stage].spells.size():return {}
	var total:int=0;var cleared:int=phase_index
	for i:int in content.size():
		total+=content[i].spells.size()
		if i<stage:cleared+=content[i].spells.size()
	var phase:String=str(run.get("phase",""))
	if phase=="won":cleared+=1;outcome="clear"
	elif phase=="lost":outcome="defeat"
	elif phase=="draw":outcome="draw"
	elif outcome.is_empty():return {}
	var stats:Dictionary=snapshot.get("score",{}).get("stats",{})
	return {"runId":run_id,"clientVersion":version,"campaign":campaign,"difficulty":"extra" if campaign=="extra" else str(run.get("difficulty","normal")),
		"score":int(snapshot.get("score",{}).get("total",0)),"cleared":cleared,"total":total,"percent":snappedf(100.0*cleared/total,.1),
		"outcome":outcome,"endedAt":Time.get_datetime_string_from_system(false),"utcOffsetMinutes":int(Time.get_time_zone_from_system().bias),
		"stage":stage,"phaseIndex":phase_index,"captured":int(stats.get("captured",0)),"timeClears":int(stats.get("timeClears",0)),"lives":int(run.get("lives",0))}

static func _integer(value:Variant)->bool:
	return (value is int or value is float) and is_finite(float(value)) and floor(float(value))==float(value) and absf(float(value))<9e15

static func _valid_row(row:Variant)->bool:
	if not row is Dictionary:return false
	for field:String in ["runId","clientVersion","campaign","difficulty","outcome","endedAt"]:
		if not row.get(field) is String or str(row[field]).is_empty() or str(row[field]).length()>128:return false
	if row.campaign not in ["main","extra"] or row.outcome not in ["clear","defeat","draw","abandoned","restarted"]:return false
	if row.difficulty not in (["extra"] if row.campaign=="extra" else ["easy","normal","hard","lunatic"]):return false
	for field:String in ["score","cleared","total","stage","phaseIndex","captured","timeClears","lives"]:
		if not _integer(row.get(field)) or int(row[field])<0:return false
	if row.total<1 or row.total>200 or row.cleared>row.total or row.captured>row.total or row.timeClears>row.total:return false
	if not _integer(row.get("utcOffsetMinutes")) or abs(int(row.utcOffsetMinutes))>24*60:return false
	if not (row.get("percent") is int or row.get("percent") is float) or not is_finite(float(row.percent)):return false
	if absf(float(row.percent)-snappedf(100.0*row.cleared/row.total,.1))>.001:return false
	return row.outcome!="clear" or row.cleared==row.total

static func _key(row:Dictionary)->String:return str(row.campaign)+":"+str(row.difficulty)

static func _normalize_row(row:Dictionary)->Dictionary:
	var value:Dictionary=row.duplicate(true)
	for key:String in ["score","cleared","total","stage","phaseIndex","captured","timeClears","lives","utcOffsetMinutes"]:value[key]=int(value[key])
	value.percent=float(value.percent)
	return value

func record(row:Dictionary)->bool:
	if not _writable or not _valid_row(row):return false
	var rows:Array=_rows.duplicate(true);var found:int=-1
	for index:int in rows.size():
		if rows[index].runId==row.runId:found=index;break
	var normalized:Dictionary=_normalize_row(row)
	if found>=0:
		normalized.endedAt=rows[found].endedAt
		if rows[found]==normalized:return true
		rows.remove_at(found)
	rows.push_front(normalized)
	if rows.size()>MAX_RECENT:rows.resize(MAX_RECENT)
	var bests:Dictionary=_bests.duplicate(true)
	# An exit can receive one last authoritative response; update the same run,
	# including downward score corrections, rather than adding another record.
	for key:String in bests.keys():
		if bests[key].runId==normalized.runId:bests.erase(key)
	for candidate:Dictionary in rows:
		var key:String=_key(candidate)
		if not bests.has(key) or candidate.score>bests[key].score or candidate.score==bests[key].score and candidate.cleared>bests[key].cleared:bests[key]=candidate.duplicate(true)
	var envelope:Dictionary={"schema":SCHEMA,"records":rows,"bests":bests}
	var written:Dictionary=AtomicJson.new().write_json(_path,envelope)
	if not written.ok:error="成绩"+str(written.message);return false
	_rows=rows;_bests=bests;error="";return true

func recent()->Array:return _rows.duplicate(true)
func bests()->Dictionary:return _bests.duplicate(true)
func result(row:Dictionary)->Dictionary:
	if row.is_empty():return {}
	var value:Dictionary=row.duplicate(true)
	value.bestScore=int(_bests.get(_key(row),{}).get("score",0))
	value.isBest=row.score>=value.bestScore
	value.saved=_rows.any(func(r:Dictionary)->bool:return r.runId==row.runId)
	value.saveError=error
	return value
