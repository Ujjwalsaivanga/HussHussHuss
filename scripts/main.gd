extends Node2D

func _ready() -> void:
	var room := MainRoom.new()
	add_child(room)

	var hud := GameHUD.new()
	add_child(hud)
	hud.bind_room(room)

func _exit_tree() -> void:
	PixelArt.clear_cache()
