extends VBoxContainer
## Local records are injected by Main; this view never reads or writes saves.
signal navigation_requested(route:String,options:Dictionary)
const GOLD=Color("efd09c")
const INK=Color("e8e4df")
const MUTED=Color("aab9bd")
var menu_buttons:Array[Button]=[]
var _records:Array=[]
var _high_scores:Dictionary={}
var _list:VBoxContainer
var _summary:Label
var _campaign:="main"
func configure(records:Array,error:String="",high_scores:Dictionary={})->void:
	name="LocalScoreRecords";_records=records.duplicate(true);_high_scores=high_scores.duplicate(true)
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",18)
	add_child(_label("SCORE  /  本机成绩",58,GOLD))
	add_child(_label("展示最近 1000 局正式成绩；各难度最高分长期保留。练习不计入。",23,MUTED))
	if not error.is_empty():add_child(_label("成绩读取未完成："+error,23,Color("f1aa8c")))
	var tabs:=HBoxContainer.new();tabs.add_theme_constant_override("separation",16);add_child(tabs)
	for campaign:String in ["main","extra"]:
		var button:=Button.new();button.text="正篇" if campaign=="main" else "EXTRA"
		button.custom_minimum_size=Vector2(220,52);button.add_theme_font_size_override("font_size",26)
		button.pressed.connect(func()->void:_campaign=campaign;_fill());tabs.add_child(button);menu_buttons.append(button)
	_summary=_label("",27,GOLD);add_child(_summary)
	var header:=_row(["难度 / 结果","总分","完成度","时间"],true);add_child(header)
	var scroll:=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.custom_minimum_size.y=360;add_child(scroll)
	_list=VBoxContainer.new();_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_list.add_theme_constant_override("separation",10);scroll.add_child(_list)
	_fill()
func _fill()->void:
	for child:Node in _list.get_children():_list.remove_child(child);child.queue_free()
	var rows:Array=_records.filter(func(row:Dictionary)->bool:return str(row.get("campaign","main"))==_campaign)
	rows.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return int(a.get("score",0))>int(b.get("score",0)))
	var best:int=int(rows[0].get("score",0)) if not rows.is_empty() else -1
	for record:Dictionary in _high_scores.values():
		if str(record.get("campaign","main"))==_campaign:best=maxi(best,int(record.get("score",0)))
	_summary.text="近期 %d 次旅程    /    本篇历来最高分  %s"%[rows.size(),_number(best) if best>=0 else "—"]
	if rows.is_empty():_list.add_child(_label("还没有正式成绩。一次旅程结束后会自动保存在本机。",27,MUTED));return
	for record:Dictionary in rows:
		var outcome:String=str({"clear":"完成","won":"完成","completed":"完成","lost":"失败","defeat":"失败","draw":"未完成","abandoned":"中止","restart":"重开","restarted":"重开"}.get(str(record.get("outcome","")),record.get("outcome","")))
		var difficulty:String="EXTRA" if _campaign=="extra" else str(record.get("difficulty","")).to_upper()
		var date:String=str(record.get("endedAt","")).replace("T"," ").replace("Z","")
		var fields:Array=[difficulty+"  ·  "+outcome,_number(int(record.get("score",0))),"%.1f%%  ·  %d / %d"%[float(record.get("percent",0)),int(record.get("cleared",0)),int(record.get("total",0))],date]
		_list.add_child(_row(fields,false))
func _row(fields:Array,header:bool)->Control:
	var panel:=PanelContainer.new();var style:=StyleBoxFlat.new();style.bg_color=Color(.13,.12,.18,.88) if not header else Color(.25,.17,.17,.82)
	style.content_margin_left=20;style.content_margin_right=20;style.content_margin_top=17;style.content_margin_bottom=17;panel.add_theme_stylebox_override("panel",style)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",20);panel.add_child(row)
	for index:int in fields.size():
		var label:=_label(str(fields[index]),25 if header else 27,GOLD if header else INK)
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;label.size_flags_stretch_ratio=[1.0,.9,1.0,1.2][index]
		label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;row.add_child(label)
	return panel
func _label(text:String,points:int,color:Color)->Label:
	var label:=Label.new();label.text=text;label.add_theme_font_size_override("font_size",points);label.add_theme_color_override("font_color",color);return label
func _number(value:int)->String:
	var text:=str(value);var result:=""
	for index:int in text.length():
		if index>0 and (text.length()-index)%3==0:result+=","
		result+=text[index]
	return result
