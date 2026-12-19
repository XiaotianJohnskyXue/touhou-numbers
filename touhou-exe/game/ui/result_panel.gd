extends HBoxContainer
## A terminal public snapshot is the only source of result facts.
signal navigation_requested(route: String, options: Dictionary)
signal copy_requested

const GOLD := Color("ddc18b")
const INK := Color("f1e8d9")
const MUTED := Color("b1a99e")
const STAGE_NAMES := ["光明与黑暗", "冰冻与烈火", "记忆与意识", "刹那与永恒", "境界与式神", "生存与毁灭"]
var result_summary: Dictionary = {}
var menu_buttons: Array[Button] = []

static func summarize(snapshot: Dictionary) -> Dictionary:
	var run: Dictionary = snapshot.get("run",{})
	var phase := str(run.get("phase",""))
	var practice: bool = bool(run.get("practice",false))
	# The final authored phase ID survives phase reordering. A practice win,
	# intermediate terminal or incomplete snapshot is never a campaign clear.
	var extra: bool = str(run.get("campaign", "main")) == "extra"
	var extra_clear: bool = extra and phase == "won" and not practice and int(run.get("stage",-1)) == 1 and int(run.get("spellIndex",-1)) == 17
	var full_clear: bool = not extra and phase == "won" and not practice and int(run.get("stage",-1)) == 5 and str(run.get("phaseId","")) == "flandre-mokou-sisyphus"
	var title: String = "Extra · 完成" if extra_clear else "正篇 · 完成" if full_clear else {"won":"试炼 · 完成" if practice else "本场 · 完成","lost":"旅途 · 暂歇","draw":"数式 · 未决"}.get(phase,"本场记录")
	return {"fullClear":full_clear,"extra":extra,"extraClear":extra_clear,"practice":practice,"phase":phase,"title":title,
		"stage":int(run.get("stage",-1)),"phaseIndex":int(run.get("spellIndex",-1)),
		"score":snapshot.get("score",{}).duplicate(true),
		"practiceMode":str(run.get("practiceMode","spell")),"difficulty":"EXTRA" if extra else str(run.get("difficulty","")).to_upper(),"lives":int(run.get("lives",0)),"bombs":int(run.get("bombs",0))}

