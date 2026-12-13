extends Node2D
class_name RoomBase

const ROOM_WIDTH := 640
const ROOM_HEIGHT := 360
const ROOM_W := 640.0
const ROOM_H := 360.0
const FLOOR_RECT := Rect2(20.0, 142.0, 600.0, 198.0)

const ROOM_FURNITURE_DB := {
	"attic": [],
	"bedroom": [
		{"id": "bed", "tex": "res://assets/bedroom/bed.png", "pos": Vector2(192.0, 216.0), "size": Vector2(103.0, 128.0), "color": Color("#8e6c88"), "col_size": Vector2(100.0, 74.0)},
		{"id": "drawer_unit", "tex": "res://assets/bedroom/drawer_unit.png", "pos": Vector2(276.0, 166.0), "size": Vector2(43.0, 50.0), "color": Color("#7a553a"), "col_size": Vector2(42.0, 24.0)},
		{"id": "table_lamp", "tex": "res://assets/bedroom/table_lamp.png", "parent_id": "drawer_unit", "local_offset": Vector2(0.0, -30.0), "size": Vector2(22.0, 36.0), "color": Color("#e0b86c"), "no_shadow": true, "no_collision": true},
		{"id": "miniature_showcase", "tex": "res://assets/bedroom/miniature_showcase.png", "pos": Vector2(346.0, 188.0), "size": Vector2(62.0, 96.0), "color": Color("#6e5042"), "col_size": Vector2(60.0, 46.0)},
		{"id": "dresser", "tex": "res://assets/bedroom/dresser.png", "pos": Vector2(562.0, 176.0), "size": Vector2(119.0, 70.0), "color": Color("#7b563c"), "col_size": Vector2(116.0, 34.0)},
	],
	"living": [
		{"id": "log_basket", "tex": "res://assets/living/log_basket.png", "pos": Vector2(254.0, 156.0), "size": Vector2(32.0, 30.0), "color": Color("#6d4c3d"), "col_size": Vector2(32.0, 14.0)},
		{"id": "floor_lamp", "tex": "res://assets/living/floor_lamp.png", "pos": Vector2(384.0, 156.0), "size": Vector2(26.0, 78.0), "color": Color("#d9b46c"), "col_size": Vector2(24.0, 14.0)},
		{"id": "cupboard_box", "tex": "res://assets/living/cupboard_box.png", "pos": Vector2(512.0, 168.0), "size": Vector2(53.0, 98.0), "color": Color("#78523a"), "col_size": Vector2(52.0, 26.0)},
		{"id": "drawer_cabinet", "tex": "res://assets/living/drawer_cabinet.png", "pos": Vector2(46.0, 244.0), "size": Vector2(28.0, 56.0), "color": Color("#6e4c36"), "col_size": Vector2(28.0, 20.0)},
		{"id": "tall_plant", "tex": "res://assets/living/tall_plant.png", "pos": Vector2(592.0, 246.0), "size": Vector2(33.0, 70.0), "color": Color("#4a7c59"), "col_size": Vector2(30.0, 22.0)},
		{"id": "sofa", "tex": "res://assets/living/sofa.png", "pos": Vector2(150.0, 324.0), "size": Vector2(147.0, 62.0), "color": Color("#c26d46"), "col_size": Vector2(144.0, 30.0)},
		{"id": "coffee_table", "tex": "res://assets/living/coffee_table.png", "pos": Vector2(468.0, 320.0), "size": Vector2(70.0, 44.0), "color": Color("#8b5a3c"), "col_size": Vector2(68.0, 22.0)},
	],
	"kitchen": [
		{"id": "fridge", "tex": "res://assets/kitchen/fridge.png", "pos": Vector2(152.0, 172.0), "size": Vector2(68.0, 74.0), "color": Color("#b8c4cc"), "col_size": Vector2(68.0, 30.0)},
		{"id": "counter", "tex": "res://assets/kitchen/counter.png", "pos": Vector2(368.0, 176.0), "size": Vector2(276.0, 72.0), "color": Color("#9c7858"), "col_size": Vector2(276.0, 34.0)},
	],
}

@export var room_id: String = "attic"
@export var room_title: String = "Attic"
@export var default_spawn: Vector2 = Vector2(438.0, 198.0)
@export var default_facing: Vector2 = Vector2.LEFT

var _floor_furniture_nodes: Array[Node2D] = []
var _sort_entities: Array[Node2D] = []
var _exits: Array[Dictionary] = []
var _exit_areas: Array[Dictionary] = []
var _backdrop: Node2D
var _interactables_layer: Node2D
var _hud_layer: CanvasLayer
var _room_label: Label
var _objective_label: Label
var _prompt_label: Label
var _inv_slot_panel: PanelContainer
var _inv_slot_icon: TextureRect
var _inv_slot_tag: Label
var _dialogue_panel: PanelContainer
var _speaker_label: Label
var _dialogue_label: Label
var _dialogue_timer: float = 0.0
var _inv_anim_time: float = 0.0
var _inv_tex_1: Texture2D
var _inv_tex_4: Texture2D
var _inv_tex_5: Texture2D
var _inv_tex_broom: Texture2D
var _inv_tex_chit: Texture2D
var _inv_tex_paper: Texture2D
var _inv_tex_tassel: Texture2D
var _inv_tex_dream_half: Texture2D
var _inv_tex_dream_full: Texture2D
var _bag_panel: PanelContainer
var _bag_items_box: VBoxContainer
var _bag_combine_btn: Button
var _missing_assets: Array[String] = []
var _gravity_tween: Tween
var _shake_timer: float = 0.0
var _shake_duration: float = 0.28
var _shake_amp: float = 4.0
var _is_restoring: bool = false
var _modal_open: bool = false
var _flicker_sfx_timer: float = 180.0
var _warning_cutscene_active: bool = false

