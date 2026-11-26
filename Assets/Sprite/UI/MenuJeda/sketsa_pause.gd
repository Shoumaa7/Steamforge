extends Node

const LEVEL := preload("res://Assets/Scenes/Level/area_1_1.tscn")


func _ready() -> void:
	_buka_pratinjau.call_deferred()


func _buka_pratinjau() -> void:
	GameState.reset_permainan()
	var level := LEVEL.instantiate()
	add_child(level)
	await get_tree().create_timer(0.6).timeout
	level.get_node("MenuJeda").buka_menu()
