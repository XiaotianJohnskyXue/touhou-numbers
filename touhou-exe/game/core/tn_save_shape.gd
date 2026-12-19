extends RefCounted
## Type preflight before current OR frozen validators dereference common fields.
## This deliberately does not replace numeric, fingerprint or history validation.
## Missing historical fields are left to the matching version's validator.

static func valid(state: Variant, depth: int = 0) -> bool:
	if not state is Dictionary or depth > 64: return false
	if state.has("phaseId") and not state.phaseId is String: return false
	if state.has("timing"):
		if not state.timing is Dictionary: return false
		if state.timing.has("freezeUntilMs") and not _integer(state.timing.freezeUntilMs): return false
	if state.has("phaseOrigin"):
		var origin: Variant = state.phaseOrigin
		if not origin is Dictionary: return false
		for key: String in ["phaseId", "mode"]:
			if origin.has(key) and not origin[key] is String: return false
	if state.has("score"):
		var score: Variant = state.score
		if not score is Dictionary: return false
		if score.has("current"):
			var current: Variant = score.current
			if not current is Dictionary: return false
			for key: String in ["phaseId", "kind"]:
				if current.has(key) and not current[key] is String: return false
			if current.has("base") and not _integer(current.base): return false
		if score.has("legacyLedger") and score.legacyLedger != null:
			if not valid(score.legacyLedger, depth + 1): return false
	for key: String in ["p28CompletedSnapshot", "p29CompletedSnapshot"]:
		if state.has(key) and not valid(state[key], depth + 1): return false
	return true

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and absf(float(value)) <= 9007199254740991.0 and float(value) == floor(float(value))