@onready var room_world: Node2D = $RoomWorld
@onready var player: Player = $Player
@onready var cat: Cat = $Cat
@onready var cam: Camera2D = $Camera2D


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _play_sfx(category: String, clip: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlaySFX"):
		am.PlaySFX(category, clip)


func _ensure_music_started() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.get("_current_music_state") == "stop":
		var sa := get_node_or_null("/root/StoryAudio")
		if sa != null and sa.has_method("on_game_start"):
			sa.on_game_start()
		elif am.has_method("PlayMusic"):
			am.PlayMusic("calm")


func get_room_id() -> String:
	return room_id


func get_floor_furniture_nodes() -> Array[Node2D]:
	return _floor_furniture_nodes


func register_sort_entity(node: Node2D) -> void:
	if node != null and not _sort_entities.has(node):
		_sort_entities.append(node)


func screen_to_room_local(screen_pos: Vector2) -> Vector2:
	if room_world == null:
		return screen_pos
	return room_world.get_global_transform_with_canvas().affine_inverse() * screen_pos


func get_room_mouse_pos() -> Vector2:
	if room_world == null:
		return get_global_mouse_position()
	return room_world.get_local_mouse_position()


func get_walkable_world_rect() -> Rect2:
	if room_world == null:
		return FLOOR_RECT
	var tl := room_world.to_global(FLOOR_RECT.position)
	var br := room_world.to_global(FLOOR_RECT.end)
	var min_x := minf(tl.x, br.x)
	var min_y := minf(tl.y, br.y)
	var max_x := maxf(tl.x, br.x)
	var max_y := maxf(tl.y, br.y)
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))


func set_modal_open(open: bool) -> void:
	_modal_open = open
	if player != null:
		player.movement_locked = open


func _on_warning_diary_closed() -> void:
	_start_warning_cutscene(false)


func _start_warning_cutscene(debug: bool) -> void:
	if _warning_cutscene_active:
		return
	var gs := _get_game_state()
	if gs == null or bool(gs.cutscene_warning_played):
		return
	if not debug and not bool(gs.warning_read):
		return
	if debug:
		gs.warning_read = true

	_close_open_panels_for_cutscene()
	var cutscene := WarningCutscene.new()
	add_child(cutscene)
	cutscene.finished.connect(func() -> void: _warning_cutscene_active = false)
	if cutscene.start(self):
		_warning_cutscene_active = true
	else:
		cutscene.queue_free()


func _close_open_panels_for_cutscene() -> void:
	for child in get_children():
		if not child is CanvasLayer or not (child as CanvasLayer).visible:
			continue
		if child.has_method("close_task"):
			child.call("close_task")
		elif child.has_method("close_panel"):
			child.call("close_panel")
	if _dialogue_panel != null:
		_dialogue_panel.visible = false


func get_inventory_slot_screen_center() -> Vector2:
	if _inv_slot_panel == null:
		return Vector2(610.0, 26.0)
	return _inv_slot_panel.position + _inv_slot_panel.size * 0.5


func play_fly_to_inventory(from_screen_pos: Vector2, tex: Texture2D, start_scale: Vector2, on_arrived: Callable = Callable()) -> void:
	if _hud_layer == null or tex == null:
		if on_arrived.is_valid():
			on_arrived.call()
		return

	var fly := Sprite2D.new()
	fly.texture = tex
	fly.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fly.position = from_screen_pos
	fly.scale = start_scale
	fly.z_index = 90
	_hud_layer.add_child(fly)

	var target_pos := get_inventory_slot_screen_center()
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(fly, "position", target_pos, 0.42)
	tw.tween_property(fly, "scale", Vector2(0.16, 0.16), 0.42)
	tw.finished.connect(func() -> void:
		if is_instance_valid(fly):
			fly.queue_free()
		if _inv_slot_panel != null:
			_inv_slot_panel.pivot_offset = _inv_slot_panel.size * 0.5
			var pop := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_inv_slot_panel.scale = Vector2(1.18, 1.18)
			pop.tween_property(_inv_slot_panel, "scale", Vector2.ONE, 0.22)
		if on_arrived.is_valid():
			on_arrived.call()
	)


