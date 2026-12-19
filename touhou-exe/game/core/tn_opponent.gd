class_name TnOpponent
extends RefCounted
## TN-0.22.0 opponent.js port. Forecasts are deterministic and never sample RNG.
## Dictionary field spelling and candidate iteration order match the frozen JS.

const M = preload("tn_math.gd")
const S = preload("tn_mechanics.gd")
const R = preload("tn_p09_content.gd")
const VERSION: String = "opponent-0.22.0"
const CONFIG: Dictionary = {
	"easy": {"rounds": 0, "beam": 1, "rootBeam": 99, "nodes": 0},
	"normal": {"rootBeam": 6, "mode": "actor-progress-and-basic-player-reply"},
	"hard": {"rootBeam": 8, "mode": "legal-bidirectional-and-bomb-defense"},
	"lunatic": {"rootBeam": 8, "beam": 2, "mode": "bomb-defense-and-next-full-round"},
}
const TIMED_CONFIG: Dictionary = {
	"easy": {"rootBeam": 1, "replyDepth": 0},
	"normal": {"rootBeam": 2, "replyDepth": 1, "replyPerCategory":5},
	"hard": {"rootBeam": 3, "replyDepth": 1, "replyPerCategory":5, "basicDefenseFloor": true},
	"lunatic": {"rootBeam": 3, "replyDepth": 2, "replyPerCategory":5, "beam": 1, "basicDefenseFloor": true, "nextWindow": "ordinary-player-progress"},
	"maxForecastActivations": 16,
}
const UTILITY: Dictionary = {"heart": 180, "phaseClear": 120, "draw": 60, "fatal": 50000, "playerSeal": 8, "heuristicBound": 110}
const OPS: Array = ["add", "sub", "mul", "div"]
const ASCII_COLLATION: String = " _-,;:!?.'\"()[]{}@*/\\&#%`^+<=>|~$0123456789aAbBcCdDeEfFgGhHiIjJkKlLmMnNoOpPqQrRsStTuUvVwWxXyYzZ"
static var _distance_cache: Dictionary = {}
static var _choice_cache: Dictionary = {}
static var _reverse_operand_cache: Dictionary = {}

static func _json(value: Variant) -> String:
	# JSON.stringify defaults to sorting dictionary keys in Godot; JS preserves insertion.
	return JSON.stringify(value, "", false)

static func _number(value: Variant) -> float:
	# JavaScript Number(null) is 0; deep scores are null outside the tied best rows.
	return 0.0 if value == null else float(value)

static func _locale_less(left: String, right: String) -> bool:
	# Frozen IDs/actions use ASCII. Match JS localeCompare's punctuation ordering;
	# lexical '<' reverses the BOMB-object versus null tie in reply preparation.
	for i in range(mini(left.length(), right.length())):
		if left[i] == right[i]:
			continue
		var a: int = ASCII_COLLATION.find(left[i])
		var b: int = ASCII_COLLATION.find(right[i])
		if a < 0 or b < 0:
			return left.unicode_at(i) < right.unicode_at(i)
		return a < b
	return left.length() < right.length()

static func _all_sealed(unit: Dictionary) -> bool:
	for hand in unit.hands:
		if not hand.sealed:
			return false
	return true

static func _unit(board: Dictionary, owner: String, id: String) -> Variant:
	for unit in board[owner + "Units"]:
		if unit.id == id:
			return unit
	return null

static func _unit_index(board: Dictionary, id: String) -> int:
	for i in range(board.enemyUnits.size()):
		if board.enemyUnits[i].id == id:
			return i
	return -1

static func _source(sources: Array, id: String) -> Variant:
	for source in sources:
		if source.id == id:
			return source
	return null

static func _sum(values: Array) -> float:
	var n: float = 0.0
	for value in values:
		n += float(value)
	return n

static func _min(values: Array, fallback: float = INF) -> float:
	var n: float = fallback
	for value in values:
		n = minf(n, float(value))
	return n

static func _max(values: Array, fallback: float = -INF) -> float:
	var n: float = fallback
	for value in values:
		n = maxf(n, float(value))
	return n

static func _fields(rows: Array, field: String) -> Array:
	var out: Array = []
	for row in rows:
		out.append(row[field])
	return out

static func _bounded_set(cache: Dictionary, cache_key: String, value: Variant, limit: int) -> Variant:
	if cache.size() >= limit:
		cache.erase(cache.keys()[0])
	cache[cache_key] = value
	return value

static func board_only(board: Dictionary) -> Dictionary:
	var out: Dictionary = {"playerUnits": board.playerUnits, "enemyUnits": board.enemyUnits, "mechanics": board.get("mechanics", []), "round": board.round, "playerOperations": board.get("playerOperations", 0), "spellState": board.get("spellState", {})}
	if board.has("extraRules"): out.extraRules = board.extraRules
	return out

static func _cooling(unit: Dictionary) -> bool:
	return unit.get("resetAtRound") is int or unit.get("resetAtRound") is float and is_equal_approx(float(unit.resetAtRound), floorf(float(unit.resetAtRound)))

static func _ready_threat(board: Dictionary) -> bool:
	for unit in board.enemyUnits:
		if not _cooling(unit) and not unit.hands.is_empty() and _all_sealed(unit):
			return true
	return false

static func board_key(board: Dictionary) -> String:
	var side_keys: Array = []
	for side in ["playerUnits", "enemyUnits"]:
		var unit_keys: Array = []
		for unit in board[side]:
			var hand_keys: Array = []
			for hand in unit.hands:
				hand_keys.append(str(hand.id) + "=" + str(hand.value) + ">" + str(M.goal_of(unit, hand)) + ("s" if hand.sealed else ""))
			unit_keys.append(str(unit.id) + ":" + str(unit.get("goal", "undefined")) + ":reset=" + ("null" if unit.get("resetAtRound") == null else str(unit.resetAtRound)) + ":" + ",".join(hand_keys))
		side_keys.append("/".join(unit_keys))
	return (_json(board.extraRules) if board.has("extraRules") else "") + ",".join(board.get("mechanics", [])) + "@" + str(board.round) + ":operations=" + str(board.get("playerOperations", 0)) + ":spell=" + _json(board.get("spellState", {})) + "|" + "|".join(side_keys)

