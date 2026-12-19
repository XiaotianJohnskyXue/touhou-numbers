extends RefCounted
## Two rectangular boundaries. Physical displacement is reversed only in zone 1.
## One packet crosses at most one wall; its remainder is consumed at the seam.
## A destination-side stability strip prevents sign changes trapping the cursor.
const ENTRY := 10.0
const RELEASE := 12.0
const EPS := 0.001

static func zone_at(point: Vector2, outer: Rect2, inner: Rect2) -> int:
	if inner.has_point(point): return 2
	return 1 if outer.has_point(point) else 0

static func begin(point: Vector2, outer: Rect2, inner: Rect2) -> Dictionary:
	return {"point":point,"zone":zone_at(point,outer,inner),"gate":{},"transitions":0,"crossed":false}

static func advance(state: Dictionary, delta: Vector2, outer: Rect2, inner: Rect2, bounds: Rect2) -> Dictionary:
	if state.is_empty() or not delta.is_finite(): return state.duplicate(true)
	var result := state.duplicate(true)
	result.crossed = false
	var start: Vector2 = state.point
	var travel := delta * (-1.0 if int(state.zone) == 1 else 1.0)
	var gate: Dictionary = result.get("gate", {})
	if not gate.is_empty():
		var normal: Vector2 = gate.normal
		# Distance from the entry anchor, not accumulated path length: tangential
		# movement and oscillation cannot unlock the same-edge protection.
		if (start - Vector2(gate.anchor)).dot(normal) >= RELEASE:
			result.gate = {}
		elif travel.dot(normal) < 0.0:
			travel -= normal * travel.dot(normal)
	var hit: Dictionary = {}
	match int(state.zone):
		0: hit = _crossing(start, travel, outer, true, 1)
		1:
			var outer_hit := _crossing(start, travel, outer, false, 0)
			var inner_hit := _crossing(start, travel, inner, true, 2)
			hit = inner_hit if outer_hit.is_empty() or (not inner_hit.is_empty() and float(inner_hit.t) < float(outer_hit.t)) else outer_hit
		2: hit = _crossing(start, travel, inner, false, 1)
	var finish := start + travel
	if not hit.is_empty():
		finish = start + travel * float(hit.t) + Vector2(hit.normal) * ENTRY
		result.zone = hit.zone
		result.gate = {"normal":hit.normal,"anchor":finish}
		result.transitions = int(state.get("transitions",0)) + 1
		result.crossed = true
	finish.x = clampf(finish.x, bounds.position.x, bounds.end.x)
	finish.y = clampf(finish.y, bounds.position.y, bounds.end.y)
	result.point = finish
	if not result.gate.is_empty() and (finish - Vector2(result.gate.anchor)).dot(Vector2(result.gate.normal)) >= RELEASE:
		result.gate = {}
	return result

static func _crossing(start: Vector2, delta: Vector2, rect: Rect2, entering: bool, destination: int) -> Dictionary:
	if delta.length_squared() < EPS * EPS: return {}
	var near := -INF
	var far := INF
	var entry_normal := Vector2.ZERO
	var exit_normal := Vector2.ZERO
	for axis: int in 2:
		if absf(delta[axis]) < EPS:
			if start[axis] <= rect.position[axis] or start[axis] >= rect.end[axis]: return {}
			continue
		var first: float = (rect.position[axis] - start[axis]) / delta[axis]
		var last: float = (rect.end[axis] - start[axis]) / delta[axis]
		var inward := Vector2.ZERO
		inward[axis] = 1.0 if delta[axis] > 0 else -1.0
		if first > last:
			var swap := first; first = last; last = swap
		if first > near + EPS: near = first; entry_normal = inward
		elif absf(first - near) <= EPS: entry_normal += inward
		if last < far - EPS: far = last; exit_normal = inward
		elif absf(last - far) <= EPS: exit_normal += inward
		if near >= far - EPS: return {} # A corner touch does not enter a region.
	var t := near if entering else far
	if t < -EPS or t > 1.0 + EPS: return {}
	return {"t":clampf(t,0.0,1.0),"normal":entry_normal.normalized() if entering else exit_normal.normalized(),"zone":destination}
