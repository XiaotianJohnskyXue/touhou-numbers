extends RefCounted
## Periodic horizontal topology. All coordinates supplied in one canvas space.
## Segments never include the invisible jump from one outer edge to the other.
const WALL_MARGIN := 7.0
const EDGE_TRIGGER := 3.0
const EDGE_LANDING := 14.0
const EDGE_REARM := 30.0

static func side_of(point: Vector2, arena: Rect2) -> int:
	return -1 if point.x < arena.get_center().x else 1

static func split_path(points: PackedVector2Array, arena: Rect2) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	if points.size() < 2 or arena.size.x <= 1.0: return result
	var part := PackedVector2Array([points[0]])
	for i: int in range(1, points.size()):
		var start := points[i - 1]
		var finish := points[i]
		if not start.is_finite() or not finish.is_finite(): return []
		if side_of(start, arena) == side_of(finish, arena):
			part.append(finish)
			continue
		var side := side_of(start, arena)
		var edge := arena.position.x if side < 0 else arena.end.x
		var other_edge := arena.end.x if side < 0 else arena.position.x
		var unwrapped := Vector2(finish.x + arena.size.x * side, finish.y)
		var fraction := clampf((edge - start.x) / (unwrapped.x - start.x), 0.0, 1.0)
		var edge_y := lerpf(start.y, finish.y, fraction)
		part.append(Vector2(edge, edge_y))
		result.append(part)
		part = PackedVector2Array([Vector2(other_edge, edge_y), finish])
	if part.size() >= 2: result.append(part)
	return result

static func constrain(point: Vector2, arena: Rect2, side: int, edge_armed: bool) -> Dictionary:
	var adjusted := point
	var wrapped := false
	var armed := edge_armed
	var middle := arena.get_center().x
	if side < 0: adjusted.x = minf(adjusted.x, middle - WALL_MARGIN)
	else: adjusted.x = maxf(adjusted.x, middle + WALL_MARGIN)
	var in_band := adjusted.y >= arena.position.y and adjusted.y <= arena.end.y
	if in_band:
		if armed and side < 0 and adjusted.x <= arena.position.x + EDGE_TRIGGER:
			adjusted.x = arena.end.x - EDGE_LANDING
			side = 1; wrapped = true; armed = false
		elif armed and side > 0 and adjusted.x >= arena.end.x - EDGE_TRIGGER:
			adjusted.x = arena.position.x + EDGE_LANDING
			side = -1; wrapped = true; armed = false
		elif not armed and adjusted.x > arena.position.x + EDGE_REARM and adjusted.x < arena.end.x - EDGE_REARM:
			armed = true
	return {"point": adjusted, "side": side, "wrapped": wrapped, "armed": armed}