func _setup_room_common() -> void:
	_backdrop = Node2D.new()
	_backdrop.name = "Backdrop"
	_backdrop.z_index = -10
	_backdrop.draw.connect(func() -> void: _draw_backdrop(_backdrop))
	room_world.add_child(_backdrop)
	room_world.move_child(_backdrop, 0)

	_interactables_layer = Node2D.new()
	_interactables_layer.name = "Interactables"
	room_world.add_child(_interactables_layer)

	_build_wall_colliders()
	_build_exit_areas()
	_build_furniture_from_db()
	_build_minimal_hud()

	var gs := _get_game_state()
	if gs != null:
		if not gs.gravity_restored.is_connected(restore_gravity):
			gs.gravity_restored.connect(restore_gravity)
		if not gs.inventory_changed.is_connected(_refresh_inventory_slot):
			gs.inventory_changed.connect(_refresh_inventory_slot)
		if not gs.held_item_changed.is_connected(_on_held_item_changed_hud):
			gs.held_item_changed.connect(_on_held_item_changed_hud)
		if not gs.objective_changed.is_connected(_on_objective_changed):
			gs.objective_changed.connect(_on_objective_changed)
		if not gs.dialogue_requested.is_connected(_show_dialogue):
			gs.dialogue_requested.connect(_show_dialogue)
		if not gs.warning_diary_closed.is_connected(_on_warning_diary_closed):
			gs.warning_diary_closed.connect(_on_warning_diary_closed)

	var flipped := _is_flipped()
	_apply_room_flip_immediate(flipped)

	var local_spawn := _resolve_spawn_pos()
	var world_spawn := room_world.to_global(local_spawn)
	if player != null:
		player.global_position = world_spawn
		player.set_facing(default_facing)
		register_sort_entity(player)
		for m in player.missing_assets:
			if not _missing_assets.has(m):
				_missing_assets.append(m)

	if cat != null:
		cat.target = player
		cat.walk_bounds = _cat_bounds_from_walkable()
		var cat_offset := Vector2(32.0, 6.0 if not flipped else -6.0)
		cat.global_position = _clamp_to_walkable(world_spawn + cat_offset)
		cat.reset_trail()
		register_sort_entity(cat)
		for m in cat.missing_assets:
			if not _missing_assets.has(m):
				_missing_assets.append(m)

	_refresh_inventory_slot()
	_update_y_sort()
	_ensure_music_started()


func _is_flipped() -> bool:
	var gs := _get_game_state()
	return gs.is_gravity_flipped() if gs != null else true


func _apply_room_flip_immediate(flipped: bool) -> void:
	if room_world == null:
		return
	if flipped:
		room_world.position = Vector2(0, ROOM_HEIGHT)
		room_world.scale = Vector2(1.0, -1.0)
	else:
		room_world.position = Vector2.ZERO
		room_world.scale = Vector2.ONE
	if cat != null:
		cat.walk_bounds = _cat_bounds_from_walkable()


func _set_room_colliders_disabled(disabled: bool) -> void:
	if room_world == null:
		return
	for child in room_world.get_children():
		if child is CollisionObject2D:
			for sub in child.get_children():
				if sub is CollisionShape2D:
					(sub as CollisionShape2D).disabled = disabled


func restore_gravity() -> void:
	if _is_restoring or room_world == null:
		return
	if is_equal_approx(room_world.scale.y, 1.0) and is_equal_approx(room_world.position.y, 0.0):
		return

	_is_restoring = true
	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_gravity_restored"):
		sa.on_gravity_restored()
	else:
		_play_sfx("story", "gravity_restore")
	if _gravity_tween != null and _gravity_tween.is_valid():
		_gravity_tween.kill()

	_set_room_colliders_disabled(true)
	if player != null:
		player.velocity = Vector2.ZERO
		player.movement_locked = true
	if cat != null:
		cat.set_process(false)
		cat.reset_trail()

	# Player's 16x10 foot collider spans [y - 10, y], so reflecting across 180 maps y -> 370 - y.
	var target_player_y := clampf(
		float(ROOM_HEIGHT) - player.position.y + 10.0,
		FLOOR_RECT.position.y + 10.0,
		FLOOR_RECT.end.y
	) if player != null else 200.0
	var target_cat_y := clampf(
		float(ROOM_HEIGHT) - cat.position.y,
		FLOOR_RECT.position.y + 6.0,
		FLOOR_RECT.end.y - 8.0
	) if cat != null else 206.0

	_gravity_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_gravity_tween.tween_property(room_world, "scale:y", 1.0, 1.2)
	_gravity_tween.tween_property(room_world, "position:y", 0.0, 1.2)
	_gravity_tween.tween_method(func(t: float) -> void:
		var envelope := sin(PI * t)
		room_world.position.x = (sin(t * TAU * 6.0) * 4.0 + sin(t * TAU * 11.0) * 2.0) * envelope
		room_world.rotation = sin(t * TAU * 4.0) * envelope * 0.022
	, 0.0, 1.0, 1.2)
	if player != null:
		_gravity_tween.tween_property(player, "position:y", target_player_y, 1.2)
	if cat != null:
		_gravity_tween.tween_property(cat, "position:y", target_cat_y, 1.2)

	_gravity_tween.finished.connect(func() -> void:
		room_world.scale = Vector2.ONE
		room_world.position = Vector2.ZERO
		room_world.rotation = 0.0
		_set_room_colliders_disabled(false)
		if player != null and not _modal_open:
			player.movement_locked = false
		if cat != null:
			cat.walk_bounds = _cat_bounds_from_walkable()
			cat.reset_trail()
			cat.set_process(true)
		_is_restoring = false
		_shake_timer = _shake_duration
		_update_y_sort()
	)