static func distances(goal: int, values: Array, include_public_one: bool = true) -> Array:
	var sources: Array = [1] if include_public_one else []
	for value in values:
		if not sources.has(value):
			sources.append(value)
	sources.sort()
	var source_keys: Array = []
	for source in sources:
		source_keys.append(str(source))
	var cache_key: String = str(goal) + "|" + ",".join(source_keys)
	if _distance_cache.has(cache_key):
		return _distance_cache[cache_key]
	# Arithmetic edges depend only on the borrowed operand, not the board or
	# target. Reuse exact per-operand reverse edges instead of rebuilding the
	# entire 100-value graph for every simulated source set.
	var reverse_parts: Array=[]
	for x in sources:
		if not _reverse_operand_cache.has(x):
			var reverse: Array=[]
			for unused in range(R.MODULUS): reverse.append([])
			for y in range(R.MODULUS):
				for op in OPS:
					var z: Variant=M.op_result(op,y,x)
					if M.valid_result(y,z) and not reverse[int(z)].has(y): reverse[int(z)].append(y)
			_reverse_operand_cache[x]=reverse
		reverse_parts.append(_reverse_operand_cache[x])
	var distance: Array = []
	distance.resize(R.MODULUS)
	distance.fill(99)
	var queue: Array = [goal]
	distance[goal] = 0
	var i: int = 0
	while i < queue.size():
		for reverse in reverse_parts:
			for y in reverse[queue[i]]:
				if distance[y] == 99:
					distance[y] = distance[queue[i]] + 1
					queue.append(y)
		i += 1
	_bounded_set(_distance_cache, cache_key, distance, 8192)
	return distance

static func work(board: Dictionary, owner: String) -> Array:
	var out: Array = []
	for unit in board[owner + "Units"]:
		var sources: Array = _fields(M.source_list(board, owner, [], unit.id), "value")
		var total: int = 0
		var per_goal: Dictionary={}
		for hand in unit.hands:
			if not hand.sealed:
				var goal: int=M.goal_of(unit,hand)
				if not per_goal.has(goal):per_goal[goal]=distances(goal,sources,false)
				total += per_goal[goal][int(hand.value)]
		out.append(total)
	return out

static func _active_work(board: Dictionary) -> Array:
	var all: Array = work(board, "enemy")
	var out: Array = []
	for i in range(all.size()):
		if not _cooling(board.enemyUnits[i]):
			out.append(all[i])
	return out

static func evaluate(board: Dictionary) -> float:
	if M.is_complete(board, "player"):
		return -10000.0
	if _ready_threat(board):
		return 10000.0
	var p: float = _sum(work(board, "player"))
	var e: Array = _active_work(board)
	var nearest: float = _min(e) if not e.is_empty() else 31.0
	var mean: float = _sum(e) / e.size() if not e.is_empty() else 31.0
	return 0.5 * p - 8.0 * nearest - mean

static func player_evaluate(board: Dictionary) -> float:
	if M.is_complete(board, "player"):
		return 10000.0
	if _ready_threat(board):
		return -10000.0
	var p: float = _sum(work(board, "player"))
	var e: Array = _active_work(board)
	var nearest: float = _min(e) if not e.is_empty() else 31.0
	var mean: float = _sum(e) / e.size() if not e.is_empty() else 31.0
	return -8.0 * p + 0.5 * nearest + 0.1 * mean

static func _candidates(board: Dictionary, owner: String, unit_id: Variant = null, include_pass: bool = false) -> Array:
	var seen: Dictionary = {}
	var out: Array = []
	for action in M.legal_operations(board, owner, unit_id):
		var target: Dictionary = M.find_hand(board, action.target)
		var source: Dictionary = _source(M.source_list(board, owner, [], target.unit.id), action.source)
		var value: Variant = M.action_value(board,owner,action.op,target.hand.value,source.value,source.id)
		var result_key: String = str(action.target) + ":" + str(value)
		if seen.has(result_key):
			continue
		seen[result_key] = true
		var next: Dictionary = M.apply_operation(board, action, owner)
		out.append({"action": action, "board": next, "value": evaluate(next)})
	if include_pass:
		out.append({"action": null, "board": board, "value": evaluate(board)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.value != b.value:
			return a.value > b.value if owner == "enemy" else a.value < b.value
		return _locale_less(_json(a.action), _json(b.action)))
	return out

static func _easy_choose(input: Dictionary, unit_id: String) -> Variant:
	var board: Dictionary = board_only(input)
	var unit: Variant = _unit(board, "enemy", unit_id)
	if unit == null or _cooling(unit) or _all_sealed(unit):
		return null
	var cache_key: String = "easy|" + unit_id + "|" + board_key(board)
	if _choice_cache.has(cache_key):
		return _choice_cache[cache_key].duplicate()
	var options: Array = _candidates(board, "enemy", unit_id)
	if options.is_empty():
		return null
	var sources: Array = _fields(M.source_list(board, "enemy", [], unit.id), "value")
	for option in options:
		var next_unit: Dictionary = _unit(option.board, "enemy", unit_id)
		var score: int = 0
		for hand in next_unit.hands:
			if not hand.sealed:
				score -= distances(M.goal_of(next_unit, hand), sources, false)[int(hand.value)]
		option.easyScore = score
	options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.easyScore != b.easyScore:
			return a.easyScore > b.easyScore
		return _locale_less(_json(a.action), _json(b.action)))
	_bounded_set(_choice_cache, cache_key, options[0].action, 16000)
	return options[0].action.duplicate()

static func _context_of(board: Dictionary, context: Dictionary = {}) -> Dictionary:
	var phase: Dictionary = context.get("phase", {})
	var mechanics: Array = ["none"] if phase.get("kind") == "nonspell" else phase.get("mechanics", board.get("mechanics", []))
	var ready_special: int = 1
	if context.has("timing") and context.timing.nowMs < context.timing.playerReadyAtMs:
		ready_special = 0
	var starts: Array = []
	for unit in board.enemyUnits:
		starts.append(_fields(unit.hands, "value"))
	return {"playerOperations": board.get("playerOperations", context.get("playerOperations", 0)), "lives": context.get("lives", 3), "bombs": context.get("bombs", 3), "maxBombs": context.get("maxBombs", 3), "specialLeft": context.get("specialLeft", ready_special), "openingGrace": context.get("openingGrace", 0), "unitIndex": context.get("unitIndex"), "stepIndex": context.get("stepIndex", 0), "stepsThisResponse": context.get("stepsThisResponse"), "turnLimit": context.get("turnLimit", 60), "enemyStarts": M.copy(context.get("enemyStarts", starts)), "lastOp": context.get("lastOp"), "destroyedSources": context.get("destroyedSources", []).duplicate(), "phase": {"kind": phase.get("kind", "spell"), "mechanics": mechanics.duplicate(), "darkStart": phase.get("darkStart", 2), "darkCycle": phase.get("darkCycle", 2), "freezeCycle": M.copy(phase.get("freezeCycle", [["mul"], ["div"]])), "timeEvery": phase.get("timeEvery", 3)}}

static func decision_key(board: Dictionary, unit_id: String, difficulty: String, context: Dictionary) -> String:
	return "v22|" + difficulty + "|" + unit_id + "|" + board_key(board) + "|" + _json(_context_of(board, context))

