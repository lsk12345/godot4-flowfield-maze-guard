extends Node2D

const Grid := preload("res://addons/flowfield_maze_guard/flowfield_grid.gd")
const SIZE := Vector2i(19, 13)
const START := Vector2i(0, 6)
const EXIT := Vector2i(18, 6)
const ORIGIN := Vector2(32, 100)
const TILE := 42
const INK := Color("#0a1022")
const TEXT := Color("#f3f7ff")
const SUB := Color("#a8bad8")
const MINT := Color("#56f5cf")
const GOLD := Color("#ffcf55")
const RED := Color("#ff657f")
const STOPS := [Color("#0bbba4"), Color("#157dba"), Color("#4746b3"), Color("#a03e94"), Color("#e86551")]
const MESSAGES := {
	"ok": "Safe to build", "wall": "Wall in place", "goal": "Exit protected",
	"spawn": "Spawn protected", "unit": "Unit on this tile",
	"anti_block": "Anti-Block", "anti_trap": "Anti-Trap"
}
const HINTS := {
	"ok": "Click to place this wall.", "wall": "Right-click to remove.",
	"goal": "Keep the exit open.", "spawn": "Keep the spawn open.",
	"unit": "Choose an empty tile.", "anti_block": "This seals the spawn.",
	"anti_trap": "This cuts off a unit."
}

var grid := Grid.new()
var units: Array[Vector2i] = []
var hover := Vector2i(-1, -1)
var preview := {}
var running := true
var numbers := false
var elapsed := 0.0


func _ready() -> void:
	_reset(true)


func _reset(maze: bool) -> void:
	var walls: Array[Vector2i] = []
	if maze:
		for x in [3, 7, 11, 15]:
			var gap := 12 if x == 3 or x == 11 else 0
			for y in range(SIZE.y):
				if y != gap:
					walls.append(Vector2i(x, y))
		# A scout patrols a pocket with one door at (1, 3).
		for y in range(4):
			walls.append(Vector2i(2, y))
		walls.append(Vector2i(0, 3))
	grid.configure(SIZE, EXIT, walls)
	var path := grid.path_from(START)
	units = [Vector2i(1, 1), path[6], path[15]]
	elapsed = 0.0
	_refresh()


func _refresh() -> void:
	preview = {}
	if grid.in_bounds(hover):
		preview = grid.preview_block(hover, [START], units)
	queue_redraw()


func _advance() -> void:
	# All movement uses the committed field, including during a hover.
	var patrol := Vector2i(1, 2) if units[0].y == 1 else Vector2i(1, 1)
	if not grid.is_blocked(patrol):
		units[0] = patrol
	for i in range(1, units.size()):
		if units[i] == EXIT:
			units[i] = START
		else:
			units[i] += grid.direction_at(units[i])
	_refresh()


func _process(delta: float) -> void:
	if running:
		elapsed += delta
		if elapsed >= 0.36:
			elapsed = 0.0
			_advance()


