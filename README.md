# Flowfield Maze Guard

[简体中文](README.zh-CN.md) · Godot 4.3 · GDScript · [MIT](LICENSE) · Micky

Preview a wall before it blocks a route. One reverse breadth-first search (BFS) from the exit gives every reachable tile a distance and a direction. **Anti-Block** checks all spawns. **Anti-Trap** also checks every unit already on the board.

![The spawn can still reach the exit in 66 steps, but a wall at (1, 3) would trap the scout in the top-left pocket.](docs/preview.png)

## Try the two guards

Clone the repository and import `project.godot` for **F5**. For an existing project, copy `addons/flowfield_maze_guard/` into its `addons/` folder and keep the MIT notice. Open [demo.tscn](addons/flowfield_maze_guard/demo.tscn) and press **F6**. Enabling the editor plugin adds **Project → Tools → Open Flowfield Maze Guard Demo**. The grid also works by itself.

1. Hover over the gap at the bottom of the first divider, **(3, 12)**. The spawn loses its only route, so Anti-Block rejects the wall.
2. Hover over **(1, 3)**, just below the scout in the upper left. The white route stays open. Anti-Trap rejects the wall because the scout would be stranded.
3. Press **C** to clear the maze. Hover on the straight route to preview a detour. Left-click to build, right-click to remove. **Space** pauses movement, **D** switches between arrows and distances, and **R** restores the maze.

Coordinates start at the top left, counting from zero. The mint end of the heatmap is close to the exit. Warm tiles are farther away. Gold dots move on the committed map while the preview is visible.

## Use the grid in a scene

```gdscript
extends Node

const Grid := preload("res://addons/flowfield_maze_guard/flowfield_grid.gd")
var grid := Grid.new()
var spawns := [Vector2i(0, 1)]
var units := [Vector2i(1, 1)]

func _ready() -> void:
    grid.configure(Vector2i(5, 3), Vector2i(4, 1))
    var tile := Vector2i(2, 1)
    var check := grid.preview_block(tile, spawns, units)
    if check.ok:
        print(check.path) # Seven cells, including both ends.
        print(grid.direction_at(units[0], check.distances))
    else:
        print(check.reason)

func build(tile: Vector2i) -> bool:
    return grid.try_block(tile, spawns, units)
```

| Method | Behavior |
| --- | --- |
| `configure(size, goal, walls = [])` | Load a rectangular map. Invalid input leaves the old map intact. |
| `in_bounds(cell)`, `is_blocked(cell)` | Check the boundary and committed walls separately. |
| `distance_at(cell)`, `direction_at(cell)` | Return the step count and a cardinal unit vector. A wall, isolated tile or outside position returns `-1` and `Vector2i.ZERO`. The exit returns zero for both. |
| `path_from(cell)` | Return a shortest path including both endpoints, or an empty array. |
| `preview_block(tile, spawns, units = [])` | Return `ok`, `reason`, `path` for the first spawn and a row-major `distances` buffer. Pass the buffer as the second argument to any of the three route queries. |
| `try_block(tile, spawns, units = [])`, `remove_block(tile)` | Recheck current positions before building, or remove an existing wall. Return whether the map changed. |

Pass **every** spawn and updated unit tile on each edit. For units between tiles, include both occupied cells. Missing groups get no protection. Invalid or occupied targets return an empty preview buffer, which queries treat as the live map. A rejected route still has a candidate buffer. Check `ok` before using it.

Movement uses four equal-cost neighbors and a single exit. Ties prefer right, down, up, then left. Each flood takes O(width × height) time and space. Sample the field in constant time per unit. Recompute on tile or occupancy changes. Run the native tests from the clone with `godot --headless --path . --script res://tests/test_grid.gd`.

## Flowfield Maze Guard and TowerForge

| Feature | Flowfield Maze Guard · Free | [TowerForge · $9.99](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) |
| --- | --- | --- |
| Maze building | Try one wall at a time in a test grid | Place defenses to shape enemy routes during play |
| Path feedback | Inspect distances, directions and both placement guards | See how the maze affects a tower defense run |
| Tower synergies | No combat systems | Combine towers and compare their effects |
| Source | Standalone MIT component and F6 demo | Full editable Godot 4 project under its own license |

[Play TowerForge on itch.io](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) · Godot 4 Dynamic Maze-Building & Synergy Tower Defense Kit ($9.99)

## Six playable Godot 4 kits from Micky

- [DeckForge](https://lsk12345.itch.io/deckforge-godot4-card-battler-kit) · Roguelike deckbuilder
- [ChronoSwarm](https://lsk12345.itch.io/chronoswarm-godot4-survivor-kit) · Bullet heaven
- [TacticsForge](https://lsk12345.itch.io/tacticsforge-godot4-tactical-grid-kit) · Turn-based grid tactics
- [NodeForge](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) · Incremental skill tree
- [DungeonForge](https://lsk12345.itch.io/dungeonforge-godot4-roguelike-kit) · Twin-stick dungeon crawler
- [TowerForge](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) · Maze-building tower defense

[Compare the six kits and seven MIT add-ons](https://lsk12345.github.io/tools/godot-4-starter-kits.html#flowfield-maze-guard)
