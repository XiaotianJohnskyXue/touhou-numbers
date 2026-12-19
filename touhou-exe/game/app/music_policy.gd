extends RefCounted
## Single music policy for navigation, battle and the music-room preview.
const TITLE := "bgm_title"
const STAGES := ["bgm_rumia", "bgm_cirno", "bgm_satori", "bgm_sakuya", "bgm_yakumo", "bgm_flandre"]
const MENU_ROUTES := ["title", "difficulty", "practice", "spell_practice", "score", "music_room"]

static func menu_track(route: String) -> String:
	return TITLE if route in MENU_ROUTES else ""

static func battle_track(run: Dictionary) -> String:
	if run.get("campaign", "main") == "extra":
		return TITLE if int(run.get("stage", 0)) == 0 else STAGES[-1]
	return STAGES[clampi(int(run.get("stage", 0)), 0, STAGES.size() - 1)]

static func valid_track(id: String) -> bool:
	return id == TITLE or id in STAGES
