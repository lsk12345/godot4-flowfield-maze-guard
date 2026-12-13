extends SceneTree

const Grid := preload("res://addons/flowfield_maze_guard/flowfield_grid.gd")
const Demo := preload("res://addons/flowfield_maze_guard/demo.tscn")
var errors := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		push_error(label)


func _run() -> void:
	var grid := Grid.new()
	var start := Vector2i(0, 1)
	var goal := Vector2i(4, 1)
	var middle := Vector2i(2, 1)
	_check(grid.configure(Vector2i(5, 3), goal), "Load open grid")
	_check(grid.distance_at(start) == 4, "Four steps on the middle row")
	_check(grid.direction_at(start) == Vector2i.RIGHT, "Step toward exit")
	_check(grid.direction_at(goal) == Vector2i.ZERO, "Stop at exit")
	_check(grid.path_from(goal) == [goal], "Exit is a one-cell path")
	_check(grid.distance_at(Vector2i.LEFT) == -1, "Outside map")
	_check(not grid.configure(Vector2i(5, 3), goal, [goal]), "Reject wall at exit")
	_check(grid.distance_at(start) == 4, "Preserve map on invalid reload")
	var p := grid.preview_block(middle, [start])
	_check(p.ok and p.path.size() == 7, "Six-step detour")
	_check(grid.distance_at(start, p.distances) == 6, "Read preview buffer")
	_check(grid.distance_at(start) == 4, "Hover does not commit")
	_check(not grid.try_block(middle, [start], [middle]), "Recheck moved unit")
	_check(grid.try_block(middle, [start]), "Accept detour")
	_check(grid.path_from(start) == p.path, "Preview matches committed route")
	_check(grid.remove_block(middle), "Remove obstacle")
	_check(not grid.remove_block(middle), "Second removal ignored")
	_check(grid.distance_at(start) == 4, "Restore original route")
	for tile in [start, goal, Vector2i.UP]:
		_check(not grid.try_block(tile, [start]), "Protected tile or outside")
	_check(not grid.try_block(middle, [start, Vector2i.UP]), "Bad spawn data")
	_check(not grid.try_block(middle, [start], [null]), "Bad unit data")
	# The lower row reaches the exit even when the upper pocket is closed.
	var door := Vector2i(1, 0)
	var scout := Vector2i(0, 0)
	var lower := Vector2i(0, 2)
	_check(grid.configure(Vector2i(5, 3), goal, [start]), "Load pocket")
	_check(grid.preview_block(door, [lower, scout]).reason == "anti_block", "Second spawn")
	_check(grid.preview_block(door, [lower], [lower, scout]).reason == "anti_trap", "Second unit")
	_check(not grid.try_block(door, [lower], [scout]), "Reject isolated scout")
	_check(not grid.is_blocked(door), "Rejected door stays open")
	_check(grid.try_block(door, [lower]), "Unoccupied pocket can close")
	_check(grid.path_from(scout).is_empty(), "No route from isolated cell")
	_check(grid.direction_at(scout) == Vector2i.ZERO, "Stop on isolated cell")
	# Scene smoke test, including mouse and keyboard paths.
	var demo = Demo.instantiate()
	root.add_child(demo)
	_check(demo.grid.distance_at(demo.START) == 66, "Serpentine route")
	var mouse := InputEventMouseButton.new()
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = demo._center(Vector2i(1, 3))
	demo._input(mouse)
	_check(demo.preview.reason == "anti_trap", "Pocket demo")
	mouse.position = demo._center(Vector2i(3, 12))
	demo._input(mouse)
	_check(demo.preview.reason == "anti_block", "Gap demo")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_C
	demo._input(key)
	_check(demo.grid.distance_at(demo.START) == 18, "Clear maze")
	mouse.position = demo._center(Vector2i(3, 6))
	demo._input(mouse)
	_check(demo.grid.distance_at(demo.START) == 20, "Build in scene")
	mouse.button_index = MOUSE_BUTTON_RIGHT
	demo._input(mouse)
	_check(demo.grid.distance_at(demo.START) == 18, "Remove in scene")
	key.keycode = KEY_R
	demo._input(key)
	for i in range(80):
		demo._advance()
		for unit in demo.units:
			_check(demo.grid.distance_at(unit) >= 0, "Moving unit has a route")
	demo.queue_free()
	print("Flowfield Maze Guard • %d checks, %d errors" % [checks, errors])
	quit(1 if errors else 0)