func _cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(((pos - ORIGIN) / TILE).floor())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		hover = Vector2i(-1, -1)
		_refresh()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var cell := _cell_at(event.position)
		if cell != hover:
			hover = cell
			_refresh()
	elif event is InputEventMouseButton and event.pressed:
		hover = _cell_at(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			grid.try_block(hover, [START], units)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			grid.remove_block(hover)
		_refresh()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				_reset(true)
			KEY_C:
				_reset(false)
			KEY_SPACE:
				running = not running
			KEY_D:
				numbers = not numbers
		queue_redraw()


func _center(cell: Vector2i) -> Vector2:
	return ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * TILE


func _text(pos: Vector2, label: String, size: int, color: Color = TEXT) -> void:
	draw_string(ThemeDB.fallback_font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _heat(fraction: float) -> Color:
	var scaled := clampf(fraction, 0.0, 1.0) * 4.0
	var i := mini(int(scaled), 3)
	return STOPS[i].lerp(STOPS[i + 1], scaled - i)


func _arrow(pos: Vector2, direction: Vector2i) -> void:
	var v := Vector2(direction)
	var side := Vector2(-v.y, v.x)
	var tint := Color(1.0, 1.0, 1.0, 0.60)
	draw_line(pos - v * 7, pos + v * 7, tint, 2.0, true)
	for sign_value in [-1, 1]:
		draw_line(pos + v * 7, pos + v + side * 6 * sign_value, tint, 2.0, true)


func _tile(cell: Vector2i, field: PackedInt32Array, peak: int) -> void:
	var pos := _center(cell)
	var box := Rect2(pos - Vector2(20, 20), Vector2(40, 40))
	var cost := grid.distance_at(cell, field)
	if grid.is_blocked(cell):
		draw_rect(box, Color("#24314b"))
		draw_rect(box.grow(-5), Color("#415070"))
		draw_line(pos + Vector2(-15, -14), pos + Vector2(15, -14), SUB, 2.0)
	elif cost < 0:
		draw_rect(box, Color("#351e38"))
		draw_line(pos - Vector2(5, 5), pos + Vector2(5, 5), RED, 1.5)
	else:
		draw_rect(box, _heat(float(cost) / peak))
		if numbers:
			draw_string(ThemeDB.fallback_font, pos + Vector2(-20, 6), str(cost), HORIZONTAL_ALIGNMENT_CENTER, 40, 15, TEXT)
		elif cost > 0:
			_arrow(pos, grid.direction_at(cell, field))


func _draw_board(field: PackedInt32Array) -> void:
	var peak := 1
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			peak = maxi(peak, grid.distance_at(Vector2i(x, y), field))
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			_tile(Vector2i(x, y), field, peak)
	if not numbers:
		var points := PackedVector2Array()
		for cell in grid.path_from(START, field):
			points.append(_center(cell))
		if points.size() > 1:
			draw_polyline(points, INK, 9.0, true)
			draw_polyline(points, TEXT, 4.0, true)
	for point in [START, EXIT]:
		var pos := _center(point)
		draw_circle(pos, 17, INK)
		draw_circle(pos, 14, GOLD if point == START else MINT)
		_text(pos + Vector2(-6, 6), "S" if point == START else "E", 17, INK)
	for unit in units:
		var pos := _center(unit)
		draw_circle(pos, 11, INK)
		draw_circle(pos, 8, GOLD)
		draw_circle(pos + Vector2(-2, -2), 3, TEXT)
	if not preview.is_empty():
		var pos := _center(hover)
		var tint := MINT if preview.ok else RED
		draw_rect(Rect2(pos - Vector2(19, 19), Vector2(38, 38)), tint, false, 3.0)
		if preview.reason in ["ok", "anti_block", "anti_trap"]:
			draw_rect(Rect2(pos - Vector2(15, 15), Vector2(30, 30)), INK)
			var v := Vector2(9, 0) if preview.ok else Vector2(7, 7)
			draw_line(pos - v, pos + v, tint, 3.0, true)
			draw_line(pos - v.orthogonal(), pos + v.orthogonal(), tint, 3.0, true)


func _draw_panel(field: PackedInt32Array) -> void:
	var reason: String = preview.get("reason", "")
	var tint := MINT if reason in ["", "ok"] else RED
	var cost := grid.distance_at(START, field)
	var live := grid.distance_at(START)
	draw_rect(Rect2(856, 100, 312, 546), Color("#151f37"))
	draw_rect(Rect2(856, 100, 312, 4), tint)
	_text(Vector2(880, 142), "WALL PREVIEW", 15, SUB)
	if not preview.is_empty():
		_text(Vector2(1068, 142), str(hover), 15, SUB)
	_text(Vector2(880, 185), MESSAGES.get(reason, "Hover a tile"), 28, tint)
	_text(Vector2(880, 218), HINTS.get(reason, "Test a wall before placing it."), 16)
	draw_line(Vector2(880, 248), Vector2(1144, 248), Color("#344261"))
	_text(Vector2(880, 286), "SPAWN TO EXIT", 15, SUB)
	_text(Vector2(880, 334), "No route" if cost < 0 else "%d steps" % cost, 32)
	_text(Vector2(880, 365), "Current route    %d steps" % live, 17, SUB)
	_text(Vector2(880, 399), "Units protected    %d" % units.size(), 17, GOLD)
	for i in range(132):
		draw_rect(Rect2(880 + i * 2, 435, 2, 10), _heat(i / 131.0))
	_text(Vector2(880, 469), "Near exit", 15, SUB)
	_text(Vector2(1081, 469), "Farthest", 14, SUB)
	draw_line(Vector2(880, 495), Vector2(1144, 495), Color("#344261"))
	_text(Vector2(880, 533), "TRY THE MAZE", 15, MINT)
	_text(Vector2(880, 565), "Try (3, 12) for Anti-Block.", 16)
	_text(Vector2(880, 592), "Seal the pocket at (1, 3)", 16)
	_text(Vector2(880, 617), "to test Anti-Trap.", 16)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1200, 728), INK)
	_text(Vector2(32, 60), "Flowfield Maze Guard", 34)
	_text(Vector2(448, 57), "Micky   /   Godot 4", 17, SUB)
	_text(Vector2(856, 57), "19 × 13", 18, SUB)
	draw_circle(Vector2(1065, 50), 5, MINT if running else GOLD)
	_text(Vector2(1080, 57), "Live" if running else "Paused", 19)
	var field: PackedInt32Array = preview.get("distances", PackedInt32Array())
	_draw_board(field)
	_draw_panel(field)
	_text(Vector2(32, 695), "Left click   Build       Right click   Remove       Space   Play / pause", 17)
	_text(Vector2(717, 695), "D   Arrows / steps       C   Clear       R   Reset", 17, MINT)