static func _initial_simulation(board: Dictionary, context: Dictionary) -> Dictionary:
	var normalized: Dictionary = _context_of(board, context)
	var visible_board: Dictionary = M.copy(board_only(board))
	visible_board.playerOperations = normalized.playerOperations
	return {"board": visible_board, "context": normalized, "lives": normalized.lives, "bombs": normalized.bombs, "specialLeft": normalized.specialLeft, "damage": 0, "lastOp": normalized.lastOp, "destroyedSources": normalized.destroyedSources.duplicate(), "phaseCleared": false, "drawn": false, "events": []}

static func _clone_simulation(state: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate()
	next.board = M.copy(state.board)
	next.destroyedSources = state.destroyedSources.duplicate()
	next.events = state.events.duplicate()
	return next

static func _fire_completed(state: Dictionary) -> Dictionary:
	if state.phaseCleared or state.lives <= 0:
		return state
	for unit in state.board.enemyUnits:
		if _cooling(unit) or not _all_sealed(unit):
			continue
		unit.resetAtRound = state.board.round + 1
		state.lives -= 1
		state.damage += 1
		if state.lives > 0:
			state.bombs = state.context.maxBombs
		state.events.append({"kind": "lifeLost", "unitId": unit.id, "round": state.board.round, "lives": state.lives, "bombs": state.bombs})
		if state.lives <= 0:
			break
	return state

static func _apply_enemy(state: Dictionary, action: Dictionary) -> Dictionary:
	var next: Dictionary = state.duplicate()
	next.board = M.apply_operation(state.board, action, "enemy")
	next.destroyedSources=state.destroyedSources.duplicate()
	next.events=state.events.duplicate()
	var entry: Dictionary = M.find_hand(next.board, action.target)
	next.events.append({"kind": "enemyOperate", "unitId": entry.unit.id, "round": next.board.round, "action": action})
	return _fire_completed(next)

static func _allowance(state: Dictionary, unit: Dictionary) -> int:
	return 2 if state.board.mechanics.has("sakuyaDouble") and unit.character == "sakuya" and int(state.board.round) % 2 == 0 else 1

static func _next_player_turn(state: Dictionary) -> Dictionary:
	if state.lives <= 0 or state.phaseCleared or state.drawn:
		return state
	var next: Dictionary = _clone_simulation(state)
	if next.board.round >= next.context.turnLimit:
		next.drawn = true
		next.events.append({"kind": "draw", "round": next.board.round})
		next.events.append_array(S.repair_lamp(next.board))
	return next
	next.board.round += 1
	next.specialLeft = 1
	for index in range(next.board.enemyUnits.size()):
		var unit: Dictionary = next.board.enemyUnits[index]
		if _cooling(unit) and unit.resetAtRound <= next.board.round:
			var starts: Array = next.context.enemyStarts[index]
			for i in range(unit.hands.size()):
				var hand: Dictionary = unit.hands[i]
				hand.value = starts[i]
				hand.sealed = hand.value == M.goal_of(unit, hand)
			unit.resetAtRound = null
			var ids: Array = _fields(unit.hands, "id")
			next.destroyedSources = next.destroyedSources.filter(func(id: String) -> bool: return not ids.has(id))
			next.events.append({"kind": "unitReset", "unitId": unit.id, "round": next.board.round})
	next.events.append_array(S.repair_lamp(next.board))
	return next

static func _player_rules(state: Dictionary) -> Dictionary:
	var mechanics: Array = state.context.phase.mechanics
	var step: int = int(state.board.playerOperations) + 1
	var own: Array = []
	for unit in state.board.playerUnits:
		for hand in unit.hands:
			if not hand.sealed:
				own.append(hand)
	var blocked_ops: Dictionary = {}
	var blocked_targets: Dictionary = {}
	var blocked_sources: Dictionary = {}
	for id in state.destroyedSources:
		blocked_sources[id] = true
	var bonus: Array = []
	if mechanics.has("freeze"):
		for op in state.context.phase.freezeCycle[(step - 1) % state.context.phase.freezeCycle.size()]:
			blocked_ops[op] = true
	if mechanics.has("mind") and state.lastOp != null:
		blocked_ops[state.lastOp] = true
	if mechanics.has("eternity"):
		for unit in state.board.enemyUnits:
			if unit.character == "eirin":
				for hand in unit.hands:
					blocked_targets[hand.id] = true
	if mechanics.has("time") and step % int(state.context.phase.timeEvery) == 0 and own.size() > 1:
		var hand: Dictionary = own[(int(floorf(float(step) / float(state.context.phase.timeEvery))) - 1) % own.size()]
		blocked_targets[hand.id] = true
		blocked_sources[hand.id] = true
	if mechanics.has("boundary"):
		bonus.append({"id": "boundary", "value": [8, 16, 24][(step - 1) % 3], "owner": "public"})
	if not mechanics.has("destruction"):
		for id in state.destroyedSources:
			blocked_sources.erase(id)
	var shared: Dictionary = S.status(state.board, state.context.phase)
	for op in shared.get("blockedOps", []):
		blocked_ops[op] = true
	for id in shared.get("blockedTargets", []):
		blocked_targets[id] = true
	for id in shared.get("blockedSources", []):
		blocked_sources[id] = true
	for source in shared.get("bonusSources", []):
		if _source(bonus, source.id) == null:
			bonus.append(source)
	return {"blockedOps": blocked_ops, "blockedTargets": blocked_targets, "blockedSources": blocked_sources, "bonus": bonus}

static func _bomb_available(state: Dictionary) -> bool:
	if state.lives<=0 or state.phaseCleared or state.drawn or state.bombs<=0: return false
	for i in state.board.enemyUnits.size():
		var unit: Dictionary=state.board.enemyUnits[i]
		if _cooling(unit): return true
		for j in unit.hands.size():
			if unit.hands[j].sealed or unit.hands[j].value!=state.context.enemyStarts[i][j]: return true
	return false

static func _apply_bomb(state: Dictionary) -> Dictionary:
	assert(_bomb_available(state),"BOMB unavailable")
	var next: Dictionary=_clone_timed(state) if state.has("clock") else _clone_simulation(state)
	next.bombs-=1
	for i in next.board.enemyUnits.size():
		var unit: Dictionary=next.board.enemyUnits[i]
		for j in unit.hands.size():
			unit.hands[j].value=next.context.enemyStarts[i][j]
			unit.hands[j].sealed=false
		unit.resetAtRound=null
		if next.has("clock"): next.clock.enemyTimers[i].resetAtMs=null
	S.repair_lamp(next.board)
	next.events.append({"kind":"bomb","round":next.board.round,"bombs":next.bombs})
	return next

static func _has_plain_operation(state: Dictionary, rules: Dictionary, sources: Array, blocked: Dictionary) -> bool:
	for owner in ["player", "enemy"]:
		for unit in state.board[owner + "Units"]:
			for hand in unit.hands:
				if hand.sealed or rules.blockedTargets.has(hand.id):
					continue
				for source in sources:
					if source.owner == owner or source.owner == "public" and owner != "player":
						continue
					for op in OPS:
						if not blocked.has(op) and M.valid_result(hand.value, M.action_value(state.board,"player" if owner=="player" else "enemy",op,hand.value,source.value,source.id)):
							return true
	return false

static func _basic_player_moves(state: Dictionary, allow_reverse: bool = true, preserve_actions: bool = false) -> Array:
	if state.lives <= 0 or state.phaseCleared or state.drawn:
		return []
	var rules: Dictionary = _player_rules(state)
	var sources: Array = [{"id": "one", "value": 1, "owner": "public"}]
	for owner in ["player", "enemy"]:
		for unit in state.board[owner + "Units"]:
			for hand in unit.hands:
				if not hand.sealed:
					sources.append({"id": hand.id, "value": hand.value, "owner": owner})
	sources.append_array(rules.bonus)
	sources = sources.filter(func(source: Dictionary) -> bool: return not rules.blockedSources.has(source.id))
	var all: Array = []
	var seen: Dictionary = {}
	var blocked: Dictionary = rules.blockedOps
	if not blocked.is_empty() and not _has_plain_operation(state, rules, sources, blocked):
		blocked = {}
	for owner in ["player", "enemy"]:
		for unit in state.board[owner + "Units"]:
			for hand in unit.hands:
				if hand.sealed or rules.blockedTargets.has(hand.id):
					continue
				for source in sources:
					if source.owner == owner or source.owner == "public" and owner != "player":
						continue
					for op in OPS:
						if blocked.has(op):
							continue
						var value: Variant = M.action_value(state.board,"player" if owner=="player" else "enemy",op,hand.value,source.value,source.id)
						if not M.valid_result(hand.value, value):
							continue
						var consumed: Variant = source.id if state.board.mechanics.has("destruction") and source.owner == "enemy" else null
						var echo_unit: String = ""
						if state.board.mechanics.has("cloneEcho"):
							var echo_entry: Variant = M.find_hand(state.board, source.id)
							if echo_entry != null:
								echo_unit = echo_entry.unit.id
						var result_key: String = str(hand.id) + ":" + str(value) + ":" + (str(consumed) if consumed != null else "") + ":" + (op if state.context.phase.mechanics.has("mind") else "") + ":" + echo_unit
						if not preserve_actions and seen.has(result_key):
							continue
						seen[result_key] = true
						all.append({"action": {"type": "operate", "op": op, "source": source.id, "target": hand.id}, "owner": owner, "value": value, "sealed": value == M.goal_of(unit, hand), "consumed": consumed, "preparation": null})
	if not allow_reverse:
		return all.filter(func(row: Dictionary) -> bool: return row.owner == "player")
	return all

static func _player_moves(state: Dictionary, allow_reverse: bool = true, include_bomb: bool = false) -> Array:
	var preserve: bool = S.hijack_due(state.board)
	var rows: Array = _basic_player_moves(state, allow_reverse, preserve)
	if include_bomb and _bomb_available(state):
		for row in _basic_player_moves(_apply_bomb(state), allow_reverse, preserve):
			var with_bomb: Dictionary = row.duplicate()
			with_bomb.preparation = {"type": "bomb"}
			rows.append(with_bomb)
	return rows

static func _reply_alternatives(state: Dictionary, unit_id: String, allow_reverse: bool, include_bomb: bool, apply: Callable) -> Array:
	var rows: Array = []
	if not S.hijack_due(state.board):
		var moves: Array=_player_moves(state,allow_reverse,include_bomb)
		if state.has("clock") and int(state.context.get("replyBudget",0))>0: moves=_bounded_reply_moves(state,moves,int(state.context.replyBudget))
		for move in moves:
			var applied: Dictionary = apply.call(state, move)
			rows.append({"move": move, "state": applied, "value": _value_of(applied, unit_id)})
		return rows
	# Hijack is one uniform chance node per BOMB preparation, retaining duplicate values.
	var preparations: Array = [null]
	if include_bomb and _bomb_available(state):
		preparations.append({"type": "bomb"})
	for preparation in preparations:
		var prepared: Dictionary = _apply_bomb(state) if preparation != null else state
		var moves: Array = _basic_player_moves(prepared, true, true)
		if moves.is_empty():
			continue
		var probability: float = 1.0 / moves.size()
		var outcomes: Array = []
		var expectation: float = 0.0
		for move in moves:
			var with_preparation: Dictionary = move.duplicate()
			with_preparation.preparation = preparation
			var applied: Dictionary = apply.call(state, with_preparation)
			outcomes.append({"probability": probability, "action": move.action, "state": applied})
			expectation += probability * _value_of(applied, unit_id)
		rows.append({"move": {"action": null, "preparation": preparation, "owner": "chance"}, "uncertain": true, "outcomes": outcomes, "value": expectation})
	return rows

static func _bounded_reply_moves(state: Dictionary,moves: Array,limit: int) -> Array:
	# Search breadth only; the real unconscious takeover still samples every
	# legal action uniformly, and its expectation node above is never pruned.
	var categories: Dictionary={}
	var bomb_state: Dictionary={}
	var distance_sets: Dictionary={}
	var entries: Dictionary={}
	for move in moves:
		var prepared: Dictionary=state
		if move.preparation!=null:
			if bomb_state.is_empty(): bomb_state=_apply_bomb(state)
			prepared=bomb_state
		var prefix: String="bomb:" if move.preparation!=null else "plain:"
		var entry_key: String=prefix+move.action.target
		if not entries.has(entry_key):entries[entry_key]=M.find_hand(prepared.board,move.action.target)
		var entry: Dictionary=entries[entry_key]
		var distance_key: String=prefix+move.owner+":"+entry.unit.id+":"+str(M.goal_of(entry.unit,entry.hand))
		if not distance_sets.has(distance_key):
			var borrowed: Array=_fields(M.source_list(prepared.board,move.owner,[],entry.unit.id),"value")
			distance_sets[distance_key]=distances(M.goal_of(entry.unit,entry.hand),borrowed,false)
		var ds: Array=distance_sets[distance_key]
		var gain: float=float(ds[entry.hand.value]-ds[move.value]) if move.owner=="player" else float(ds[move.value]-ds[entry.hand.value])
		var priority: float=gain+(1000.0 if move.owner=="player" and move.sealed else -1000.0 if move.owner=="enemy" and move.sealed else 0.0)
		var category: String=move.owner+("-bomb" if move.preparation!=null else "-plain")
		if not categories.has(category): categories[category]=[]
		categories[category].append({"move":move,"priority":priority,"key":_json(move.action)})
	var out: Array=[]
	for category in categories:
		var rows: Array=categories[category]
		rows.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.priority>b.priority if a.priority!=b.priority else _locale_less(a.key,b.key))
		for row in rows.slice(0,limit):out.append(row.move)
	return out

