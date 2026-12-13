# Flowfield Maze Guard · 流场迷宫防封路

[English](README.md) · Godot 4.3 · GDScript · [MIT 许可](LICENSE) · Micky

鼠标悬停就能试放一堵墙，提前看见路线会怎么变。从终点做一次反向广度优先搜索（BFS），即可得到全图可达格的距离和下一步方向。**Anti-Block** 检查所有出生点，**Anti-Trap** 还会逐个检查已经进场的单位。

![出生点到出口仍有一条 66 步的路，但在 (1, 3) 放墙会困住左上角的侦察兵。](docs/preview.png)

## 用两次悬停看懂防封路

克隆仓库后导入 `project.godot`，按 **F5** 即可运行。已有项目可直接复制 `addons/flowfield_maze_guard/` 到项目的 `addons/` 下，并保留 MIT 声明。打开 [demo.tscn](addons/flowfield_maze_guard/demo.tscn) 后按 **F6**。启用编辑器插件后，还可从 **项目 → 工具 → Open Flowfield Maze Guard Demo** 打开场景。网格组件可以单独使用。

1. 将鼠标移到第一道竖墙底部的缺口 **(3, 12)**。这里一旦封住，出生点就没有通往终点的路，Anti-Block 会拒绝放墙。
2. 将鼠标移到左上角侦察兵下方的出口 **(1, 3)**。白色主路线仍然畅通，但侦察兵会被困住，Anti-Trap 会拦下这次操作。
3. 按 **C** 清空迷宫，在直线上试放一堵墙，观察绕行路线。左键建墙，右键拆墙，**空格**暂停或继续移动，**D** 切换方向箭头与距离数字，**R** 恢复蛇形迷宫。

左上角坐标为 (0, 0)。薄荷绿表示靠近终点，暖色表示距离较远。预览期间，金色单位仍按已生效的地图移动。

## 接入项目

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
        print(check.path) # 含起点和终点共 7 格。
        print(grid.direction_at(units[0], check.distances))
    else:
        print(check.reason)

func build(tile: Vector2i) -> bool:
    return grid.try_block(tile, spawns, units)
```

| 方法 | 行为 |
| --- | --- |
| `configure(size, goal, walls = [])` | 加载矩形地图，传入非法参数时保留旧地图。 |
| `in_bounds(cell)`、`is_blocked(cell)` | 分别判断格子是否在边界内、是否已有墙。 |
| `distance_at(cell)`、`direction_at(cell)` | 返回最短步数和四方向单位向量。墙、不可达格或越界位置返回 `-1` 与 `Vector2i.ZERO`，终点返回零步和零向量。 |
| `path_from(cell)` | 返回包含首尾的最短路径，不可达时返回空数组。 |
| `preview_block(tile, spawns, units = [])` | 返回 `ok`、`reason`、首个出生点的 `path` 和按行存储的 `distances`。向上面三个路线查询方法传入第二个参数 `distances` 即可查询候选地图。 |
| `try_block(tile, spawns, units = [])`、`remove_block(tile)` | 按最新位置复核后建墙，或拆掉已有的墙。返回地图是否发生改变。 |

每次编辑都要传入**全部**出生点和最新的单位位置。单位跨格时可同时传入它占用的两格。省略的组不会受到保护。目标越界或被占用时，预览距离数组为空，查询会回到当前地图。因断路而拒绝时仍会返回候选距离场，使用前请先检查 `ok`。

网格采用四邻接、等步长、单终点。多条最短路等长时依次优先向右、下、上、左。每次搜索的时间与空间复杂度均为 O(宽 × 高)，单个单位查方向为常数时间。悬停格或单位占位变化时再刷新预览。仓库根目录下的原生测试命令为 `godot --headless --path . --script res://tests/test_grid.gd`。

## 免费组件与 TowerForge 完整版

| 功能 | Flowfield Maze Guard · 免费 | [TowerForge · $9.99](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) |
| --- | --- | --- |
| 动态造迷宫 | 在测试网格里逐格试放墙体 | 在塔防对局中布置防御塔，引导敌人绕行 |
| 路线反馈 | 查看距离、方向与两种防封路结果 | 在对局中观察迷宫布局如何影响防守 |
| 防御塔协同 | 不含战斗系统 | 组合不同防御塔，对比协同效果 |
| 源码与授权 | MIT 独立组件及 F6 演示 | 可编辑的完整 Godot 4 工程，按商品页许可使用 |

[前往 itch.io 试玩 TowerForge](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) · Godot 4 Dynamic Maze-Building & Synergy Tower Defense Kit ($9.99)

## Micky 的 6 套可玩 Godot 4 模板

- [DeckForge](https://lsk12345.itch.io/deckforge-godot4-card-battler-kit) · 肉鸽卡组构筑
- [ChronoSwarm](https://lsk12345.itch.io/chronoswarm-godot4-survivor-kit) · 弹幕生存
- [TacticsForge](https://lsk12345.itch.io/tacticsforge-godot4-tactical-grid-kit) · 回合制网格战棋
- [NodeForge](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) · 增量成长与技能树
- [DungeonForge](https://lsk12345.itch.io/dungeonforge-godot4-roguelike-kit) · 双摇杆地牢探索
- [TowerForge](https://lsk12345.itch.io/towerforge-godot4-tower-defense-kit) · 动态造迷宫与协同塔防

[对比 6 套模板与 7 款 MIT 插件](https://lsk12345.github.io/tools/godot-4-starter-kits.html#flowfield-maze-guard)
