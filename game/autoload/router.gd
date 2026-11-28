extends Node
## Level transitions live here so menus never have to know the world tree.

signal chapter_loaded(chapter_id: String)

var main: Node = null


func register_main(node: Node) -> void:
	main = node


func goto_chapter(chapter_key: String) -> void:
	if main == null or not main.has_method("load_chapter"):
		push_error("Router has no main scene registered")
		return
	main.call("load_chapter", chapter_key)
	chapter_loaded.emit(chapter_key)