static func _continuation_value(row: Dictionary, evaluate_state: Callable) -> float:
	if not row.get("uncertain", false):
		return float(evaluate_state.call(row.state))
	var total: float = 0.0
	for outcome in row.outcomes:
		total += outcome.probability * float(evaluate_state.call(outcome.state))
	return total

static func _apply_player(state: Dictionary, move: Dictionary) -> Dictionary:
	var next: Dictionary = _apply_bomb(state) if move.preparation != null else _clone_simulation(state)
	var disaster_bypass: bool = S.nuclear_status(next.board).get("safetyBypass",false) if next.board.spellState.has("nuclear") else false
	var entry: Dictionary = M.find_hand(next.board, move.action.target)
	entry.hand.value = move.value
	entry.hand.sealed = move.sealed
	next.board.playerOperations += 1
	next.specialLeft = 0
	next.lastOp = move.action.op
	if move.consumed != null and not next.destroyedSources.has(move.consumed):
		next.destroyedSources.append(move.consumed)
	next.events.append_array(S.resolve_disaster(next.board,move.action,disaster_bypass))
	next.phaseCleared = M.is_complete(next.board, "player")
	next.events.append({"kind": "playerOperate", "round": next.board.round, "action": move.action})
	if next.phaseCleared:
		return next
	_fire_completed(next)
	if next.lives <= 0:
		return next
	next.events.append_array(S.after_operation(next.board, next.context.phase, move.action))
	return _fire_completed(next)

