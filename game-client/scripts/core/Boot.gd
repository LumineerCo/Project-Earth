## Boot.gd
## Enter the local world only once the autoloads are ready.
## Stage 2.12 — startup
extends Node

func _ready() -> void:
	GameManager.set_state(GameManager.GameState.MAIN_MENU)
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/Game.tscn")