func _cat_bounds_from_walkable() -> Rect2:
	var wr := get_walkable_world_rect()
	return Rect2(wr.position + Vector2(8.0, 8.0), wr.size - Vector2(16.0, 14.0))


func _resolve_spawn_pos() -> Vector2:
	var gs := _get_game_state()
	if gs != null and not String(gs.spawn_tag).is_empty():
		for ex in _exits:
			if String(ex.get("spawn_tag", "")) == String(gs.spawn_tag):
				return ex.get("spawn_pos", default_spawn)
	return default_spawn


func _clamp_to_walkable(world_pos: Vector2) -> Vector2:
	var wr := get_walkable_world_rect()
	return Vector2(
		clampf(world_pos.x, wr.position.x + 14.0, wr.end.x - 14.0),
		clampf(world_pos.y, wr.position.y + 10.0, wr.end.y - 6.0)
	)


func _build_furniture_from_db() -> void:
	var specs: Array = ROOM_FURNITURE_DB.get(room_id, [])
	var created_by_id: Dictionary = {}

	for spec in specs:
		var tex_path := String(spec["tex"])
		var tex := Player._load_tex(tex_path)
		if tex == null and not _missing_assets.has(tex_path):
			_missing_assets.append(tex_path)

		var sz: Vector2 = Vector2(tex.get_width(), tex.get_height()) if tex != null else Vector2(spec.get("size", Vector2(40, 40)))
		var parent_id := String(spec.get("parent_id", ""))

		if not parent_id.is_empty() and created_by_id.has(parent_id):
			var parent_node: Node2D = created_by_id[parent_id]
			var child_spr := Sprite2D.new()
			child_spr.name = String(spec["id"])
			child_spr.texture = tex if tex != null else Player._create_placeholder_tex(int(sz.x), int(sz.y), spec.get("color", Color("#7c5c46")))
			child_spr.flip_v = false
			var local_off: Vector2 = spec.get("local_offset", Vector2.ZERO)
			child_spr.position = Vector2(0.0, -sz.y * 0.5) + local_off
			parent_node.add_child(child_spr)
			continue

		var body := StaticBody2D.new()
		body.name = "Prop_" + String(spec["id"])
		body.position = spec["pos"]
		body.collision_layer = 1
		body.collision_mask = 1

		if not bool(spec.get("no_shadow", false)):
			var shadow := Sprite2D.new()
			shadow.z_as_relative = false
			shadow.z_index = -5
			shadow.texture = Player._create_oval_shadow_tex(int(roundf(sz.x * 0.86)), 10, 0.25)
			shadow.position = Vector2.ZERO
			body.add_child(shadow)

		var spr := Sprite2D.new()
		spr.texture = tex if tex != null else Player._create_placeholder_tex(int(sz.x), int(sz.y), spec.get("color", Color("#7c5c46")))
		spr.flip_v = false
		spr.position = Vector2(0.0, -sz.y * 0.5)
		body.add_child(spr)

		if not bool(spec.get("no_collision", false)):
			var col_sz: Vector2 = spec.get("col_size", Vector2(maxf(12.0, sz.x * 0.78), clampf(sz.y * 0.35, 10.0, 26.0)))
			var col_shape := RectangleShape2D.new()
			col_shape.size = col_sz
			var col := CollisionShape2D.new()
			col.shape = col_shape
			col.position = Vector2(0.0, -col_sz.y * 0.5)
			body.add_child(col)

		room_world.add_child(body)
		created_by_id[String(spec["id"])] = body
		_floor_furniture_nodes.append(body)
		register_sort_entity(body)


func _build_wall_colliders() -> void:
	var bounds := StaticBody2D.new()
	bounds.name = "RoomBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 1
	room_world.add_child(bounds)

	var walls := [
		Rect2(0.0, 0.0, ROOM_W, FLOOR_RECT.position.y),
		Rect2(0.0, FLOOR_RECT.end.y, ROOM_W, ROOM_H - FLOOR_RECT.end.y),
		Rect2(0.0, 0.0, FLOOR_RECT.position.x, ROOM_H),
		Rect2(FLOOR_RECT.end.x, 0.0, ROOM_W - FLOOR_RECT.end.x, ROOM_H),
	]
	for wrect in walls:
		var shape := RectangleShape2D.new()
		shape.size = wrect.size
		var col := CollisionShape2D.new()
		col.shape = shape
		col.position = wrect.position + wrect.size * 0.5
		bounds.add_child(col)


func _build_exit_areas() -> void:
	_exit_areas.clear()
	for ex in _exits:
		var area := Area2D.new()
		area.name = "Exit_" + String(ex["target_room"])
		area.position = ex["pos"]
		area.collision_layer = 2
		area.collision_mask = 1
		area.monitoring = true
		area.monitorable = true

		var shape := CircleShape2D.new()
		shape.radius = float(ex.get("radius", 36.0))
		var col := CollisionShape2D.new()
		col.shape = shape
		area.add_child(col)

		_interactables_layer.add_child(area)
		_exit_areas.append({"area": area, "data": ex})