static func _actor_work(state: Dictionary, unit_id: String) -> float:
	var index: int = _unit_index(state.board, unit_id)
	return 0.0 if index < 0 or _cooling(state.board.enemyUnits[index]) else float(work(state.board, "enemy")[index])

static func _value_of(state: Dictionary, unit_id: String) -> float:
	if state.lives <= 0:
		return float(UTILITY.fatal + state.damage * UTILITY.heart)
	if state.phaseCleared:
		return float(-UTILITY.phaseClear + state.damage * UTILITY.heart)
	if state.drawn:
		return float(-UTILITY.draw + state.damage * UTILITY.heart)
	var all_enemy_work: Array=work(state.board,"enemy")
	var ew: Array=[]
	for i in all_enemy_work.size():
		if not _cooling(state.board.enemyUnits[i]): ew.append(all_enemy_work[i])
	var mean: float = _sum(ew) / ew.size() if not ew.is_empty() else 0.0
	var pw: float = _sum(work(state.board, "player"))
	var sealed_count: int = 0
	for unit in state.board.playerUnits:
		for hand in unit.hands:
			if hand.sealed:
				sealed_count += 1
	var actor_index: int=_unit_index(state.board,unit_id)
	var actor_work: float=0.0 if actor_index<0 or _cooling(state.board.enemyUnits[actor_index]) else float(all_enemy_work[actor_index])
	var raw: float = -12.0 * actor_work - 2.0 * mean + 2.0 * pw - float(UTILITY.playerSeal * sealed_count) - float(state.bombs)
	var bound: float = float(UTILITY.heuristicBound)
	return float(state.damage * UTILITY.heart) + bound * raw / (bound + absf(raw))

static func _immediate_player_risk(state: Dictionary) -> Dictionary:
	var live: int = 0
	for unit in state.board.playerUnits:
		for hand in unit.hands:
			if not hand.sealed:
				live += 1
	var hijack: bool = S.hijack_due(state.board)
	var moves: Array = _basic_player_moves(state, true, true) if hijack else _player_moves(state, false)
	var seals: int = 0
	for move in moves:
		if move.owner == "player" and move.sealed:
			seals += 1
	if hijack:
		var chance: float = float(seals) / maxi(1, moves.size())
		return {"wins": chance if live == 1 else 0.0, "canSeal": chance}
	return {"wins": live == 1 and seals > 0, "canSeal": seals > 0}

static func _enemy_options(state: Dictionary, unit_id: String) -> Array:
	var seen: Dictionary = {}
	var out: Array = []
	for action in M.legal_operations(state.board, "enemy", unit_id):
		var target: Dictionary = M.find_hand(state.board, action.target)
		var source: Dictionary = _source(M.source_list(state.board, "enemy", [], unit_id), action.source)
		var value: Variant = M.action_value(state.board,"enemy",action.op,target.hand.value,source.value,source.id)
		var result_key: String = str(action.target) + ":" + str(value)
		if seen.has(result_key):
			continue
		seen[result_key] = true
		var next: Dictionary = _apply_enemy(state, action)
		out.append({"action": action, "state": next, "value": _value_of(next, unit_id)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.value != b.value:
			return a.value > b.value
		return _locale_less(_json(a.action), _json(b.action)))
	return out

static func _local_choice(state: Dictionary, unit_id: String) -> Variant:
	var rows: Array = _enemy_options(state, unit_id)
	if rows.is_empty():
		return null
	var best: Dictionary = rows[0]
	var best_value: float = -INF
	for row in rows:
		var risk: Dictionary = _immediate_player_risk(_next_player_turn(row.state))
		var score: float = row.value - float(risk.wins) * float(UTILITY.phaseClear)
		if score > best_value + 1e-9:
			best_value = score
			best = row
	return best

static func _finish_response(state: Dictionary, unit_index: int = 0, steps_done: int = 0) -> Dictionary:
	if state.lives <= 0 or state.phaseCleared or state.drawn:
		return state
	if unit_index == 0 and steps_done == 0 and state.board.round <= state.context.openingGrace:
		var grace: Dictionary = _clone_simulation(state)
		grace.events.append({"kind": "enemyGrace", "round": state.board.round})
		return _next_player_turn(grace)
	var next: Dictionary = state
	for index in range(unit_index, next.board.enemyUnits.size()):
		var id: String = next.board.enemyUnits[index].id
		var count: int = _allowance(next, next.board.enemyUnits[index])
		var start: int = steps_done if index == unit_index else 0
		for step in range(start, count):
			var unit: Dictionary = next.board.enemyUnits[index]
			if next.lives <= 0 or next.phaseCleared or next.drawn:
				return next
			if _cooling(unit) or _all_sealed(unit):
				break
			var choice: Variant = _local_choice(next, id)
			if choice == null:
				break
			next = choice.state
	return _next_player_turn(next)

static func _sort_replies(rows: Array) -> Array:
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.value != b.value:
			return a.value < b.value
		return _locale_less(_json(a.move), _json(b.move)))
	return rows

static func _reply_rows(state: Dictionary, unit_id: String, allow_reverse: bool = true, include_bomb: bool = false) -> Array:
	return _sort_replies(_reply_alternatives(state, unit_id, allow_reverse, include_bomb, _apply_player))

