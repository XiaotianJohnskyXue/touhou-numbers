extends RefCounted
## Presentation only: no clocks, private state, RNG or rule changes.
## A supporting character stays composed while the named caster performs.
const MAIN_CASTERS := {
	"rumia-s1":["rumia"], "wriggle-s1":["wriggle"], "rumia-s3":["rumia","wriggle"],
	"cirno-s1":["cirno"], "utsuho-s1":["utsuho"], "cirno-s3":["cirno","utsuho"],
	"satori-s1":["satori"], "satori-s2":["koishi"],
	"sakuya-s1":["sakuya"], "sakuya-s2":["eirin"],
	"sakuya-s3":["sakuya","eirin"], "sakuya-s4":["sakuya","eirin"],
	"yakumo-s1":["yukari"], "yakumo-s3":["chen","ran","yukari"], "yakumo-s4":["yukari"], "yakumo-agent":["yukari"],
	"mokou-phoenix":["mokou"], "mokou-honest":["mokou"], "mokou-volcano":["mokou"], "flandre-mokou-tobe":["flandre","mokou"], "flandre-mokou-sisyphus":["flandre","mokou"],
	"flandre-s1":["flandre"], "flandre-alone":["flandre"], "flandre-maze":["flandre"]
}
const EXPRESSIONS := {
	"alice":["neutral","confident","surprised","defeated","happy"],
	"yuyuko":["neutral","confident","surprised","defeated","happy"],
	"komachi":["neutral","confident","surprised","defeated","happy"],
	"mokou":["neutral","confident","surprised","defeated","happy"],
	"reimu":["neutral","confident","surprised","defeated","happy"],
	"rumia":["neutral","confident","surprised","defeated","happy"],
	"cirno":["neutral","confident","surprised","defeated","happy"],
	"utsuho":["neutral","confident","surprised","defeated","happy"],
	"satori":["neutral","confident","surprised","defeated","happy"],
	"koishi":["neutral","confident","surprised","defeated","happy"],
	"sakuya":["neutral","confident","surprised","defeated","happy"],
	"eirin":["neutral","confident","surprised","defeated","happy"],
	"chen":["neutral","confident","surprised","defeated","happy"],
	"ran":["neutral","confident","surprised","defeated","happy"],
	"yukari":["neutral","confident","surprised","defeated","happy"],
	"flandre":["neutral","confident","surprised","defeated","happy"],
	"marisa":["neutral","confident","surprised","defeated","happy"],
	"nitori":["neutral","confident","surprised","defeated","happy"],
	"robot_reimu":["neutral","confident","surprised","defeated","happy"],
	"wriggle":["neutral","confident","surprised","defeated","happy"]
}

static func family(unit:Dictionary, snapshot:Dictionary) -> String:
	var character := str(unit.get("character",unit.get("id","")))
	if character == "reimu_true": return "reimu"
	if character == "reimu_robot": character = "robot_reimu"
	# All main battles precede the explicit Flandre reveal. A malformed/public
	# appearance hint must never leak a mechanical face into those battles.
	if snapshot.get("run",{}).get("campaign","main") == "main" and character == "robot_reimu": return "reimu"
	return character

static func asset_id(snapshot:Dictionary, unit:Dictionary, player:bool) -> String:
	var character := family(unit,snapshot)
	if character=="doll":return "prop_doll_"+str(clampi(int(snapshot.get("spell",{}).get("dollDamage",{}).get("level",0)),0,4))
	var expression := "neutral"
	var is_spell := str(snapshot.get("spell",{}).get("kind","")) == "spell"
	var run:Dictionary = snapshot.get("run",{})
	if is_spell:
		if player or str(run.get("campaign","main")) == "extra": expression = "confident"
		elif character in MAIN_CASTERS.get(str(run.get("phaseId","")),[]): expression = "confident"
	return "portrait_"+character+"_"+expression

static func neutral_for(asset:String) -> String:
	for character:String in EXPRESSIONS:
		if asset.begins_with("portrait_"+character+"_"): return "portrait_"+character+"_neutral"
	return ""
