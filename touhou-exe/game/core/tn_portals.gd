extends RefCounted
## Independent, deterministic stream: does not touch the AI's randomState.
const IDS=["A","B","C"]
const COLORS=["orange","blue","purple"]
static func active(s: Dictionary) -> bool:
	return s.get("campaign","main")=="main" and s.get("phaseId")=="yakumo-s4"
static func _shuffle(rows: Array,rng: Array) -> void:
	for i in range(rows.size()-1,0,-1):
		var x: int=rng[0]
		x=((x ^ (x << 13)) & 0xffffffff);x=(x ^ (x >> 17));x=((x ^ (x << 5)) & 0xffffffff)
		rng[0]=x
		var j: int=x % (i+1)
		var saved: Variant=rows[i];rows[i]=rows[j];rows[j]=saved
static func layout(s: Dictionary) -> Dictionary:
	var seed: int=(str(int(s.seed))+"/yakumo-s4/paired-portals-v1").sha256_text().left(8).hex_to_int()
	var rng: Array=[seed if seed!=0 else 0x9e3779b9]
	var hands: Array=[]
	for unit in s.battle.playerUnits+s.battle.enemyUnits:
		for hand in unit.hands:hands.append("hand:"+str(hand.id))
	hands.sort();_shuffle(hands,rng)
	var ops: Array=["op:add","op:sub","op:mul","op:div"];_shuffle(ops,rng)
	var ends: Array=hands.slice(0,4)+ops.slice(0,2);_shuffle(ends,rng)
	var pairs: Array=[]
	for i in 3:pairs.append({"id":IDS[i],"color":COLORS[i],"ends":[ends[2*i],ends[2*i+1]]})
	return {"pairs":pairs}
static func initialize(s: Dictionary) -> void:
	s.erase("portalLayout")
	if active(s):s.portalLayout=layout(s)
static func status(s: Dictionary) -> Dictionary:
	if not active(s):return {}
	var result: Dictionary=s.portalLayout.duplicate(true);result.active=true
	return result
static func valid(s: Dictionary) -> bool:
	if not active(s):return not s.has("portalLayout")
	# Exact seeded equality also rejects duplicate/missing/wrong-kind endpoints,
	# altered pairs/colors and any layout re-roll hidden in a serialized save.
	return s.get("portalLayout") is Dictionary and s.portalLayout==layout(s)
