extends RefCounted
const EXTENSION = "tn-potion-seal-eternity-speed-1"
const ETERNITY_SPEED = 3

static func fingerprint() -> Dictionary:
	return {"id":EXTENSION,"potionTargets":"player-unsealed-only","eternitySpeed":ETERNITY_SPEED,"pendingPerHand":1}
