extends RefCounted
## A bijection of physical endpoints, applied once before interpreting a role.
## The same involution finds the physical entrance for any logical action node.
var active := false
var links: Dictionary = {}
var signature := ""

func configure(data: Dictionary) -> bool:
	var next_signature := JSON.stringify(data)
	if next_signature == signature: return false
	signature = next_signature
	active = false
	links.clear()
	if not bool(data.get("active", false)): return true
	var pairs: Array = data.get("pairs", [])
	if pairs.size() != 3: return true
	for pair: Dictionary in pairs:
		var ends: Array = pair.get("ends", [])
		if ends.size() != 2: links.clear(); return true
		for index: int in 2:
			var token := str(ends[index])
			if not valid_endpoint(token) or links.has(token): links.clear(); return true
			links[token] = {"exit":str(ends[1-index]),"pairId":str(pair.get("id","")),"color":str(pair.get("color",""))}
	active = true
	return true

static func valid_endpoint(token: String) -> bool:
	return (token.begins_with("hand:") and token.length() > 5) or token in ["op:add","op:sub","op:mul","op:div"]

func resolve(physical: String) -> String:
	return str(links.get(physical, {}).get("exit", physical)) if active else physical

static func source_token(source: String) -> String:
	return "source:"+source if source in ["one","boundary"] else "hand:"+source

func route(action: Dictionary, anchors: Dictionary, cursor: Vector2 = Vector2(INF,INF)) -> Dictionary:
	var result := {"active":active,"segments":[],"transfers":[]}
	var roles: Array = []
	if not str(action.get("source","")).is_empty(): roles.append(["source",source_token(str(action.source))])
	if not str(action.get("op","")).is_empty(): roles.append(["operator","op:"+str(action.op)])
	if not str(action.get("target","")).is_empty(): roles.append(["target","hand:"+str(action.target)])
	if roles.is_empty(): return result
	var segment := PackedVector2Array()
	for step: Array in roles:
		var logical := str(step[1])
		var entry := resolve(logical)
		if not anchors.has(entry) or not anchors.has(logical): return {"active":active,"segments":[],"transfers":[]}
		var entry_point: Vector2 = anchors[entry]
		var exit_point: Vector2 = anchors[logical]
		if segment.is_empty() or segment[-1].distance_squared_to(entry_point) > 0.001: segment.append(entry_point)
		if entry != logical:
			if segment.size() >= 2: result.segments.append(segment)
			var link: Dictionary = links[entry]
			result.transfers.append({"entry":entry_point,"exit":exit_point,"entryToken":entry,"exitToken":logical,"pairId":link.pairId,"color":link.color,"role":str(step[0])})
			segment = PackedVector2Array([exit_point])
	if cursor.is_finite() and str(action.get("target","")).is_empty() and (segment.is_empty() or segment[-1].distance_squared_to(cursor) > 0.001): segment.append(cursor)
	if segment.size() >= 2: result.segments.append(segment)
	return result
