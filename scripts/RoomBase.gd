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
var _objective_panel: PanelContainer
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
var _inv_tex_dreamcatcher: Texture2D
var _inv_tex_box: Texture2D
var _inv_tex_key: Texture2D
var _item_inspect_layer: CanvasLayer
var _item_inspect_panel: PanelContainer
var _item_inspect_draw: Control
var _item_inspect_title: Label
var _item_inspect_desc: Label
var _item_inspect_kind: String = ""
var _item_inspect_time: float = 0.0
var _missing_assets: Array[String] = []
var _gravity_tween: Tween
var _shake_timer: float = 0.0
var _shake_duration: float = 0.28
var _shake_amp: float = 4.0
var _is_restoring: bool = false
var _modal_open: bool = false
var _flicker_sfx_timer: float = 180.0
var _warning_cutscene_active: bool = false
var _hide_seek_modulate: CanvasModulate
var _base_light_energies: Dictionary = {}
var _weird_clock_overlay: Node2D
var _weird_clock_phase: int = 0
var _weird_clock_time: float = 0.0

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
	var cur := String(am.get("_current_music_state")) if am != null else ""
	if am != null and cur in ["stop", "intro_calm", "dramatic"]:
		var gs := _get_game_state()
		if gs != null and int(gs.story_step) >= 5 and am.has_method("PlayMusic") and not bool(am.get("_tension_mode")):
			am.PlayMusic("unsettling")
			return
		var sa := get_node_or_null("/root/StoryAudio")
		if sa != null and sa.has_method("on_game_start"):
			sa.on_game_start()
		elif am.has_method("PlayMusic"):
			am.PlayMusic("calm")


func set_hide_seek_room_light(energy: float, active: bool) -> void:
	var mod_target: CanvasModulate = _hide_seek_modulate
	if mod_target == null and room_id == "attic":
		mod_target = get_node_or_null("DarknessModulate") as CanvasModulate
	if mod_target != null:
		if not active:
			if room_id != "attic":
				mod_target.color = Color.WHITE
		else:
			if room_id == "attic":
				var c := clampf(energy, 0.08, 1.0)
				mod_target.color = Color(0.06 * c, 0.07 * c, 0.14 * c, 1.0)
			else:
				var e := clampf(energy, 0.08, 1.0)
				mod_target.color = Color(e, e * 0.96, minf(1.0, e * 1.04), 1.0)

	var lights: Array[Node] = []
	_collect_point_lights(self, lights)
	for n in lights:
		var pl := n as PointLight2D
		if pl == null:
			continue
		var lid := pl.get_instance_id()
		if not _base_light_energies.has(lid):
			_base_light_energies[lid] = pl.energy
		var base_e: float = float(_base_light_energies[lid])
		pl.energy = base_e * energy if active else base_e


func _collect_point_lights(node: Node, out: Array[Node]) -> void:
	if node is PointLight2D:
		out.append(node)
	for child in node.get_children():
		_collect_point_lights(child, out)


func play_weird_frames_fall() -> void:
	if room_world == null:
		return
	var frame := Sprite2D.new()
	frame.name = "WeirdFallingFrame"
	frame.texture = Player._create_placeholder_tex(18, 14, Color("#6b4932"))
	var start_pos := Vector2(210.0, 56.0) if room_id == "living" else (Vector2(170.0, 56.0) if room_id == "bedroom" else Vector2(260.0, 62.0))
	frame.position = start_pos
	frame.z_as_relative = false
	frame.z_index = 14
	room_world.add_child(frame)
	var tw := create_tween()
	tw.tween_property(frame, "rotation", deg_to_rad(14.0), 0.14)
	tw.tween_property(frame, "position:y", 152.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(frame, "position:y", 142.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "position:y", 152.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.6)
	tw.tween_property(frame, "modulate:a", 0.0, 0.4)
	tw.tween_callback(frame.queue_free)


func play_weird_cupboard_creak() -> void:
	if room_world == null:
		return
	var candidates := ["Prop_cupboard_box", "Prop_drawer_cabinet", "Prop_drawer_unit", "Prop_dresser", "Prop_counter"]
	var target_prop: Node2D = null
	for cname in candidates:
		target_prop = room_world.get_node_or_null(cname) as Node2D
		if target_prop != null:
			break
	if target_prop == null:
		return
	var slit := ColorRect.new()
	slit.position = Vector2(-10.0, -28.0)
	slit.size = Vector2(2.0, 22.0)
	slit.color = Color(0.05, 0.03, 0.06, 0.92)
	target_prop.add_child(slit)
	var tw := create_tween()
	tw.tween_property(slit, "size:x", 9.0, 0.22)
	tw.tween_interval(0.25)
	tw.tween_property(slit, "size:x", 1.0, 0.18)
	tw.tween_interval(0.18)
	tw.tween_property(slit, "size:x", 7.0, 0.18)
	tw.tween_property(slit, "size:x", 0.0, 0.15)
	tw.tween_callback(slit.queue_free)


func play_weird_chair_slide() -> void:
	if room_world == null:
		return
	var chair := Sprite2D.new()
	chair.name = "WeirdSlidingChair"
	chair.texture = Player._create_placeholder_tex(20, 24, Color("#8a5c3c"))
	var base_pos := Vector2(252.0, 226.0) if room_id == "living" else Vector2(226.0, 220.0)
	chair.position = base_pos
	chair.z_as_relative = false
	chair.z_index = 220
	room_world.add_child(chair)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(chair, "position:x", base_pos.x + 10.0, 0.48)
	tw.tween_interval(1.4)
	tw.tween_property(chair, "modulate:a", 0.0, 0.35)
	tw.tween_callback(chair.queue_free)


func play_weird_clock_reverse() -> void:
	if room_world == null:
		return
	if _weird_clock_overlay != null and is_instance_valid(_weird_clock_overlay):
		_weird_clock_overlay.queue_free()
	_weird_clock_overlay = Node2D.new()
	_weird_clock_overlay.name = "WeirdClockHands"
	_weird_clock_overlay.position = Vector2(250.0, 56.0) if room_id == "living" else (Vector2(120.0, 58.0) if room_id == "kitchen" else Vector2(320.0, 56.0))
	_weird_clock_overlay.z_as_relative = false
	_weird_clock_overlay.z_index = 15
	_weird_clock_phase = 1
	_weird_clock_time = 0.0
	_weird_clock_overlay.draw.connect(func() -> void:
		if _weird_clock_overlay == null:
			return
		_weird_clock_overlay.draw_circle(Vector2.ZERO, 9.0, Color(0.95, 0.90, 0.80, 0.85))
		_weird_clock_overlay.draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 20, Color("#4a3022"), 1.5)
		var ang := 0.0
		if _weird_clock_time < 0.8:
			ang = floor(_weird_clock_time * 4.0) * 0.52
		elif _weird_clock_time < 1.2:
			ang = 1.56
		else:
			ang = 1.56 - (_weird_clock_time - 1.2) * 8.5
		_weird_clock_overlay.draw_line(Vector2.ZERO, Vector2(cos(ang), sin(ang)) * 7.0, Color("#241510"), 1.6)
	)
	room_world.add_child(_weird_clock_overlay)
	get_tree().create_timer(2.8).timeout.connect(func() -> void:
		if is_instance_valid(_weird_clock_overlay):
			_weird_clock_overlay.queue_free()
			_weird_clock_overlay = null
	)


