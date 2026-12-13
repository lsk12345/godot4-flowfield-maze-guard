extends RefCounted
## Four-way, unit-cost flow field. All positions are Vector2i cell coordinates.
## A preview owns its distance buffer. A failed edit never changes the live grid.

const STEPS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT]

var _size := Vector2i.ZERO
var _goal := Vector2i.ZERO
var _walls := {}
var _distances := PackedInt32Array()


## Load a base map, including any unreachable islands. Reject malformed input atomically.
func configure(size: Vector2i, goal: Vector2i, walls: Array = []) -> bool:
	if size.x <= 0 or size.y <= 0 or not _inside(goal, size):
		return false
	var new_walls := {}
	for cell in walls:
		if not (cell is Vector2i) or not _inside(cell, size) or cell == goal:
			return false
		new_walls[cell] = true
	_size = size
	_goal = goal
	_walls = new_walls
	_distances = _flood()
	return true


func _inside(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func in_bounds(cell: Vector2i) -> bool:
	return _inside(cell, _size)


func is_blocked(cell: Vector2i) -> bool:
	return _walls.has(cell)


func _index(cell: Vector2i) -> int:
	return cell.y * _size.x + cell.x


func _flood(extra_wall: Vector2i = Vector2i(-1, -1)) -> PackedInt32Array:
	var field := PackedInt32Array()
	field.resize(_size.x * _size.y)
	field.fill(-1)
	field[_index(_goal)] = 0
	var queue: Array[Vector2i] = [_goal]
	var head := 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		var cost := field[_index(cell)] + 1
		for step in STEPS:
			var neighbor: Vector2i = cell + step
			if not in_bounds(neighbor) or neighbor == extra_wall:
				continue
			var index := _index(neighbor)
			if field[index] != -1 or _walls.has(neighbor):
				continue
			field[index] = cost
			queue.append(neighbor)
	return field


## Pass preview.distances to sample a tentative field. -1 means no route.
func distance_at(cell: Vector2i, field: PackedInt32Array = PackedInt32Array()) -> int:
	if not in_bounds(cell):
		return -1
	if field.is_empty():
		return _distances[_index(cell)]
	if field.size() != _distances.size():
		return -1
	return field[_index(cell)]


## A unit vector to a strictly closer cell, or ZERO at the goal or off the field.
func direction_at(cell: Vector2i, field: PackedInt32Array = PackedInt32Array()) -> Vector2i:
	var cost := distance_at(cell, field)
	if cost > 0:
		for step in STEPS:
			if distance_at(cell + step, field) == cost - 1:
				return step
	return Vector2i.ZERO


## Shortest path including both endpoints. Empty if the start cannot reach the goal.
func path_from(start: Vector2i, field: PackedInt32Array = PackedInt32Array()) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if distance_at(start, field) < 0:
		return path
	var cell := start
	path.append(cell)
	while cell != _goal:
		var step := direction_at(cell, field)
		if step == Vector2i.ZERO:
			path.clear()
			break
		cell += step
		path.append(cell)
	return path


## Preflight a single wall. Supply every protected spawn and current unit tile.
## 'path' traces the first spawn. Sample other routes with path_from(p, result.distances).
func preview_block(cell: Vector2i, spawns: Array, units: Array = []) -> Dictionary:
	var result := {"ok": false, "reason": "", "distances": PackedInt32Array(), "path": []}
	if not in_bounds(cell):
		result.reason = "outside"
	elif cell == _goal:
		result.reason = "goal"
	elif is_blocked(cell):
		result.reason = "wall"
	elif cell in spawns:
		result.reason = "spawn"
	elif cell in units:
		result.reason = "unit"
	if result.reason != "":
		return result
	for group in [spawns, units]:
		for point in group:
			if not (point is Vector2i) or not in_bounds(point) or is_blocked(point):
				result.reason = "invalid_point"
				return result
	var field := _flood(cell)
	result.distances = field
	if not spawns.is_empty():
		result.path = path_from(spawns[0], field)
	for spawn in spawns:
		if distance_at(spawn, field) < 0:
			result.reason = "anti_block"
			return result
	for unit in units:
		if distance_at(unit, field) < 0:
			result.reason = "anti_trap"
			return result
	result.ok = true
	result.reason = "ok"
	return result


## Recheck the current positions even if a previous hover was legal.
func try_block(cell: Vector2i, spawns: Array, units: Array = []) -> bool:
	var result := preview_block(cell, spawns, units)
	if not result.ok:
		return false
	_walls[cell] = true
	_distances = result.distances
	return true


func remove_block(cell: Vector2i) -> bool:
	if not _walls.erase(cell):
		return false
	_distances = _flood()
	return true