static func _worst_reply(state: Dictionary, unit_id: String, allow_reverse: bool = true, include_bomb: bool = false) -> float:
	if state.lives <= 0 or state.phaseCleared or state.drawn:
		return _value_of(state, unit_id)
	var rows: Array = _reply_rows(state, unit_id, allow_reverse, include_bomb)
	return float(rows[0].value) if not rows.is_empty() else _value_of(state, unit_id)

static func _deeper_reply_value(state: Dictionary, unit_id: String, beam: int) -> float:
	if state.lives <= 0 or state.phaseCleared or state.drawn:
		return _value_of(state, unit_id)
	var rows: Array = _reply_rows(state, unit_id, true, true).slice(0, beam)
	if rows.is_empty():
		return _value_of(state, unit_id)
	var values: Array = []
	for row in rows:
		values.append(_continuation_value(row, func(next: Dictionary) -> float: return _worst_reply(_finish_response(next), unit_id, true, true)))
	return _min(values)

static func _root_portfolio(rows: Array, limit: int) -> Array:
	if rows.size() <= limit:
		return rows
	var selected: Array = []
	var seen: Dictionary = {}
	for row in rows.slice(0, int(ceilf(float(limit) / 2.0))):
		var action_key: String = _json(row.action)
		if not seen.has(action_key):
			selected.append(row)
			seen[action_key] = true
	var defensive: Array = rows.duplicate()
	defensive.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.defensiveValue != b.defensiveValue:
			return a.defensiveValue > b.defensiveValue
		return _locale_less(_json(a.action), _json(b.action)))
	for row in defensive:
		var action_key: String = _json(row.action)
		if selected.size() < limit and not seen.has(action_key):
			selected.append(row)
			seen[action_key] = true
	return selected

static func _evaluated_choices(board: Dictionary, unit_id: String, difficulty: String, context: Dictionary) -> Array:
	var cfg: Dictionary = CONFIG[difficulty]
	var initial: Dictionary = _initial_simulation(board, context)
	var rows: Array = _enemy_options(initial, unit_id)
	if rows.is_empty():
		return []
	for row in rows:
		var risk: Dictionary = _immediate_player_risk(_next_player_turn(row.state))
		row.normalValue = row.value - float(risk.wins) * float(UTILITY.phaseClear)
		row.defensiveValue = row.normalValue - float(risk.canSeal) * float(UTILITY.playerSeal)
	var index: int = _unit_index(board, unit_id)
	var steps_done: int = int(context.get("stepIndex", 0)) + 1
	var roots: Array = _root_portfolio(rows, cfg.rootBeam)
	for row in roots:
		row.next = _finish_response(row.state, index, steps_done)
		row.onePly = _worst_reply(row.next, unit_id, difficulty != "normal", difficulty != "normal")
		row.deep = null
	if difficulty == "lunatic":
		var best_one_ply: float = _max(_fields(roots, "onePly"))
		for row in roots:
			if absf(row.onePly - best_one_ply) < 1e-9:
				row.deep = _deeper_reply_value(row.next, unit_id, cfg.beam)
	return roots

static func choose(input: Dictionary, unit_id: String, difficulty: String = "normal", context: Dictionary = {}) -> Variant:
	if difficulty == "easy":
		return _easy_choose(input, unit_id)
	assert(CONFIG.has(difficulty), "Unknown opponent difficulty " + difficulty)
	var board: Dictionary = board_only(input)
	var unit: Variant = _unit(board, "enemy", unit_id)
	if unit == null or _cooling(unit) or _all_sealed(unit):
		return null
	var cache_key: String = decision_key(board, unit_id, difficulty, context)
	if _choice_cache.has(cache_key):
		return _choice_cache[cache_key].duplicate()
	var rows: Array = _evaluated_choices(board, unit_id, difficulty, context)
	if rows.is_empty():
		return null
	var best: Dictionary = rows[0]
	for row in rows:
		if row.onePly > best.onePly + 1e-9 or difficulty == "lunatic" and absf(row.onePly - best.onePly) < 1e-9 and _number(row.deep) > _number(best.deep) + 1e-9:
			best = row
	_bounded_set(_choice_cache, cache_key, best.action, 16000)
	return best.action.duplicate()

static func decision_scores(board: Dictionary, unit_id: String, difficulty: String, context: Dictionary = {}) -> Array:
	assert(["normal", "hard", "lunatic"].has(difficulty), "Decision diagnostics apply to upgraded policies")
	var out: Array = []
	for row in _evaluated_choices(board_only(board), unit_id, difficulty, context):
		out.append({"action": row.action.duplicate(), "onePly": row.onePly, "deep": row.deep})
	return out

static func forecast_after_action(board: Dictionary, unit_id: String, action: Dictionary, context: Dictionary = {}) -> Dictionary:
	var initial: Dictionary = _initial_simulation(board, context)
	return _finish_response(_apply_enemy(initial, action), _unit_index(board, unit_id), int(context.get("stepIndex", 0)) + 1)

static func legal_player_replies(board: Dictionary, context: Dictionary = {}) -> Array:
	return _fields(_player_moves(_initial_simulation(board, context), true), "action")

static func prepared_player_replies(board: Dictionary, context: Dictionary = {}) -> Array:
	return M.copy(_player_moves(_initial_simulation(board, context), true, true))

static func forecast_bomb(board: Dictionary, context: Dictionary = {}) -> Dictionary:
	return _apply_bomb(_initial_simulation(board, context))

static func forecast_player_reply(board: Dictionary, reply: Dictionary, context: Dictionary = {}) -> Dictionary:
	return _public_reply_forecast(_initial_simulation(board, context), reply, func(state: Dictionary, move: Dictionary) -> Dictionary: return _finish_response(_apply_player(state, move)))

static func _public_reply_forecast(initial: Dictionary, reply: Dictionary, apply: Callable) -> Dictionary:
	var move: Variant = null
	for row in _player_moves(initial, true, true):
		if _json(row.action) == _json(reply.action) and _json(row.preparation) == _json(reply.get("preparation")):
			move = row
			break
	assert(move != null, "Illegal predicted player reply")
	if not S.hijack_due(initial.board):
		return apply.call(initial, move)
	var prepared: Dictionary = _apply_bomb(initial) if move.preparation != null else initial
	var moves: Array = _basic_player_moves(prepared, true, true)
	var probability: float = 1.0 / moves.size()
	var outcomes: Array = []
	for row in moves:
		var with_preparation: Dictionary = row.duplicate()
		with_preparation.preparation = move.preparation
		outcomes.append({"probability": probability, "action": row.action, "state": apply.call(initial, with_preparation)})
	return {"uncertain": true, "distribution": "uniform-legal-actions", "outcomes": outcomes}