func play_weird_shelf_knock() -> void:
	if room_world == null:
		return
	var mug := Sprite2D.new()
	mug.name = "WeirdKnockedObject"
	mug.texture = Player._create_placeholder_tex(8, 10, Color("#c96444"))
	var spos := Vector2(394.0, 62.0) if room_id == "living" else (Vector2(204.0, 64.0) if room_id == "kitchen" else Vector2(346.0, 120.0))
	mug.position = spos
	mug.z_as_relative = false
	mug.z_index = 16
	room_world.add_child(mug)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mug, "position", Vector2(spos.x + 14.0, 152.0), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(mug, "rotation", deg_to_rad(105.0), 0.34)
	tw.chain().tween_interval(1.2)
	tw.tween_property(mug, "modulate:a", 0.0, 0.35)
	tw.tween_callback(mug.queue_free)


func trigger_camera_shake(duration: float = 0.28, amp: float = 4.0) -> void:
	_shake_duration = maxf(duration, 0.05)
	_shake_amp = maxf(amp, 0.0)
	_shake_timer = _shake_duration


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


func play_fly_to_inventory(from_screen_pos: Vector2, tex: Texture2D, start_scale: Vector2, on_arrived: Callable = Callable(), end_scale: Vector2 = Vector2(0.16, 0.16)) -> void:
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
	tw.tween_property(fly, "scale", end_scale, 0.42)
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

	if player != null and player.has_method("set_story_step_refresh"):
		pass
	if room_id != "attic":
		_hide_seek_modulate = CanvasModulate.new()
		_hide_seek_modulate.name = "HideSeekModulate"
		_hide_seek_modulate.color = Color.WHITE
		add_child(_hide_seek_modulate)
	var flk := get_node_or_null("/root/FlickerManager")
	if flk != null and flk.has_method("register_flickerable"):
		if _hide_seek_modulate != null:
			flk.call("register_flickerable", _hide_seek_modulate, {"kind": "modulate", "room": room_id})
		var dark_mod := get_node_or_null("DarknessModulate")
		if dark_mod != null:
			flk.call("register_flickerable", dark_mod, {"kind": "modulate", "room": room_id})
	var hs := HideAndSeekController.get_or_create(get_tree())
	if hs != null:
		hs.call_deferred("on_room_entered", self)
	var fc := FinalChaseController.get_or_create(get_tree())
	if fc != null:
		fc.call_deferred("on_room_entered", self)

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
	_inv_tex_dreamcatcher = _inv_tex_dream_half
	if _inv_tex_dreamcatcher == null:
		_inv_tex_dreamcatcher = Player._create_placeholder_tex(64, 120, Color("#c69f68"))
	_inv_tex_box = Player._load_tex("res://assets/living/moms_box.png")
	_inv_tex_key = Player._load_tex("res://assets/items/golden_key.png")
	if _inv_tex_key == null:
		_missing_assets.append("res://assets/items/golden_key.png")
		_inv_tex_key = Player._create_placeholder_tex(32, 36, Color("#e8c15a"))

	_room_label = Label.new()
	_room_label.position = Vector2(8.0, 5.0)
	_room_label.add_theme_font_size_override("font_size", 9)
	_room_label.add_theme_constant_override("outline_size", 2)
	_room_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80, 0.90))
	_room_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.06, 0.92))
	_hud_layer.add_child(_room_label)

	_objective_panel = PanelContainer.new()
	_objective_panel.name = "ObjectivePanel"
	_objective_panel.position = Vector2(8.0, 18.0)
	_objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var obj_style := StyleBoxFlat.new()
	obj_style.bg_color = Color(0.07, 0.05, 0.09, 0.78)
	obj_style.border_color = Color(0.62, 0.49, 0.34, 0.82)
	obj_style.set_border_width_all(1)
	obj_style.set_corner_radius_all(4)
	obj_style.content_margin_left = 7
	obj_style.content_margin_right = 7
	obj_style.content_margin_top = 2
	obj_style.content_margin_bottom = 3
	_objective_panel.add_theme_stylebox_override("panel", obj_style)
	_hud_layer.add_child(_objective_panel)

	_objective_label = Label.new()
	_objective_label.add_theme_font_size_override("font_size", 14)
	_objective_label.add_theme_constant_override("outline_size", 2)
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.60, 0.98))
	_objective_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.06, 0.95))
	_objective_panel.add_child(_objective_label)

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
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialogue_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dialogue_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_dialogue_panel.visible = false
			_play_sfx("ui", "interact")
			_dialogue_panel.accept_event()
	)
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
		refresh_objective_layout()


