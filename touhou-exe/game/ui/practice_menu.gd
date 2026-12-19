extends Control
## Text-only selection stages; the caller owns navigation and battle state.
signal navigation_requested(route:String,options:Dictionary)
signal menu_changed(buttons:Array[Button])
signal choice_changed(difficulty:String,stage:int)
const ITEM=preload("res://ui/title_menu_item.gd")
const CONTENT=preload("res://core/tn_p23_content.gd")
const CHAPTERS=["光明与黑暗","冰冻与烈火","记忆与意识","刹那与永恒","境界与式神","生存与毁灭"]
const RANKS=["easy","normal","hard","lunatic"]
var menu_buttons:Array[Button]=[]
var step:="rank"
var spell_mode:=false
var difficulty:="normal"
var stage_index:=0
var _resolver:Callable
var _reduced:=false
var _heading:Label
var _subtitle:Label
var _breadcrumb:Label
var _art:TextureRect
var _menu:VBoxContainer
var _back:Button
func configure(mode:bool,rank:String,stage:int,resolver:Callable,reduced:bool)->void:
	name="PracticeComposition";spell_mode=mode;difficulty=rank;stage_index=clampi(stage,0,5);_resolver=resolver;_reduced=reduced
	size_flags_vertical=Control.SIZE_EXPAND_FILL;mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout);_build()
func _build()->void:
	for child:Node in get_children():remove_child(child);child.queue_free()
	menu_buttons.clear()
	_heading=_label("符卡练习" if spell_mode else "关卡练习",70,Color("71382e"));add_child(_heading)
	if _resolver.is_valid():
		var font:Variant=_resolver.call("font_chapter")
		if font is Font:_heading.add_theme_font_override("font",font)
	_subtitle=_label("S P E L L   P R A C T I C E" if spell_mode else "P R A C T I C E   S T A R T",22,Color("845c4a"));add_child(_subtitle)
	_breadcrumb=_label({"rank":"选择难度","stage":"选择关卡","spell":"选择符卡"}[step]+("  ·  "+difficulty.to_upper() if step!="rank" else "")+("  ·  "+CHAPTERS[stage_index] if step=="spell" else ""),28,Color("71382e"));add_child(_breadcrumb)
	_art=TextureRect.new();_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;_art.mouse_filter=Control.MOUSE_FILTER_IGNORE;_art.modulate=Color(1,1,1,.23);add_child(_art);move_child(_art,0)
	if _resolver.is_valid():_art.texture=_resolver.call("portrait_"+["rumia","cirno","satori","sakuya","yukari","flandre"][stage_index]+"_confident") as Texture2D
	_menu=VBoxContainer.new();_menu.name="PracticeTextChoices";_menu.add_theme_constant_override("separation",7);add_child(_menu)
	match step:
		"rank":
			for rank:String in RANKS:
				var button:Button=_item(_menu,rank.to_upper(),{"easy":"初探异变","normal":"寻常的退治","hard":"进退有数","lunatic":"常识之外"}[rank],func()->void:difficulty=rank;step="stage";choice_changed.emit(difficulty,stage_index);_build())
				button.name="PracticeRank_"+rank;button.set("detail_column",310)
		"stage":
			for index:int in CONTENT.ENCOUNTERS.size():
				var button:Button=_item(_menu,"%02d"%[index+1],CHAPTERS[index],func()->void:stage_index=index;choice_changed.emit(difficulty,stage_index);_choose_stage())
				button.name="PracticeStage_"+str(index);button.set_meta("stageIndex",index)
		"spell":
			var number:=0
			for index:int in CONTENT.ENCOUNTERS[stage_index].spells.size():
				var phase:Dictionary=CONTENT.ENCOUNTERS[stage_index].spells[index]
				if phase.get("kind")!="spell":continue
				number+=1
				var button:Button=_item(_menu,"%02d"%number,str(phase.name),func()->void:_start(index))
				button.name="PracticeSpell_"+str(index);button.set_meta("phaseIndex",index)
	_back=_item(self,"Back",{"rank":"返回标题","stage":"返回难度","spell":"返回关卡"}[step],go_back);_back.set("detail_column",170)
	menu_changed.emit(menu_buttons)
	_layout();_focus.call_deferred()
func _choose_stage()->void:
	if spell_mode:step="spell";_build()
	else:_start(0)
func _start(index:int)->void:
	navigation_requested.emit("battle",{"intent":"new_practice","enemyId":CONTENT.ENCOUNTERS[stage_index].id,"spellIndex":index,"practiceMode":"spell" if spell_mode else "stage","difficulty":difficulty})
func go_back()->void:
	if step=="rank":navigation_requested.emit("title",{});return
	step="stage" if step=="spell" else "rank";_build()
func _focus()->void:
	var index:int=RANKS.find(difficulty) if step=="rank" else stage_index if step=="stage" else 0
	if not menu_buttons.is_empty() and is_inside_tree():menu_buttons[clampi(index,0,menu_buttons.size()-1)].grab_focus()
func _item(parent:Control,english:String,chinese:String,callback:Callable)->Button:
	var item=ITEM.new();item.configure(english,chinese,_reduced);item.detail_column=120
	item.custom_minimum_size=Vector2(980,60);item.pressed.connect(callback);parent.add_child(item);menu_buttons.append(item);return item
func _label(value:String,points:int,color:Color)->Label:
	var label:=Label.new();label.text=value;label.add_theme_font_size_override("font_size",points);label.add_theme_color_override("font_color",color);label.mouse_filter=Control.MOUSE_FILTER_IGNORE;return label
func _layout()->void:
	if not is_instance_valid(_menu):return
	_heading.position=Vector2(size.x*.055,size.y*.025);_subtitle.position=Vector2(size.x*.06,size.y*.15)
	_breadcrumb.position=Vector2(size.x*.32,size.y*.21)
	_art.position=Vector2(size.x*.02,size.y*.22);_art.size=Vector2(size.x*.36,size.y*.76)
	_menu.position=Vector2(size.x*.32,size.y*.28);_menu.size=Vector2(size.x*.66,menu_buttons.size()*67)
	_back.position=Vector2(size.x*.63,size.y*.89);_back.size=Vector2(580,65)