func _build_minimal_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	_inv_tex_1 = Player._load_tex("res://assets/items/torch_1.png")
	_inv_tex_4 = Player._load_tex("res://assets/items/torch_4.png")
	_inv_tex_5 = Player._load_tex("res://assets/items/torch_5.png")
	_inv_tex_broom = Player._load_tex("res://assets/attic/broom_0.png")
	_inv_tex_chit = Player._load_tex("res://assets/attic/chit.png")
	_inv_tex_paper = _inv_tex_chit
	_inv_tex_tassel = Player._load_tex("res://assets/items/tassel.png")
	_inv_tex_dream_half = Player._load_tex("res://assets/bedroom/dreamcatcher.png")
	_inv_tex_dream_full = Player._load_tex("res://assets/bedroom/dreamcatcher_detailed.png")

	_room_label = Label.new()
	_room_label.position = Vector2(8.0, 6.0)
	_room_label.add_theme_font_size_override("font_size", 9)
	_room_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80, 0.85))
	_hud_layer.add_child(_room_label)

	_objective_label = Label.new()
	_objective_label.position = Vector2(8.0, 18.0)
	_objective_label.add_theme_font_size_override("font_size", 9)
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.58, 0.92))
	_hud_layer.add_child(_objective_label)

	# Inventory Slot (top-right, unflipped)
	_inv_slot_panel = PanelContainer.new()
	_inv_slot_panel.name = "InventorySlot"
	_inv_slot_panel.position = Vector2(592.0, 6.0)
	_inv_slot_panel.size = Vector2(40.0, 44.0)
	_inv_slot_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inv_slot_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_inv_slot_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_inv_slot_panel.gui_input.connect(_on_inventory_slot_gui_input)
	var slot_style := StyleBoxFlat.new()
	slot_style.bg_color = Color(0.08, 0.07, 0.12, 0.86)
	slot_style.border_color = Color(0.55, 0.44, 0.34, 0.95)
	slot_style.set_border_width_all(2)
	slot_style.set_corner_radius_all(5)
	_inv_slot_panel.add_theme_stylebox_override("panel", slot_style)
	_hud_layer.add_child(_inv_slot_panel)

	var slot_vbox := VBoxContainer.new()
	slot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_inv_slot_panel.add_child(slot_vbox)

	_inv_slot_icon = TextureRect.new()
	_inv_slot_icon.custom_minimum_size = Vector2(28.0, 28.0)
	_inv_slot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inv_slot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_inv_slot_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	slot_vbox.add_child(_inv_slot_icon)

	_inv_slot_tag = Label.new()
	_inv_slot_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inv_slot_tag.add_theme_font_size_override("font_size", 7)
	_inv_slot_tag.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72, 0.9))
	_inv_slot_tag.text = "Empty"
	slot_vbox.add_child(_inv_slot_tag)

	# Bag drawer (toggled with B or clicking the top-right slot)
	_bag_panel = PanelContainer.new()
	_bag_panel.name = "BagPanel"
	_bag_panel.position = Vector2(468.0, 54.0)
	_bag_panel.custom_minimum_size = Vector2(164.0, 0.0)
	_bag_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bag_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_bag_panel.visible = false
	var bag_style := StyleBoxFlat.new()
	bag_style.bg_color = Color(0.08, 0.07, 0.12, 0.94)
	bag_style.border_color = Color(0.68, 0.54, 0.36, 0.95)
	bag_style.set_border_width_all(2)
	bag_style.set_corner_radius_all(5)
	bag_style.content_margin_left = 6.0
	bag_style.content_margin_right = 6.0
	bag_style.content_margin_top = 5.0
	bag_style.content_margin_bottom = 6.0
	_bag_panel.add_theme_stylebox_override("panel", bag_style)
	_hud_layer.add_child(_bag_panel)

	var bag_vbox := VBoxContainer.new()
	bag_vbox.add_theme_constant_override("separation", 4)
	_bag_panel.add_child(bag_vbox)

	var bag_title := Label.new()
	bag_title.text = "Bag [B]"
	bag_title.add_theme_font_size_override("font_size", 8)
	bag_title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62, 0.95))
	bag_vbox.add_child(bag_title)

	_bag_items_box = VBoxContainer.new()
	_bag_items_box.add_theme_constant_override("separation", 3)
	bag_vbox.add_child(_bag_items_box)

	_bag_combine_btn = Button.new()
	_bag_combine_btn.text = "Join Tassel + Dreamcatcher"
	_bag_combine_btn.add_theme_font_size_override("font_size", 8)
	_bag_combine_btn.visible = false
	_bag_combine_btn.pressed.connect(_on_bag_combine_pressed)
	bag_vbox.add_child(_bag_combine_btn)

	_prompt_label = Label.new()
	_prompt_label.position = Vector2(140.0, 338.0)
	_prompt_label.size = Vector2(360.0, 16.0)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 9)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55, 0.95))
	_prompt_label.visible = false
	_hud_layer.add_child(_prompt_label)

	# Dialogue box (bottom-center, unflipped)
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.name = "DialoguePanel"
	_dialogue_panel.position = Vector2(70.0, 266.0)
	_dialogue_panel.size = Vector2(500.0, 68.0)
	_dialogue_panel.visible = false
	var dlg_style := StyleBoxFlat.new()
	dlg_style.bg_color = Color(0.08, 0.06, 0.11, 0.92)
	dlg_style.border_color = Color(0.68, 0.52, 0.38, 1.0)
	dlg_style.set_border_width_all(2)
	dlg_style.set_corner_radius_all(6)
	dlg_style.set_content_margin_all(6)
	_dialogue_panel.add_theme_stylebox_override("panel", dlg_style)
	_hud_layer.add_child(_dialogue_panel)

	var dlg_vbox := VBoxContainer.new()
	_dialogue_panel.add_child(dlg_vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 8)
	_speaker_label.add_theme_color_override("font_color", Color(0.98, 0.80, 0.45))
	dlg_vbox.add_child(_speaker_label)

	_dialogue_label = Label.new()
	_dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_label.add_theme_font_size_override("font_size", 8)
	_dialogue_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	dlg_vbox.add_child(_dialogue_label)

	_update_room_label()
	var gs := _get_game_state()
	_on_objective_changed(String(gs.objective_text) if gs != null else "Explore the house.")