func configure(snapshot: Dictionary, resolver: Callable, options:Dictionary={}) -> void:
	name = "ResultComposition"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",52)
	result_summary = summarize(snapshot)
	var portrait_space := VBoxContainer.new()
	portrait_space.name = "ResultPortraitColumn"
	portrait_space.custom_minimum_size.x = 430
	portrait_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_space.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(portrait_space)
	var portrait := TextureRect.new()
	portrait.name = "ResultReimu"
	portrait.custom_minimum_size = Vector2(330,610)
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if resolver.is_valid():
		var resource: Variant = resolver.call("portrait_marisa_neutral" if result_summary.extra else "portrait_reimu_neutral")
		portrait.texture = resource as Texture2D if resource is Texture2D else null
	portrait_space.add_child(portrait)
	var caption := _label("误会解开，举杯相迎。" if result_summary.extraClear else "数式的旅途，仍在继续。" if result_summary.fullClear else "这次的数式，留在记录里。",25,GOLD)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_space.add_child(caption)
	var plate := PanelContainer.new()
	plate.name = "ResultPlate"
	plate.custom_minimum_size.x = 1040
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.065,0.048,0.065,0.93)
	style.border_color = Color("ad9065")
	style.set_border_width_all(1)
	style.border_width_top = 3
	style.set_corner_radius_all(4)
	style.content_margin_left = 42
	style.content_margin_right = 42
	style.content_margin_top = 34
	style.content_margin_bottom = 34
	plate.add_theme_stylebox_override("panel",style)
	add_child(plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",18)
	plate.add_child(column)
	column.add_child(_label("东方凑十录  /  旅途记录",22,MUTED))
	var title := _label(result_summary.title,60,GOLD)
	title.name = "ResultTitle"
	column.add_child(title)
	var progress := _label("三人协作退治完成 · 13符 / 24阶段" if result_summary.extraClear else "六关退治完成" if result_summary.fullClear else "第 %d 关 · 阶段 %d%s" % [result_summary.stage + 1,result_summary.phaseIndex + 1," · 自由试炼" if result_summary.practice else ""],28,INK)
	var record:Dictionary=options.get("resultRecord",{})
	if not result_summary.practice and not record.is_empty():
		progress.text="本轮完成度  %.1f%%  ·  %d / %d 阶段"%[float(record.get("percent",0)),int(record.get("cleared",0)),int(record.get("total",0))]
	progress.name = "ResultProgress"
	column.add_child(progress)
	if result_summary.fullClear:
		var route := HBoxContainer.new()
		route.name = "ResultStageSeals"
		route.add_theme_constant_override("separation",10)
		column.add_child(route)
		for index: int in STAGE_NAMES.size():
			var seal := Label.new()
			seal.name = "StageSeal" + str(index + 1)
			seal.text = "%02d\n%s\n%s" % [index + 1,STAGE_NAMES[index].get_slice("与", 0) + "与",STAGE_NAMES[index].get_slice("与", 1)]
			seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			seal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			seal.custom_minimum_size.y = 108
			seal.add_theme_font_size_override("font_size",21)
			seal.add_theme_color_override("font_color",Color("e4b5a2"))
			var stamp := StyleBoxFlat.new()
			stamp.bg_color = Color(0.35,0.12,0.15,0.35)
			stamp.border_color = Color("88504c")
			stamp.set_border_width_all(1)
			stamp.content_margin_top = 8
			seal.add_theme_stylebox_override("normal",stamp)
			route.add_child(seal)
	var stats := _label("%s    /    生命 %d    /    BOMB %d" % [result_summary.difficulty,result_summary.lives,result_summary.bombs],30,INK)
	stats.name = "ResultResources"
	column.add_child(stats)
	var scoring: Dictionary = result_summary.score
	var tally: Dictionary = scoring.get("stats",{})
	var score_text := "本轮总分  %09d\n符卡获取 %d  /  获取失败 %d  /  时间通过 %d" % [int(scoring.get("total",0)), int(tally.get("captured",0)), int(tally.get("failed",0)), int(tally.get("timeClears",0))]
	if not result_summary.practice:
		var best:int=int(record.get("bestScore",record.get("score",scoring.get("total",0))))
		for saved:Dictionary in options.get("records",[]):
			if saved.get("campaign","main")==snapshot.get("run",{}).get("campaign","main") and str(saved.get("difficulty","")).to_lower()==str(snapshot.get("run",{}).get("difficulty","")).to_lower():best=maxi(best,int(saved.get("score",0)))
		score_text+="\n同难度最高分  %09d%s"%[best,"  ·  NEW RECORD" if record.get("isBest",false) else ""]
	if scoring.get("legacyUnscored",false): score_text += "\n旧版已完成阶段未补计分；本次从升级时开始记录。"
	var score_label := _label(score_text,28,GOLD)
	score_label.name = "ResultScore"
	column.add_child(score_label)
	var message: String = "误会已解开，数字异变停止扩散。\n博丽神社的酒会，欢迎所有人。" if result_summary.extraClear else "正篇至此结束。\n可以查看本轮成绩，或回到标题。" if result_summary.fullClear else ("练习结果独立保存，不计入正篇通关。" if result_summary.practice else ("阶段时间已到。可以复制记录，回看这次数式的选择。" if result_summary.phase == "draw" else ("生命已经耗尽。可以复制记录复盘，或从本关重新练习。" if result_summary.phase == "lost" else "本场已结束，可以复制记录回看数式。")))
	if result_summary.extra and result_summary.phase == "lost":
		message = "生命已经耗尽。可以复制记录复盘，再次挑战 EXTRA。"
	if not result_summary.practice and not record.is_empty():
		if record.get("saved",false):message+="\n成绩已保存在本机。"
		elif not str(record.get("saveError","")).is_empty():message+="\n成绩尚未保存："+str(record.saveError)
	var note := _label(message,26,MUTED)
	note.name = "ResultContinuation"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation",16)
	column.add_child(buttons)
	var difficulty := str(snapshot.get("run",{}).get("difficulty","normal"))
	if result_summary.practice and not result_summary.extra:
		var encounter: String = ["extra_reimu","extra_robot"][clampi(result_summary.stage,0,1)] if result_summary.extra else ["rumia","cirno","satori","sakuya","yakumo","flandre"][clampi(result_summary.stage,0,5)]
		_add_button(buttons,"重试本关" if result_summary.practiceMode == "stage" else "重试本符",func() -> void: navigation_requested.emit("battle",{"intent":"new_extra_practice" if result_summary.extra else "new_practice","enemyId":encounter,"spellIndex":0 if result_summary.practiceMode == "stage" else result_summary.phaseIndex,"practiceMode":result_summary.practiceMode,"difficulty":difficulty}))
	elif not result_summary.extra:
		_add_button(buttons,"再次出发",func() -> void: navigation_requested.emit("battle",{"intent":"new_extra" if result_summary.extra else "new_run","difficulty":difficulty}))
	var spell_selection: bool = result_summary.practice and result_summary.practiceMode == "spell"
	var selection_route: String = ("extra_spell_practice" if result_summary.extra else "spell_practice") if spell_selection else ("extra_practice" if result_summary.extra else "practice")
	if not result_summary.extra:
		_add_button(buttons,"选择符卡" if spell_selection else "选择练习",func() -> void: navigation_requested.emit(selection_route,{}))
	if not result_summary.practice:_add_button(buttons,"本机成绩",func()->void:navigation_requested.emit("score",{}))
	_add_button(buttons,"复制战斗记录",func() -> void: copy_requested.emit())

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	return label

func _add_button(parent: Control, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 62
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",24)
	button.pressed.connect(callback)
	parent.add_child(button)
	menu_buttons.append(button)
