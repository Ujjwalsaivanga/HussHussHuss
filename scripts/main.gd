extends Node2D

func _ready() -> void:
	var world := HouseWorld.new()
	add_child(world)

	var tasks := TaskOverlay.new()
	add_child(tasks)
	world.bind_task_overlay(tasks)

	var hud := GameHUD.new()
	add_child(hud)
	hud.bind_world(world)

func _exit_tree() -> void:
	PixelArt.clear_cache()