func _on_objective_changed(text: String) -> void:
	if _objective_label != null:
		_objective_label.text = "Objective: " + text


func _on_held_item_changed_hud(_item_id: String) -> void:
	_refresh_inventory_slot()


func _refresh_inventory_slot() -> void:
	if _inv_slot_icon == null or _inv_slot_tag == null:
		return
	var gs := _get_game_state()
	if gs == null:
		_inv_slot_icon.texture = null
		_inv_slot_tag.text = "Empty"
		return
	var held := String(gs.held_item)
	if held == "dreamcatcher_restored" or (held.is_empty() and gs.has_item("dreamcatcher_restored")):
		_inv_slot_icon.texture = _inv_tex_dream_full
		_inv_slot_tag.text = "Dream"
	elif held == "dreamcatcher_incomplete" or (held.is_empty() and gs.has_item("dreamcatcher_incomplete")):
		_inv_slot_icon.texture = _inv_tex_dream_half
		_inv_slot_tag.text = "Half"
	elif held == "tassel" or (held.is_empty() and gs.has_item("tassel")):
		_inv_slot_icon.texture = _inv_tex_tassel
		_inv_slot_tag.text = "Tassel"
	elif held == "code_paper" or (held.is_empty() and gs.has_item("code_paper")):
		_inv_slot_icon.texture = _inv_tex_paper
		_inv_slot_tag.text = "Code"
	elif held == "sink_note" or (held.is_empty() and gs.has_item("sink_note")):
		_inv_slot_icon.texture = _inv_tex_paper
		_inv_slot_tag.text = "Note"
	elif held == "torch_lit" or (held.is_empty() and gs.has_item("torch_lit")):
		_inv_slot_icon.texture = _inv_tex_4
		_inv_slot_tag.text = "Lit"
	elif held == "torch_unlit" or (held.is_empty() and gs.has_item("torch_unlit")):
		_inv_slot_icon.texture = _inv_tex_1
		_inv_slot_tag.text = "Torch"
	elif not bool(gs.lamp_puzzle_solved) and gs.has_item("chit_riddle"):
		_inv_slot_icon.texture = _inv_tex_chit
		_inv_slot_tag.text = "Riddle"
	elif held == "clean_broom" or gs.has_item("clean_broom"):
		_inv_slot_icon.texture = _inv_tex_broom
		_inv_slot_tag.text = "Broom"
	else:
		_inv_slot_icon.texture = null
		_inv_slot_tag.text = "Empty"
	_refresh_bag_panel()


func _get_item_display_name(item_id: String) -> String:
	match item_id:
		"dreamcatcher_restored":
			return "Whole Dreamcatcher"
		"dreamcatcher_incomplete":
			return "Half Dreamcatcher"
		"tassel":
			return "Crimson Tassel"
		"code_paper":
			return "Table Code (7392)"
		"sink_note":
			return "Sink Note"
		"torch_lit":
			return "Lit Firestick"
		"torch_unlit":
			return "Firestick"
		"chit_riddle":
			return "Chit Riddle"
		"clean_broom":
			return "Broom"
	return item_id


func _get_item_icon_tex(item_id: String) -> Texture2D:
	match item_id:
		"dreamcatcher_restored":
			return _inv_tex_dream_full
		"dreamcatcher_incomplete":
			return _inv_tex_dream_half
		"tassel":
			return _inv_tex_tassel
		"code_paper", "sink_note", "chit_riddle":
			return _inv_tex_chit
		"torch_lit":
			return _inv_tex_4
		"torch_unlit":
			return _inv_tex_1
		"clean_broom":
			return _inv_tex_broom
	return null


func _refresh_bag_panel() -> void:
	if _bag_panel == null or _bag_items_box == null or _bag_combine_btn == null:
		return
	for child in _bag_items_box.get_children():
		child.queue_free()
	var gs := _get_game_state()
	if gs == null:
		_bag_combine_btn.visible = false
		return
	var items: Array = gs.inventory
	if items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "(Empty)"
		empty_lbl.add_theme_font_size_override("font_size", 7)
		empty_lbl.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68, 0.8))
		_bag_items_box.add_child(empty_lbl)
	else:
		var held := String(gs.held_item)
		for raw_id in items:
			var item_id := String(raw_id)
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 7)
			btn.icon = _get_item_icon_tex(item_id)
			btn.expand_icon = true
			var prefix := "> " if item_id == held else ""
			btn.text = prefix + _get_item_display_name(item_id)
			btn.pressed.connect(_on_bag_item_selected.bind(item_id))
			_bag_items_box.add_child(btn)
	_bag_combine_btn.visible = gs.has_item("dreamcatcher_incomplete") and gs.has_item("tassel")