static func _timed_initial(board: Dictionary, context: Dictionary) -> Dictionary:
	assert(context.has("timing"), "Timed decision requires public timers")
	var state: Dictionary = _initial_simulation(board, context)
	var timing: Dictionary = context.timing
	state.clock = {"nowMs": timing.nowMs, "phaseStartMs": timing.phaseStartMs, "playerReadyAtMs": timing.playerReadyAtMs, "playerCooldownMs": timing.get("playerCooldownMs", 3000), "beatMs": timing.get("beatMs", 6000), "phaseLimitMs": timing.get("phaseLimitMs", 360000), "enemyTimers": M.copy(timing.enemyTimers)}
	return state

static func _clone_timed(state: Dictionary) -> Dictionary:
	var next: Dictionary = _clone_simulation(state)
	next.clock = M.copy(state.clock)
	return next

static func _timed_hits(state: Dictionary) -> Dictionary:
	for i in range(state.board.enemyUnits.size()):
		var unit: Dictionary = state.board.enemyUnits[i]
		if _cooling(unit):
			var timer: Dictionary = state.clock.enemyTimers[i]
			if timer.get("resetAtMs") == null:
				timer.resetAtMs = state.clock.nowMs + timer.periodMs
				timer.readyAtMs = timer.resetAtMs
	return state

static func _timed_at(state: Dictionary, at: int) -> Dictionary:
	var next: Dictionary = _clone_timed(state)
	next.clock.nowMs = at
	next.board.round = maxi(1, mini(int(next.context.turnLimit), int(floorf(float(at - next.clock.phaseStartMs) / float(next.clock.beatMs))) + 1))
	if state.clock.nowMs < state.clock.playerReadyAtMs and at >= state.clock.playerReadyAtMs:
		next.specialLeft = 1
	for i in range(next.clock.enemyTimers.size()):
		var timer: Dictionary = next.clock.enemyTimers[i]
		var unit: Dictionary = next.board.enemyUnits[i]
		if timer.get("resetAtMs") != null and timer.resetAtMs <= at:
			for k in range(unit.hands.size()):
				var hand: Dictionary = unit.hands[k]
				hand.value = next.context.enemyStarts[i][k]
				hand.sealed = hand.value == M.goal_of(unit, hand)
			unit.resetAtRound = null
			timer.resetAtMs = null
			var ids: Array = _fields(unit.hands, "id")
			next.destroyedSources = next.destroyedSources.filter(func(id: String) -> bool: return not ids.has(id))
			next.events.append({"kind": "unitReset", "unitId": unit.id, "at": at})
	next.events.append_array(S.repair_lamp(next.board))
	return next

static func _timed_enemy(state: Dictionary, action: Dictionary) -> Dictionary:
	var next: Dictionary=_apply_enemy(state,action)
	next.clock=M.copy(state.clock)
	return _timed_hits(next)

static func _timed_player(state: Dictionary, move: Dictionary) -> Dictionary:
	var next: Dictionary = _apply_player(state, move)
	next.clock=M.copy(state.clock)
	next.clock.playerReadyAtMs = next.clock.nowMs + next.clock.playerCooldownMs
	return _timed_hits(next)

static func _timed_greedy(state: Dictionary, unit_id: String) -> Dictionary:
	var rows: Array = _enemy_options(state, unit_id)
	return state if rows.is_empty() else _timed_enemy(state, rows[0].action)

static func _timed_finish_burst(state: Dictionary, index: int, remaining: int) -> Dictionary:
	var next: Dictionary = state
	var unit: Dictionary = next.board.enemyUnits[index]
	var activation: int = int(next.clock.enemyTimers[index].activations)
	var forecast: bool = next.board.mechanics.has("sakuyaForecast") and S.forecast_actor(next.board,unit)
	var planned: bool = forecast and activation % 2 == 1
	for step in range(remaining):
		var current_unit: Dictionary = next.board.enemyUnits[index]
		if next.lives <= 0 or next.phaseCleared or _cooling(current_unit) or _all_sealed(current_unit):
			break
		if planned:
			var action: Variant = S.planned_action(next.board, current_unit.id, activation, S.forecast_count(next.board) - remaining + step)
			if action != null:
				next = _timed_enemy(next, action)
			else:
				next = _clone_timed(next)
				next.events.append({"kind": "forecastMiss", "unitId": current_unit.id})
		else:
			if next.board.mechanics.has("sakuyaLive") and current_unit.character=="sakuya" and activation%2==1:
				var rows: Array=_enemy_options(next,current_unit.id)
				var action: Variant=S.live_action(next.board,current_unit.id,null if rows.is_empty() else rows[0].action,remaining-step>1)
				if action!=null: next=_timed_enemy(next,action)
			else: next = _timed_greedy(next, current_unit.id)
	next = _clone_timed(next)
	if planned:
		S.set_forecast(next.board, unit.id, [])
	elif forecast and activation % 2 == 0 and next.lives > 0 and not next.phaseCleared and not _cooling(next.board.enemyUnits[index]):
		S.set_forecast(next.board, unit.id, S.build_forecast(next.board, unit.id))
	next.events.append_array(S.after_enemy(next.board, unit.id))
	return next

static func _timed_to_player(state: Dictionary) -> Dictionary:
	var next: Dictionary = state
	var due: int = maxi(int(state.clock.nowMs), int(state.clock.playerReadyAtMs))
	var limit: int = int(state.clock.phaseStartMs + state.clock.phaseLimitMs)
	var reaches_limit: bool = due >= limit
	due = mini(due,limit)
	var activations: int = 0
	while next.lives > 0 and not next.phaseCleared and not next.drawn:
		var index: int = -1
		var at: float = INF
		for i in range(next.clock.enemyTimers.size()):
			var timer: Dictionary = next.clock.enemyTimers[i]
			if timer.readyAtMs < at:
				at = timer.readyAtMs
				index = i
		if index < 0 or at >= due:
			break
		activations += 1
		if activations > int(TIMED_CONFIG.maxForecastActivations):
			break
		next = _timed_at(next, int(at))
		var timer: Dictionary = next.clock.enemyTimers[index]
		var unit: Dictionary = next.board.enemyUnits[index]
		timer.activations += 1
		timer.readyAtMs = int(at) + timer.periodMs
		if timer.activations == 1 and next.context.openingGrace > 0:
			continue
		if next.board.mechanics.has("liveReactor") and unit.id=="utsuho":
			var reactor: Dictionary=next.board.spellState.reactor
			if not reactor.quenched:
				for player in next.board.playerUnits:
					for hand in player.hands:
						if not hand.sealed: hand.value=0;hand.sealed=hand.goal==0
				next.events.append({"kind":"nuclearExplosion","unitId":unit.id,"at":at})
			reactor.quenched=false
			reactor.cycle+=1
			reactor.startedAtMs=int(at)
			reactor.deadlineMs=timer.readyAtMs
		var double: bool = next.board.mechanics.has("sakuyaDouble") or next.board.mechanics.has("sakuyaForecast") or next.board.mechanics.has("sakuyaLive")
		var count: int = S.forecast_count(next.board) if next.board.mechanics.has("sakuyaForecast") and S.forecast_actor(next.board,unit) and int(timer.activations) % 2 == 1 else 2 if double and unit.character == "sakuya" and int(timer.activations) % 2 == (1 if next.board.mechanics.has("sakuyaLive") else 0) else 1
		next = _timed_finish_burst(next, index, count)
	if next.lives <= 0 or next.phaseCleared: return next
	next = _timed_at(next,due)
	if reaches_limit: next.phaseCleared = true
	return next