func refresh_objective_layout() -> void:
	if _objective_label == null or _objective_panel == null:
		return
	var chase_on := false
	var fc := get_node_or_null("/root/FinalChaseController")
	if fc != null and fc.has_method("is_chase_active"):
		chase_on = bool(fc.call("is_chase_active"))
	var font_sz := 12 if chase_on else 14
	_objective_label.add_theme_font_size_override("font_size", font_sz)
	var max_w := 152.0 if chase_on else 558.0
	var font := _objective_label.get_theme_font("font")
	var line_w := 0.0
	if font != null:
		line_w = font.get_string_size(_objective_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	if line_w > max_w:
		_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_objective_label.custom_minimum_size = Vector2(max_w, 0.0)
	else:
		_objective_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_objective_label.custom_minimum_size = Vector2.ZERO
	_objective_panel.reset_size()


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
	_inv_slot_panel.tooltip_text = ""
	if held == "golden_key" or (held.is_empty() and gs.has_item("golden_key")):
		_inv_slot_icon.texture = _inv_tex_key
		_inv_slot_tag.text = "Key"
		_inv_slot_panel.tooltip_text = "Golden Key\nIt opens the front door. (Click to inspect)"
	elif held == "dreamcatcher_restored" or (held.is_empty() and gs.has_item("dreamcatcher_restored")):
		_inv_slot_icon.texture = _inv_tex_dream_full
		_inv_slot_tag.text = "Dream"
		_inv_slot_panel.tooltip_text = "Mother's Dreamcatcher\nWhole again. (Click to inspect)"
	elif held == "dreamcatcher_incomplete" or (held.is_empty() and gs.has_item("dreamcatcher_incomplete")):
		_inv_slot_icon.texture = _inv_tex_dream_half
		_inv_slot_tag.text = "Half"
		_inv_slot_panel.tooltip_text = "Half Dreamcatcher"
	elif held == "tassel" or (held.is_empty() and gs.has_item("tassel")):
		_inv_slot_icon.texture = _inv_tex_tassel
		_inv_slot_tag.text = "Tassel"
		_inv_slot_panel.tooltip_text = "Crimson Tassel (Press B for Bag)"
	elif held == "dreamcatcher_broken" or (held.is_empty() and gs.has_item("dreamcatcher_broken")):
		_inv_slot_icon.texture = _inv_tex_dreamcatcher
		_inv_slot_tag.text = "Catcher"
		_inv_slot_panel.tooltip_text = "Mother's Dreamcatcher\nOne tassel is missing. (Click to inspect)"
	elif held == "box_riddle" or (held.is_empty() and gs.has_item("box_riddle")):
		_inv_slot_icon.texture = _inv_tex_paper
		_inv_slot_tag.text = "Riddle"
		_inv_slot_panel.tooltip_text = "Box Riddle (Click to read)"
	elif held == "wet_note" or (held.is_empty() and gs.has_item("wet_note")):
		_inv_slot_icon.texture = _inv_tex_paper
		_inv_slot_tag.text = "WetNote"
		_inv_slot_panel.tooltip_text = "Wet Note (Click to read)"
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
	elif held == "moms_box" or (held.is_empty() and gs.has_item("moms_box")):
		_inv_slot_icon.texture = _inv_tex_box
		_inv_slot_tag.text = "Box"
	elif held == "clean_broom" or gs.has_item("clean_broom"):
		_inv_slot_icon.texture = _inv_tex_broom
		_inv_slot_tag.text = "Broom"
	else:
		_inv_slot_icon.texture = null
		_inv_slot_tag.text = "Empty"
	_refresh_bag_panel()


func _get_item_display_name(item_id: String) -> String:
	match item_id:
		"golden_key":
			return "Golden Key"
		"dreamcatcher_restored":
			return "Mother's Dreamcatcher"
		"dreamcatcher_broken":
			return "Mother's Dreamcatcher"
		"dreamcatcher_incomplete":
			return "Half Dreamcatcher"
		"tassel":
			return "Crimson Tassel"
		"wet_note":
			return "Wet Note"
		"cloth_riddle":
			return "Dreamcatcher Riddle"
		"box_riddle":
			return "Box Riddle"
		"moms_box":
			return "Mother's Box"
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
		"golden_key":
			return _inv_tex_key
		"dreamcatcher_restored":
			return _inv_tex_dream_full
		"dreamcatcher_broken", "dreamcatcher_incomplete":
			return _inv_tex_dream_half
		"tassel":
			return _inv_tex_tassel
		"moms_box":
			return _inv_tex_box
		"wet_note", "code_paper", "sink_note", "chit_riddle", "box_riddle", "cloth_riddle":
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
	var has_half_dc: bool = gs.has_item("dreamcatcher_broken") or gs.has_item("dreamcatcher_incomplete")
	_bag_combine_btn.visible = has_half_dc and gs.has_item("tassel")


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
	if not _get_note_riddle_info(item_id).is_empty():
		if _bag_panel != null:
			_bag_panel.visible = false
		_open_item_inspect_modal(item_id)
		return
	_play_sfx("ui", "interact")
	if item_id == "wet_note" or item_id == "code_paper":
		if _bag_panel != null:
			_bag_panel.visible = false
		_open_item_inspect_modal(item_id)


func _on_bag_combine_pressed() -> void:
	var gs := _get_game_state()
	if gs != null:
		_combine_dreamcatcher(gs)


func _combine_dreamcatcher(gs: Node) -> bool:
	if gs == null:
		return false
	var has_half_dc: bool = gs.has_item("dreamcatcher_broken") or gs.has_item("dreamcatcher_incomplete")
	if not (has_half_dc and gs.has_item("tassel")):
		return false
	if gs.has_item("dreamcatcher_broken"):
		gs.remove_item("dreamcatcher_broken")
	if gs.has_item("dreamcatcher_incomplete"):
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
	_open_item_inspect_modal("dreamcatcher_riddle")
	return true


func _cycle_inventory_held(gs: Node) -> void:
	if gs == null or gs.inventory.is_empty():
		return
	var cur := String(gs.held_item)
	var idx: int = int(gs.inventory.find(cur))
	var next_idx: int = (idx + 1) % gs.inventory.size()
	gs.set_held_item(String(gs.inventory[next_idx]))
	_play_sfx("ui", "interact")


func _on_inventory_slot_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed:
		return
	var gs := _get_game_state()
	if gs == null:
		return
	if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		_cycle_inventory_held(gs)
		_inv_slot_panel.accept_event()
		return
	if mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	var held := String(gs.held_item)
	if held == "golden_key" or (held.is_empty() and gs.has_item("golden_key")):
		_open_item_inspect_modal("golden_key")
		_inv_slot_panel.accept_event()
		return
	if held == "dreamcatcher_restored" or (held.is_empty() and gs.has_item("dreamcatcher_restored")):
		_open_item_inspect_modal("dreamcatcher_restored")
		_inv_slot_panel.accept_event()
		return
	if held == "dreamcatcher_broken" or (held.is_empty() and gs.has_item("dreamcatcher_broken")):
		_open_item_inspect_modal("dreamcatcher")
		_inv_slot_panel.accept_event()
		return
	if held == "wet_note" or (held.is_empty() and gs.has_item("wet_note")):
		_open_item_inspect_modal("wet_note")
		_inv_slot_panel.accept_event()
		return
	if held == "box_riddle" or (held.is_empty() and gs.has_item("box_riddle")):
		_open_item_inspect_modal("box_riddle")
		_inv_slot_panel.accept_event()
		return
	if _on_inventory_item_clicked(gs):
		_inv_slot_panel.accept_event()
		return
	if held == "code_paper" or (held.is_empty() and gs.has_item("code_paper")):
		_open_item_inspect_modal("code_paper")
		_inv_slot_panel.accept_event()
		return
	if held == "sink_note" or (held.is_empty() and gs.has_item("sink_note")):
		_open_item_inspect_modal("sink_note")
		_inv_slot_panel.accept_event()
		return
	if gs.inventory.size() > 1 or gs.has_item("dreamcatcher_incomplete") or gs.has_item("tassel") or gs.has_item("dreamcatcher_restored"):
		_inv_slot_panel.accept_event()
		_toggle_bag_panel()
		return
	if not bool(gs.lamp_puzzle_solved) and gs.has_item("chit_riddle"):
		_inv_slot_panel.accept_event()
		_open_item_inspect_modal("chit_riddle")
		return


func _get_note_riddle_info(kind: String) -> Dictionary:
	var gs := _get_game_state()
	match kind:
		"chit_riddle":
			return {
				"title": "Attic Chit Riddle",
				"text": String(gs.get("RIDDLE_TEXT")) if gs != null else "",
				"ink": Color("#2a221c"),
				"stain": false,
			}
		"box_riddle":
			return {
				"title": "Crumpled Paper Riddle",
				"text": String(gs.get("BOX_RIDDLE_TEXT")) if gs != null else "",
				"ink": Color("#251a24"),
				"stain": false,
			}
		"wet_note":
			return {
				"title": "Wet Note Riddle",
				"text": String(gs.get("WET_NOTE_TEXT")) if gs != null else "",
				"ink": Color("#243040"),
				"stain": true,
			}
		"code_paper":
			return {
				"title": "Code Paper (7392)",
				"text": String(gs.get("CODE_PAPER_TEXT")) if gs != null else "",
				"ink": Color("#222b38"),
				"stain": false,
			}
		"sink_note":
			return {
				"title": "Fridge Note",
				"text": String(gs.get("SINK_NOTE_TEXT")) if gs != null else "",
				"ink": Color("#243040"),
				"stain": false,
			}
		"cloth_riddle":
			return {
				"title": "Dreamcatcher Riddle",
				"text": String(gs.get("DREAMCATCHER_CLOTH_RIDDLE_TEXT")) if gs != null else "",
				"ink": Color("#2a1e24"),
				"stain": false,
			}
		"dreamcatcher_riddle":
			return {
				"title": "Woven Charm Riddle",
				"text": String(gs.get("DREAMCATCHER_RIDDLE_TEXT")) if gs != null else "",
				"ink": Color("#2b1c26"),
				"stain": false,
			}
	return {}


func _open_item_inspect_modal(kind: String) -> void:
	if _modal_open:
		return
	if _item_inspect_layer == null:
		_build_item_inspect_modal()
	_item_inspect_kind = kind
	_item_inspect_time = 0.0
	var note_info := _get_note_riddle_info(kind)
	if kind == "golden_key":
		_item_inspect_title.text = "Golden Key"
		_item_inspect_desc.text = "It opens the front door."
	elif kind == "dreamcatcher_restored":
		_item_inspect_title.text = "Mother's Dreamcatcher"
		_item_inspect_desc.text = "Whole again."
	elif kind == "dreamcatcher":
		_item_inspect_title.text = "Mother's Dreamcatcher"
		_item_inspect_desc.text = "One tassel is missing. Notice the frayed loose string on the right side."
	elif not note_info.is_empty():
		_item_inspect_title.text = String(note_info["title"])
		_item_inspect_desc.text = "Press Enter or Esc to close"
	else:
		_item_inspect_title.text = kind
		_item_inspect_desc.text = ""
	_item_inspect_draw.queue_redraw()
	_item_inspect_layer.visible = true
	_item_inspect_panel.scale = Vector2(0.86, 0.86)
	_item_inspect_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_item_inspect_panel, "scale", Vector2.ONE, 0.25)
	tw.tween_property(_item_inspect_panel, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE)
	set_modal_open(true)
	_play_sfx("ui", "interact")