func _toggle_bag_panel() -> void:
	if _bag_panel == null:
		return
	_bag_panel.visible = not _bag_panel.visible
	_play_sfx("ui", "interact")
	if _bag_panel.visible:
		_refresh_bag_panel()


func _on_bag_item_selected(item_id: String) -> void:
	var gs := _get_game_state()
	if gs == null:
		return
	gs.set_held_item(item_id)
	_play_sfx("ui", "interact")


func _on_bag_combine_pressed() -> void:
	var gs := _get_game_state()
	if gs != null:
		_combine_dreamcatcher(gs)


func _combine_dreamcatcher(gs: Node) -> bool:
	if gs == null:
		return false
	if not (gs.has_item("dreamcatcher_incomplete") and gs.has_item("tassel")):
		return false
	gs.remove_item("dreamcatcher_incomplete")
	gs.remove_item("tassel")
	gs.dreamcatcher_restored = true
	gs.add_item("dreamcatcher_restored")
	gs.set_held_item("dreamcatcher_restored")
	_play_sfx("ui", "success")
	gs.set_objective("Hang the whole Dreamcatcher on the Bedroom wall!")
	gs.say("Girl", "Joined the crimson tassel with Mom's dreamcatcher! The whole dreamcatcher is ready!")
	if _bag_panel != null:
		_bag_panel.visible = false
	return true


func _on_inventory_slot_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	var gs := _get_game_state()
	if gs == null:
		return
	if _on_inventory_item_clicked(gs):
		_inv_slot_panel.accept_event()
		return
	if gs.inventory.size() > 1 or gs.has_item("dreamcatcher_incomplete") or gs.has_item("tassel") or gs.has_item("dreamcatcher_restored"):
		_inv_slot_panel.accept_event()
		_toggle_bag_panel()
		return
	if bool(gs.lamp_puzzle_solved) or not gs.has_item("chit_riddle"):
		return
	_inv_slot_panel.accept_event()
	_play_sfx("ui", "interact")
	_show_dialogue("Chit Riddle", String(gs.get("RIDDLE_TEXT")))


func _show_dialogue(speaker: String, line: String) -> void:
	if _dialogue_panel == null:
		return
	_speaker_label.text = speaker
	_dialogue_label.text = line
	_dialogue_panel.visible = true
	_dialogue_timer = -1.0 if speaker == "Chit Riddle" else (8.0 if "\n" in line else 4.2)


func _update_room_label() -> void:
	if _room_label == null:
		return
	var grav_txt := "Gravity: Flipped" if _is_flipped() else "Gravity: Normal"
	_room_label.text = "%s | %s" % [room_title, grav_txt]


func _update_y_sort() -> void:
	for entity in _sort_entities:
		if entity != null and is_instance_valid(entity):
			entity.z_as_relative = false
			entity.z_index = clampi(int(roundf(entity.global_position.y)), 1, 390)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_inv_anim_time += dt
	_update_room_label()
	_update_y_sort()

	var gs := _get_game_state()
	if gs != null and (String(gs.held_item) == "torch_lit" or (String(gs.held_item).is_empty() and gs.has_item("torch_lit"))) and _inv_slot_icon != null:
		var idx := int(floor(_inv_anim_time * 8.0)) % 2
		_inv_slot_icon.texture = _inv_tex_4 if idx == 0 else _inv_tex_5

	if gs != null and bool(gs.lamp_puzzle_solved) and _speaker_label != null and _speaker_label.text == "Chit Riddle":
		_dialogue_panel.visible = false

	if _dialogue_panel != null and _dialogue_panel.visible:
		if _dialogue_timer > 0.0:
			_dialogue_timer -= dt
			if _dialogue_timer <= 0.0:
				_dialogue_panel.visible = false

	_flicker_sfx_timer -= dt
	if _flicker_sfx_timer <= 0.0:
		_flicker_sfx_timer = 180.0
		_play_sfx("world", "light_flicker")

	if _shake_timer > 0.0 and cam != null:
		_shake_timer = maxf(0.0, _shake_timer - dt)
		var t := _shake_timer / _shake_duration
		var amp := _shake_amp * t
		cam.offset = Vector2(
			roundf(sin(_shake_timer * 75.0) * amp),
			roundf(cos(_shake_timer * 90.0) * amp)
		)
		if _shake_timer <= 0.0:
			cam.offset = Vector2.ZERO

	if _prompt_label == null or player == null:
		return
	if _modal_open or (_dialogue_panel != null and _dialogue_panel.visible):
		_prompt_label.visible = false
		return

	var custom := _get_room_interactable()
	if not custom.is_empty():
		_prompt_label.visible = true
		_prompt_label.text = String(custom["label"])
		return

	var nearby := _get_nearby_exit()
	if nearby.is_empty():
		_prompt_label.visible = false
	else:
		_prompt_label.visible = true
		_prompt_label.text = String(nearby["label"])