static func _timed_replies(state: Dictionary, unit_id: String, allow_reverse: bool, include_bomb: bool) -> Array:
	if state.lives <= 0 or state.phaseCleared or state.drawn:
		return []
	return _sort_replies(_reply_alternatives(state, unit_id, allow_reverse, include_bomb, _timed_player))

static func _timed_worst(state: Dictionary, unit_id: String, allow_reverse: bool, include_bomb: bool) -> float:
	var rows: Array = _timed_replies(state, unit_id, allow_reverse, include_bomb)
	return float(rows[0].value) if not rows.is_empty() else _value_of(state, unit_id)

static func _timed_reply_scores(state: Dictionary, unit_id: String, advanced: bool) -> Dictionary:
	var rows: Array = _timed_replies(state, unit_id, advanced, advanced)
	var basic: Array = []
	for row in rows:
		if (row.move.owner == "player" or row.get("uncertain", false)) and row.move.preparation == null:
			basic.append(row)
	return {"basicPly": _min(_fields(basic, "value")) if not basic.is_empty() else _value_of(state, unit_id), "onePly": rows[0].value if not rows.is_empty() else _value_of(state, unit_id)}

static func _timed_rows(board: Dictionary, unit_id: String, difficulty: String, context: Dictionary) -> Array:
	var cfg: Dictionary = TIMED_CONFIG[difficulty]
	var initial: Dictionary = _timed_initial(board, context)
	initial.context.replyBudget=int(cfg.get("replyPerCategory",0))
	var index: int = _unit_index(board, unit_id)
	var remaining: int = maxi(0, int(context.get("stepsThisResponse", context.get("count", 1))) - int(context.get("stepIndex", 0)) - 1)
	var rows: Array = _enemy_options(initial, unit_id)
	for row in rows:
		row.state.clock=M.copy(initial.clock)
		row.state=_timed_hits(row.state)
		row.next = _timed_to_player(_timed_finish_burst(row.state, index, remaining))
		var risk: Dictionary = _immediate_player_risk(row.next)
		row.defensiveValue = _value_of(row.next, unit_id) - float(risk.wins) * float(UTILITY.phaseClear) - float(risk.canSeal) * float(UTILITY.playerSeal)
	var roots: Array = _root_portfolio(rows, cfg.rootBeam)
	for row in roots:
		row.merge(_timed_reply_scores(row.next, unit_id, difficulty != "normal"), true)
		row.deep = null
	var best_basic: float = _max(_fields(roots, "basicPly"))
	for row in roots:
		row.eligible = not cfg.get("basicDefenseFloor", false) or absf(row.basicPly - best_basic) < 1e-9
	if difficulty == "lunatic":
		var eligible: Array = roots.filter(func(row: Dictionary) -> bool: return row.eligible)
		var best: float = _max(_fields(eligible, "onePly"))
		for row in roots:
			if row.eligible and absf(row.onePly - best) < 1e-9:
				var replies: Array = _timed_replies(row.next, unit_id, false, false).slice(0, int(cfg.beam))
				var values: Array = []
				for reply in replies:
					values.append(_continuation_value(reply, func(next: Dictionary) -> float: return _timed_worst(_timed_to_player(next), unit_id, false, false)))
				row.deep = _min(values) if not values.is_empty() else row.basicPly
	return roots

static func choose_timed(input: Dictionary, unit_id: String, difficulty: String = "normal", context: Dictionary = {}) -> Variant:
	if difficulty == "easy":
		return _easy_choose(input, unit_id)
	assert(TIMED_CONFIG.has(difficulty), "Unknown timed difficulty")
	var board: Dictionary = board_only(input)
	var unit: Variant = _unit(board, "enemy", unit_id)
	if unit == null or _cooling(unit) or _all_sealed(unit):
		return null
	var cache_context: Dictionary=context.duplicate(true)
	if cache_context.has("timing"):cache_context.timing.erase("revision")
	var cache_key: String = "timed-p12|" + difficulty + "|" + unit_id + "|" + board_key(board) + "|" + _json(cache_context)
	if _choice_cache.has(cache_key):
		return _choice_cache[cache_key].duplicate()
	var rows: Array = _timed_rows(board, unit_id, difficulty, context).filter(func(row: Dictionary) -> bool: return row.eligible)
	if rows.is_empty():
		return null
	var best: Dictionary = rows[0]
	for row in rows:
		if row.onePly > best.onePly + 1e-9 or difficulty == "lunatic" and absf(row.onePly - best.onePly) < 1e-9 and _number(row.deep) > _number(best.deep) + 1e-9:
			best = row
	_bounded_set(_choice_cache, cache_key, best.action, 16000)
	return best.action.duplicate()

static func timed_decision_scores(board: Dictionary, unit_id: String, difficulty: String, context: Dictionary) -> Array:
	var out: Array = []
	for row in _timed_rows(board_only(board), unit_id, difficulty, context):
		out.append({"action": row.action, "eligible": row.eligible, "basicPly": row.basicPly, "onePly": row.onePly, "deep": row.deep, "nextPlayerAt": row.next.clock.nowMs, "forecastEvents": M.copy(row.next.events)})
	return out

static func forecast_timed_after_action(board: Dictionary, unit_id: String, action: Dictionary, context: Dictionary) -> Dictionary:
	var state: Dictionary = _timed_initial(board, context)
	var remaining: int = maxi(0, int(context.get("stepsThisResponse", context.get("count", 1))) - int(context.get("stepIndex", 0)) - 1)
	return _timed_to_player(_timed_finish_burst(_timed_enemy(state, action), _unit_index(board, unit_id), remaining))

static func forecast_timed_bomb(board: Dictionary, context: Dictionary) -> Dictionary:
	return _apply_bomb(_timed_initial(board, context))

static func prepared_timed_player_replies(board: Dictionary, context: Dictionary) -> Array:
	var state: Dictionary = _timed_initial(board, context)
	return [] if state.clock.nowMs < state.clock.playerReadyAtMs else M.copy(_player_moves(state, true, true))

static func forecast_timed_player_reply(board: Dictionary, reply: Dictionary, context: Dictionary) -> Dictionary:
	var initial: Dictionary = _timed_initial(board, context)
	assert(initial.clock.nowMs >= initial.clock.playerReadyAtMs, "Player reply not ready")
	return _public_reply_forecast(initial, reply, _timed_player)

static func clear_caches() -> void:
	_distance_cache.clear()
	_choice_cache.clear()