func _close_item_inspect_modal() -> void:
	if _item_inspect_layer == null or not _item_inspect_layer.visible:
		return
	_item_inspect_layer.visible = false
	_item_inspect_kind = ""
	set_modal_open(false)


func _build_item_inspect_modal() -> void:
	_item_inspect_layer = CanvasLayer.new()
	_item_inspect_layer.name = "ItemInspectModal"
	_item_inspect_layer.layer = 22
	_item_inspect_layer.visible = false
	add_child(_item_inspect_layer)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_item_inspect_layer.add_child(dim)

	_item_inspect_panel = PanelContainer.new()
	_item_inspect_panel.position = Vector2(110.0, 26.0)
	_item_inspect_panel.size = Vector2(420.0, 308.0)
	_item_inspect_panel.pivot_offset = _item_inspect_panel.size * 0.5
	_item_inspect_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#17151f")
	frame.border_color = Color("#8c7355")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(10)
	frame.set_content_margin_all(10)
	_item_inspect_panel.add_theme_stylebox_override("panel", frame)
	_item_inspect_layer.add_child(_item_inspect_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_item_inspect_panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	_item_inspect_title = Label.new()
	_item_inspect_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_inspect_title.add_theme_font_size_override("font_size", 14)
	_item_inspect_title.add_theme_color_override("font_color", Color("#f2d9a0"))
	header.add_child(_item_inspect_title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(28.0, 24.0)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(_close_item_inspect_modal)
	header.add_child(close_btn)

	_item_inspect_draw = Control.new()
	_item_inspect_draw.custom_minimum_size = Vector2(396.0, 224.0)
	_item_inspect_draw.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_inspect_draw.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_item_inspect_draw.draw.connect(_draw_item_inspect)
	vbox.add_child(_item_inspect_draw)

	_item_inspect_desc = Label.new()
	_item_inspect_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_inspect_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_inspect_desc.add_theme_font_size_override("font_size", 10)
	_item_inspect_desc.add_theme_color_override("font_color", Color("#e5dccb"))
	vbox.add_child(_item_inspect_desc)


func _draw_item_inspect() -> void:
	if _item_inspect_draw == null:
		return
	var sz := _item_inspect_draw.size
	if _item_inspect_kind == "golden_key":
		if _inv_tex_key == null:
			return
		var target_h := 132.0
		var aspect := float(_inv_tex_key.get_width()) / maxf(1.0, float(_inv_tex_key.get_height()))
		var k_sz := Vector2(target_h * aspect, target_h)
		var rect := Rect2(Vector2((sz.x - k_sz.x) * 0.5, (sz.y - k_sz.y) * 0.5), k_sz)
		var glow_pulse := 0.5 + 0.5 * sin(_item_inspect_time * 3.4)
		_item_inspect_draw.draw_circle(rect.get_center(), 58.0, Color(1.0, 0.85, 0.35, 0.10 + 0.08 * glow_pulse))
		_item_inspect_draw.draw_texture_rect(_inv_tex_key, rect, false)
		var glint_cycle := fmod(_item_inspect_time, 2.0)
		if glint_cycle < 0.35:
			var g_alpha := sin((glint_cycle / 0.35) * PI)
			var g_pos := rect.position + Vector2(k_sz.x * 0.62, k_sz.y * 0.34)
			var arm := 11.0 * g_alpha
			_item_inspect_draw.draw_line(g_pos - Vector2(arm, 0.0), g_pos + Vector2(arm, 0.0), Color(1.0, 0.98, 0.82, g_alpha), 2.0)
			_item_inspect_draw.draw_line(g_pos - Vector2(0.0, arm), g_pos + Vector2(0.0, arm), Color(1.0, 0.98, 0.82, g_alpha), 2.0)
	elif _item_inspect_kind == "dreamcatcher_restored":
		var tex_full := _inv_tex_dream_full if _inv_tex_dream_full != null else _inv_tex_dreamcatcher
		if tex_full == null:
			return
		var target_h := 184.0
		var aspect := float(tex_full.get_width()) / maxf(1.0, float(tex_full.get_height()))
		var dc_sz := Vector2(target_h * aspect, target_h)
		var rect := Rect2(Vector2((sz.x - dc_sz.x) * 0.5, (sz.y - dc_sz.y) * 0.5), dc_sz)
		var pulse := 0.5 + 0.5 * sin(_item_inspect_time * 3.0)
		_item_inspect_draw.draw_circle(rect.get_center(), 72.0, Color(1.0, 0.82, 0.45, 0.08 + 0.06 * pulse))
		_item_inspect_draw.draw_texture_rect(tex_full, rect, false)
	elif _item_inspect_kind == "dreamcatcher":
		if _inv_tex_dreamcatcher == null:
			return
		var target_h := 184.0
		var aspect := float(_inv_tex_dreamcatcher.get_width()) / maxf(1.0, float(_inv_tex_dreamcatcher.get_height()))
		var dc_sz := Vector2(target_h * aspect, target_h)
		var rect := Rect2(Vector2((sz.x - dc_sz.x) * 0.5, (sz.y - dc_sz.y) * 0.5), dc_sz)
		_item_inspect_draw.draw_texture_rect(_inv_tex_dreamcatcher, rect, false)

		# Callout highlight on frayed loose string on the right side where the tassel is missing
		var frayed_pt := rect.position + Vector2(dc_sz.x * 0.74, dc_sz.y * 0.59)
		var pulse := 0.55 + 0.45 * sin(_item_inspect_time * 5.0)
		_item_inspect_draw.draw_circle(frayed_pt, 16.0, Color(1.0, 0.72, 0.30, 0.16 * pulse))
		_item_inspect_draw.draw_arc(frayed_pt, 16.0, 0.0, TAU, 24, Color(1.0, 0.80, 0.35, 0.85 * pulse), 1.8)
		var font := ThemeDB.fallback_font
		if font != null:
			var label_pos := frayed_pt + Vector2(22.0, 4.0)
			_item_inspect_draw.draw_line(frayed_pt + Vector2(14.0, 0.0), label_pos - Vector2(3.0, 2.0), Color("#f2d085"), 1.3)
			_item_inspect_draw.draw_string(font, label_pos, "Missing tassel", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f7dda0"))
	else:
		var note_info := _get_note_riddle_info(_item_inspect_kind)
		if note_info.is_empty():
			return
		var paper_rect := Rect2(Vector2(14.0, 8.0), sz - Vector2(28.0, 16.0))
		_item_inspect_draw.draw_rect(Rect2(paper_rect.position + Vector2(3.0, 4.0), paper_rect.size), Color(0.0, 0.0, 0.0, 0.35))
		_item_inspect_draw.draw_rect(paper_rect, Color("#ece2cb") if not bool(note_info["stain"]) else Color("#d4ccb8"))
		_item_inspect_draw.draw_rect(paper_rect, Color("#6b5c48"), false, 2.0)
		if bool(note_info["stain"]):
			_item_inspect_draw.draw_circle(paper_rect.end - Vector2(34.0, 28.0), 22.0, Color(0.45, 0.60, 0.74, 0.20))
			_item_inspect_draw.draw_arc(paper_rect.end - Vector2(34.0, 28.0), 22.0, 0.0, TAU, 24, Color(0.38, 0.52, 0.66, 0.35), 1.2)
		var font := ThemeDB.fallback_font
		var txt := String(note_info["text"])
		var ink: Color = note_info["ink"]
		if font != null and not txt.is_empty():
			var lines := txt.split("\n")
			var max_text_w := paper_rect.size.x - 28.0
			var y := paper_rect.position.y + 32.0
			for line_txt in lines:
				_item_inspect_draw.draw_multiline_string(font, Vector2(paper_rect.position.x + 14.0, y), line_txt, HORIZONTAL_ALIGNMENT_LEFT, max_text_w, 11, -1, ink)
				var line_w := font.get_string_size(line_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				y += 40.0 if line_w > max_text_w else 36.0


func _show_dialogue(speaker: String, line: String) -> void:
	if _dialogue_panel == null:
		return
	_speaker_label.text = speaker
	_dialogue_label.text = line
	_dialogue_panel.visible = true
	_dialogue_timer = -1.0 if ("Riddle" in speaker) else (8.0 if "\n" in line else 4.2)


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
	if _weird_clock_overlay != null and is_instance_valid(_weird_clock_overlay):
		_weird_clock_time += dt
		_weird_clock_overlay.queue_redraw()
	if _item_inspect_layer != null and _item_inspect_layer.visible and _item_inspect_draw != null:
		_item_inspect_time += dt
		if _item_inspect_kind in ["dreamcatcher", "dreamcatcher_restored", "golden_key"]:
			_item_inspect_draw.queue_redraw()
	_update_room_label()
	_update_y_sort()

	var gs := _get_game_state()
	if gs != null and _inv_slot_icon != null:
		if String(gs.held_item) == "torch_lit" or (String(gs.held_item).is_empty() and gs.has_item("torch_lit")):
			var idx := int(floor(_inv_anim_time * 8.0)) % 2
			_inv_slot_icon.texture = _inv_tex_4 if idx == 0 else _inv_tex_5
			_inv_slot_icon.modulate = Color.WHITE
		elif String(gs.held_item) == "golden_key" or (String(gs.held_item).is_empty() and gs.has_item("golden_key")):
			var glint := 0.88 + 0.14 * maxf(0.0, sin(_inv_anim_time * 3.2))
			_inv_slot_icon.modulate = Color(1.0, 0.96, 0.82, 1.0) * glint
		else:
			_inv_slot_icon.modulate = Color.WHITE

	if gs != null and bool(gs.lamp_puzzle_solved) and _speaker_label != null and _speaker_label.text == "Chit Riddle":
		_dialogue_panel.visible = false

	if _dialogue_panel != null and _dialogue_panel.visible:
		if _dialogue_timer > 0.0:
			_dialogue_timer -= dt
			if _dialogue_timer <= 0.0:
				_dialogue_panel.visible = false

	var gs_chk := _get_game_state()
	if gs_chk == null or not bool(gs_chk.get("chase_active")):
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
	var fc_hud := get_node_or_null("/root/FinalChaseController") as FinalChaseController
	if _modal_open or (_dialogue_panel != null and _dialogue_panel.visible) or (fc_hud != null and (fc_hud._state == FinalChaseController.State.UNLOCKING or fc_hud.is_blocking_sequence())):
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
	if _item_inspect_layer != null and _item_inspect_layer.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			_close_item_inspect_modal()
			get_viewport().set_input_as_handled()
		return
	var fc := FinalChaseController.get_or_create(get_tree())
	if fc != null and fc.is_blocking_sequence():
		return
	var debug_cutscene_key: bool = event is InputEventKey and (event as InputEventKey).keycode == KEY_V
	if _modal_open and not debug_cutscene_key:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var gs := _get_game_state()
		if event.keycode == KEY_V:
			_start_warning_cutscene(true)
			return
		if event.keycode == KEY_B:
			if event.shift_pressed:
				_toggle_bag_panel()
			elif fc != null:
				fc.trigger_debug_b_chase()
			return
		if event.keycode == KEY_L:
			if fc != null:
				fc.trigger_debug_l_last_escape()
			return
		if event.keycode == KEY_I:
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
			if event.keycode == KEY_SPACE and gs != null and bool(gs.get("chase_active")) and player != null:
				var inter := _get_room_interactable()
				if String(inter.get("type", "")) != "cart":
					if player.start_hop():
						get_viewport().set_input_as_handled()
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
		elif event.keycode == KEY_5 and gs != null:
			_play_sfx("ui", "interact")
			gs.set_story_step(maxi(5, int(gs.story_step)))
			gs.sink_leak_active = true
			if room_id == "kitchen" and has_method("_jump_to_kitchen_sink"):
				call("_jump_to_kitchen_sink")
			else:
				gs.change_room("kitchen", "at_sink")
		elif event.keycode == KEY_7 and gs != null:
			_play_sfx("ui", "interact")
			gs.lamp_puzzle_solved = true
			gs.sink_fixed = true
			gs.sink_puzzle_solved = true
			gs.sink_leak_active = false
			gs.wet_note_found = true
			gs.add_item("wet_note")
			gs.set_story_step(maxi(6, int(gs.story_step)))
			gs.set_objective("Find the picture wall in the bedroom.")
			if room_id == "bedroom" and has_method("_jump_to_notice_board"):
				call("_jump_to_notice_board")
			else:
				gs.change_room("bedroom", "at_board")
		elif event.keycode == KEY_8 and gs != null:
			_play_sfx("ui", "interact")
			gs.lamp_puzzle_solved = true
			gs.sink_fixed = true
			gs.sink_puzzle_solved = true
			gs.sink_leak_active = false
			gs.wet_note_found = true
			gs.board_solved = true
			gs.dreamcatcher_collected = true
			gs.add_item("dreamcatcher_broken")
			gs.set_held_item("dreamcatcher_broken")
			gs.set_story_step(maxi(7, int(gs.story_step)))
			gs.set_objective("Something is missing from the dreamcatcher. Search the house.")
			if room_id == "kitchen" and has_method("_jump_to_kitchen_cloth"):
				call("_jump_to_kitchen_cloth")
			else:
				gs.change_room("kitchen", "at_cloth")
		elif event.keycode == KEY_9 and gs != null:
			_play_sfx("ui", "interact")
			gs.lamp_puzzle_solved = true
			gs.sink_fixed = true
			gs.sink_puzzle_solved = true
			gs.sink_leak_active = false
			gs.wet_note_found = true
			gs.board_solved = true
			gs.dreamcatcher_collected = true
			gs.cloth_pulled = true
			gs.code_paper_found = true
			gs.add_item("dreamcatcher_broken")
			gs.add_item("code_paper")
			gs.set_held_item("code_paper")
			gs.set_story_step(maxi(8, int(gs.story_step)))
			gs.set_objective("Open the suitcase in the bedroom.")
			if room_id == "bedroom" and has_method("_jump_to_suitcase"):
				call("_jump_to_suitcase")
			else:
				gs.change_room("bedroom", "at_suitcase")
		elif event.keycode == KEY_0 and gs != null:
			_play_sfx("ui", "interact")
			gs.lamp_puzzle_solved = true
			gs.box_collected = false
			gs.cart_placed = true
			gs.set_story_step(maxi(4, int(gs.story_step)))
			if room_id == "living" and has_method("_jump_to_cupboard_box"):
				call("_jump_to_cupboard_box")
			else:
				gs.change_room("living", "at_box")
		elif event.keycode == KEY_M and gs != null:
			_play_sfx("ui", "interact")
			gs.lamp_puzzle_solved = true
			gs.sink_fixed = true
			gs.sink_puzzle_solved = true
			gs.sink_leak_active = false
			gs.wet_note_found = true
			gs.board_solved = true
			gs.dreamcatcher_collected = true
			gs.cloth_pulled = true
			gs.code_paper_found = true
			gs.suitcase_unlocked = true
			gs.tassel_collected = true
			gs.dreamcatcher_restored = false
			gs.dreamcatcher_hung = false
			gs.remove_item("dreamcatcher_restored")
			gs.add_item("dreamcatcher_broken")
			gs.add_item("tassel")
			gs.set_held_item("tassel")
			gs.set_story_step(maxi(8, int(gs.story_step)))
			gs.set_objective("Open Bag [B] and join the Tassel with Mom's Dreamcatcher!")
			if room_id == "bedroom" and has_method("_jump_to_dreamcatcher_merge"):
				call("_jump_to_dreamcatcher_merge")
			else:
				gs.change_room("bedroom", "at_merge")
		elif event.keycode == KEY_K:
			var hs := HideAndSeekController.get_or_create(get_tree())
			if hs != null and hs.start_sequence(true):
				return
		elif event.keycode == KEY_J and gs != null:
			_play_sfx("ui", "interact")
			var hs := HideAndSeekController.get_or_create(get_tree())
			if hs != null:
				hs.force_done_for_debug()
			gs.lamp_puzzle_solved = true
			gs.sink_fixed = true
			gs.sink_puzzle_solved = true
			gs.sink_leak_active = false
			gs.wet_note_found = true
			gs.board_solved = true
			gs.dreamcatcher_collected = true
			gs.cloth_pulled = true
			gs.code_paper_found = true
			gs.suitcase_unlocked = true
			gs.tassel_collected = true
			gs.dreamcatcher_restored = true
			gs.dreamcatcher_hung = false
			gs.drawer_opened = false
			gs.golden_key_collected = false
			gs.hide_seek_started = true
			gs.hide_seek_active = false
			gs.hide_seek_phase = 0
			gs.hide_seek_done = true
			gs.remove_item("dreamcatcher_broken")
			gs.remove_item("dreamcatcher_incomplete")
			gs.remove_item("tassel")
			gs.remove_item("golden_key")
			gs.add_item("dreamcatcher_restored")
			gs.set_held_item("dreamcatcher_restored")
			gs.set_story_step(maxi(10, int(gs.story_step)))
			gs.change_room("bedroom", "after_hide_seek")
			return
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
	if gs != null and bool(gs.get("chase_active")):
		return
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


func spawn_chase_obstacle(pos: Vector2, tex: Texture2D, col_size: Vector2, hoppable: bool, rot_deg: float = 0.0, fallback_col: Color = Color("#6b4a33"), target_size: Vector2 = Vector2(28.0, 26.0)) -> StaticBody2D:
	if room_world == null:
		return null
	var body := StaticBody2D.new()
	body.name = "ChaseObs_%d_%d" % [int(pos.x), int(pos.y)]
	body.position = pos
	body.collision_layer = 8 if hoppable else 1
	body.collision_mask = 0
	body.add_to_group("chase_obstacle")
	body.set_meta("hoppable", hoppable)
	body.set_meta("half_extents", col_size * 0.5)

	var shadow := Sprite2D.new()
	shadow.z_index = -3
	shadow.texture = Player._create_oval_shadow_tex(int(maxf(20.0, col_size.x * 1.1)), 10, 0.34)
	body.add_child(shadow)

	var spr := Sprite2D.new()
	spr.texture = tex if tex != null else Player._create_placeholder_tex(int(target_size.x), int(target_size.y), fallback_col)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.rotation = deg_to_rad(rot_deg)
	var sc := minf(target_size.x / maxf(1.0, float(spr.texture.get_width())), target_size.y / maxf(1.0, float(spr.texture.get_height())))
	spr.scale = Vector2(sc, sc)
	spr.position = Vector2(0.0, -target_size.y * 0.42)
	var mat := _make_outline_mat()
	mat.set_shader_parameter("outline_color", Color(1.0, 0.25, 0.25, 0.90) if hoppable else Color(0.85, 0.14, 0.16, 0.72))
	mat.set_shader_parameter("outline_alpha", 0.72)
	spr.material = mat
	body.add_child(spr)

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = col_size
	col.shape = sh
	col.position = Vector2(0.0, -col_size.y * 0.5)
	body.add_child(col)

	var flk := get_node_or_null("/root/FlickerManager")
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", spr, {"kind": "outline", "room": room_id})

	room_world.add_child(body)
	register_sort_entity(body)
	return body


func spawn_exit_glow_marker(pos: Vector2, sz: Vector2, label_col: Color = Color(1.0, 0.78, 0.36, 0.42)) -> Node2D:
	if room_world == null:
		return null
	var g := Node2D.new()
	g.name = "ChaseExitGlow_%d" % int(pos.x)
	g.position = pos
	g.z_as_relative = false
	g.z_index = 14
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	g.material = mat
	g.draw.connect(func() -> void:
		g.draw_rect(Rect2(-sz * 0.5, sz), label_col)
		g.draw_rect(Rect2(-sz * 0.5, sz), Color(label_col.r, label_col.g, label_col.b, 0.85), false, 1.5)
	)
	var flk := get_node_or_null("/root/FlickerManager")
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", g, {"kind": "exit_glow", "room": room_id})
	room_world.add_child(g)
	return g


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
		var dist := player.global_position.distance_to(area.global_position)
		if dist <= radius + 14.0 and (area.overlaps_body(player) or dist <= radius):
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