func _unhandled_input(event: InputEvent) -> void:
	var debug_cutscene_key: bool = event is InputEventKey and (event as InputEventKey).keycode == KEY_V
	if _modal_open and not debug_cutscene_key:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var gs := _get_game_state()
		if event.keycode == KEY_V:
			_start_warning_cutscene(true)
			return
		if event.keycode == KEY_B:
			_toggle_bag_panel()
			return
		if event.keycode == KEY_ESCAPE and _bag_panel != null and _bag_panel.visible:
			_bag_panel.visible = false
			return
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			if _dialogue_panel != null and _dialogue_panel.visible:
				_dialogue_panel.visible = false
				_play_sfx("ui", "interact")
				return
		if event.keycode == KEY_E:
			var custom := _get_room_interactable()
			if not custom.is_empty():
				_on_room_interact(custom)
				return
			var nearby := _get_nearby_exit()
			if not nearby.is_empty() and gs != null:
				_play_exit_sfx(nearby)
				gs.change_room(String(nearby["target_room"]), String(nearby.get("target_tag", "")))
		elif event.keycode == KEY_G and gs != null:
			if int(gs.story_step) < 4:
				gs.set_story_step(4)
			else:
				gs.set_story_step(0)
				_apply_room_flip_immediate(true)
				if player != null:
					player.position.y = clampf(float(ROOM_HEIGHT) - player.position.y + 10.0, 30.0, 218.0)
				if cat != null:
					cat.position.y = clampf(float(ROOM_HEIGHT) - cat.position.y, 28.0, 212.0)
					cat.reset_trail()
		elif event.keycode == KEY_1 and gs != null:
			_play_sfx("ui", "interact")
			gs.change_room("attic", "")
		elif event.keycode == KEY_2 and gs != null:
			_play_sfx("ui", "interact")
			gs.change_room("bedroom", "")
		elif event.keycode == KEY_3 and gs != null:
			_play_sfx("ui", "interact")
			gs.change_room("living", "")
		elif event.keycode == KEY_4 and gs != null:
			_play_sfx("ui", "interact")
			gs.change_room("kitchen", "")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_room_click(get_room_mouse_pos())


func _play_exit_sfx(exit_data: Dictionary) -> void:
	var target := String(exit_data.get("target_room", ""))
	if (room_id == "attic" and target == "bedroom") or (room_id == "bedroom" and target == "attic"):
		_play_sfx("ui", "interact")
	else:
		_play_sfx("world", "door_open")


func _handle_room_click(room_local_pos: Vector2) -> void:
	if _on_room_click_custom(room_local_pos):
		return
	var gs := _get_game_state()
	for entry in _exit_areas:
		var area: Area2D = entry["area"]
		var data: Dictionary = entry["data"]
		var radius := float(data.get("radius", 36.0))
		if room_local_pos.distance_to(area.position) <= radius:
			if player != null and player.global_position.distance_to(area.global_position) <= radius + 18.0:
				if gs != null:
					_play_exit_sfx(data)
					gs.change_room(String(data["target_room"]), String(data.get("target_tag", "")))
			return


func _get_room_interactable() -> Dictionary:
	return {}


func _make_outline_mat() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float outline_alpha = 0.0;
uniform vec4 outline_color : source_color = vec4(1.0, 0.88, 0.38, 1.0);

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (col.a < 0.1 && outline_alpha > 0.0) {
		vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
		float a = 0.0;
		a = max(a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		a = max(a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		a = max(a, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		if (a > 0.2) {
			COLOR = vec4(outline_color.rgb, outline_alpha);
		} else {
			COLOR = col;
		}
	} else {
		COLOR = col;
	}
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _on_room_interact(_data: Dictionary) -> void:
	pass


func _on_room_click_custom(_room_local_pos: Vector2) -> bool:
	return false


func _on_inventory_item_clicked(_game_state: Node) -> bool:
	return false


func _get_nearby_exit() -> Dictionary:
	if player == null:
		return {}
	for entry in _exit_areas:
		var area: Area2D = entry["area"]
		var data: Dictionary = entry["data"]
		var radius := float(data.get("radius", 36.0))
		if area.overlaps_body(player) or player.global_position.distance_to(area.global_position) <= radius:
			return data
	return {}


func _draw_backdrop(_canvas: Node2D) -> void:
	pass


func _draw_tiled_region(canvas: Node2D, tex: Texture2D, rect: Rect2, tint: Color = Color.WHITE, scale_factor: float = 1.0) -> void:
	if tex == null:
		return
	var tw := float(tex.get_width()) * scale_factor
	var th := float(tex.get_height()) * scale_factor
	var y := rect.position.y
	while y < rect.end.y:
		var dh := minf(th, rect.end.y - y)
		var x := rect.position.x
		while x < rect.end.x:
			var dw := minf(tw, rect.end.x - x)
			canvas.draw_texture_rect_region(
				tex,
				Rect2(x, y, dw, dh),
				Rect2(0.0, 0.0, dw / scale_factor, dh / scale_factor),
				tint
			)
			x += tw
		y += th
