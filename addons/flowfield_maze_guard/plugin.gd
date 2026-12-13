@tool
extends EditorPlugin

const MENU := "Open Flowfield Maze Guard Demo"


func _enter_tree() -> void:
	add_tool_menu_item(MENU, _open_demo)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU)


func _open_demo() -> void:
	EditorInterface.open_scene_from_path("res://addons/flowfield_maze_guard/demo.tscn")
