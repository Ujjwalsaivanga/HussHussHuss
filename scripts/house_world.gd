class_name HouseWorld
extends Node2D

signal prompt_updated(text: String)
signal chase_timer_updated(time_left: float, active: bool)
signal chase_failed
signal ending_reached

var world_tilt_root: Node2D
var bg_layer: Node2D
var camera: Camera2D
var player: Player
var pet_cat: PetCat
var counterpart: Counterpart
var task_overlay: TaskOverlay

var all_items: Dictionary = {}

# Key world nodes
var showcase: Interactable
var mini_room_spr: Sprite2D
var mini_counterpart_spr: Sprite2D
var mini_glass_spr: Sprite2D
var real_glass: Sprite2D
var hung_dreamcatcher_spr: Sprite2D

var attic_darkness: ColorRect
var attic_fireplace: Interactable
var broom_item: Interactable
var dust_mess: Interactable
var glowing_chit: Interactable
var attic_hatch: Interactable

var notice_board: Interactable
var wall_hook: Interactable
var bedroom_drawer: Interactable
var bedroom_door: Interactable
var bedroom_door_blocker: StaticBody2D

var storage_box: Interactable
var suitcase: Interactable
var front_door: Interactable

var kitchen_door: Interactable
var kitchen_door_blocker: StaticBody2D
var kitchen_sink: Interactable
var dining_cloth: Interactable
var kitchen_chair: Interactable
var kitchen_crate: Interactable

var chase_obstacles_group: Node2D

# Dynamic states
var _shake: float = 0.0
var _flicker_timer: float = 0.0
var _cam_zoom_target: float = 1.0
var _cam_focus_pos: Vector2 = Vector2.ZERO
var _use_focus_cam: bool = false

var _counterpart_anim_active: bool = false
var _counterpart_anim_timer: float = 0.0

var _chase_time_left: float = GameState.CHASE_DURATION
var _chase_running: bool = false
var _footstep_timer: float = 0.0

func _ready() -> void:
	_build_world_tree()
	_populate_house()
	_connect_signals()
	_update_room_lighting()

	# Opening welcome line
	GameState.say([
		{"speaker": "Nora", "text": "Just a quiet afternoon at home... Let's tidy up the bedroom."},
		{"speaker": "Nora", "text": "That little miniature room in the showcase looks slightly crooked."}
	])

func _build_world_tree() -> void:
	var void_bg := ColorRect.new()
	void_bg.color = Color("130f16")
	void_bg.position = Vector2(-1000, -500)
	void_bg.size = Vector2(2200, 1000)
	void_bg.z_index = -30
	add_child(void_bg)

	world_tilt_root = Node2D.new()
	add_child(world_tilt_root)

	bg_layer = Node2D.new()
	bg_layer.z_index = -10
	bg_layer.set_script(_make_house_draw_script())
	bg_layer.set_meta("world", self)
	world_tilt_root.add_child(bg_layer)

	_create_house_colliders()

	chase_obstacles_group = Node2D.new()
	chase_obstacles_group.visible = false
	world_tilt_root.add_child(chase_obstacles_group)
	_build_chase_obstacles()

	player = Player.new()
	player.position = Vector2(-530, 0)
	player.z_index = 15
	world_tilt_root.add_child(player)

	pet_cat = PetCat.new()
	pet_cat.target = player
	pet_cat.z_index = 14
	world_tilt_root.add_child(pet_cat)
	pet_cat.snap_to_player()

	counterpart = Counterpart.new()
	counterpart.z_index = 16
	world_tilt_root.add_child(counterpart)

	# Dark overlay for Attic before fireplace lit
	attic_darkness = ColorRect.new()
	attic_darkness.color = Color(0.03, 0.02, 0.04, 0.86)
	attic_darkness.position = Vector2(-640, -390)
	attic_darkness.size = Vector2(420, 190)
	attic_darkness.z_index = 18
	world_tilt_root.add_child(attic_darkness)

	camera = Camera2D.new()
	camera.position = player.position + Vector2(0, -68)
	camera.limit_left = -636
	camera.limit_right = 670
	camera.limit_top = -385
	camera.limit_bottom = 95
	world_tilt_root.add_child(camera)

func _create_house_colliders() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	world_tilt_root.add_child(body)

	# Main ground floor (-640 to +680)
	_add_col(body, Vector2(20, 16), Vector2(1340, 32))
	# Attic floor (-640 to -220 at y = -220)
	_add_col(body, Vector2(-430, -204), Vector2(440, 32))
	# Outer walls & ceiling
	_add_col(body, Vector2(-636, -180), Vector2(16, 420))
	_add_col(body, Vector2(674, -100), Vector2(16, 260))
	_add_col(body, Vector2(-430, -386), Vector2(440, 16))

func _add_col(body: StaticBody2D, pos: Vector2, sz: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = sz
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)

func _populate_house() -> void:
	# === BEDROOM (-620 to -240) ===
	_make_decor("bed", "bed_cozy", Vector2(-565, 0))
	notice_board = _make_item({
		"id": "notice_board", "name": "Notice Board", "tex": "notice_board",
		"pos": Vector2(-490, -34), "size": Vector2(38, 28), "active": true
	})

	wall_hook = _make_item({
		"id": "wall_hook", "name": "Wall Hook", "tex": "wall_hook",
		"pos": Vector2(-445, -42), "size": Vector2(16, 18), "active": true
	})
	hung_dreamcatcher_spr = Sprite2D.new()
	hung_dreamcatcher_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hung_dreamcatcher_spr.texture = PixelArt.get_tex("icon_dreamcatcher_full")
	hung_dreamcatcher_spr.position = Vector2(0, 4)
	hung_dreamcatcher_spr.visible = false
	wall_hook.add_child(hung_dreamcatcher_spr)

	showcase = _make_item({
		"id": "showcase", "name": "Miniature Showcase", "tex": "showcase_intact",
		"pos": Vector2(-405, 0), "size": Vector2(48, 56), "active": true
	})
	mini_room_spr = Sprite2D.new()
	mini_room_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_room_spr.texture = PixelArt.get_tex("miniature_room")
	mini_room_spr.position = Vector2(0, -40)
	showcase.add_child(mini_room_spr)

	mini_counterpart_spr = Sprite2D.new()
	mini_counterpart_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_counterpart_spr.texture = PixelArt.get_tex("counterpart_idle")
	mini_counterpart_spr.scale = Vector2(0.32, 0.32)
	mini_counterpart_spr.position = Vector2(-6, -38)
	mini_counterpart_spr.visible = false
	showcase.add_child(mini_counterpart_spr)

	mini_glass_spr = Sprite2D.new()
	mini_glass_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_glass_spr.texture = PixelArt.get_tex("glass_intact")
	mini_glass_spr.scale = Vector2(0.45, 0.45)
	mini_glass_spr.position = Vector2(8, -36)
	showcase.add_child(mini_glass_spr)

	real_glass = Sprite2D.new()
	real_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	real_glass.texture = PixelArt.get_tex("glass_intact")
	real_glass.position = Vector2(-368, -22)
	real_glass.z_index = 6
	world_tilt_root.add_child(real_glass)

	bedroom_drawer = _make_item({
		"id": "bedroom_drawer", "name": "Bedroom Drawer", "tex": "drawer_closed",
		"pos": Vector2(-335, 0), "size": Vector2(30, 30), "active": true
	})

	bedroom_door = _make_item({
		"id": "bedroom_door", "name": "Bedroom Door", "tex": "bedroom_door_open",
		"pos": Vector2(-240, 0), "size": Vector2(36, 82), "active": true
	})
	bedroom_door.z_index = 4
	bedroom_door_blocker = _make_door_blocker(Vector2(-240, -40))

	# === ATTIC (-620 to -240, y = -220) ===
	attic_fireplace = _make_item({
		"id": "attic_fireplace", "name": "Attic Fireplace", "tex": "attic_fireplace_off",
		"pos": Vector2(-560, -220), "size": Vector2(44, 48), "active": true
	})
	broom_item = _make_item({
		"id": "broom", "name": "Broomstick", "tex": "broom",
		"pos": Vector2(-475, -220), "size": Vector2(16, 34), "active": true
	})
	dust_mess = _make_item({
		"id": "dust_mess", "name": "Dusty Mess", "tex": "dust_mess",
		"pos": Vector2(-395, -220), "size": Vector2(44, 18), "active": true
	})
	glowing_chit = _make_item({
		"id": "glowing_chit", "name": "Glowing Chit", "tex": "glowing_chit",
		"pos": Vector2(-395, -222), "size": Vector2(18, 14), "active": true
	})
	glowing_chit.visible = false
	attic_hatch = _make_item({
		"id": "attic_hatch", "name": "Attic Hatch", "tex": "hatch",
		"pos": Vector2(-285, -220), "size": Vector2(36, 14), "active": true
	})

	# === LIVING ROOM & FOYER (-60 to +340) ===
	storage_box = _make_item({
		"id": "storage_box", "name": "\"Mom's Stuff\" Box", "tex": "cupboard_with_box",
		"pos": Vector2(20, 0), "size": Vector2(48, 72), "active": true
	})
	_make_decor("sofa", "sofa", Vector2(105, 0))
	suitcase = _make_item({
		"id": "suitcase", "name": "Locked Suitcase", "tex": "suitcase_locked",
		"pos": Vector2(185, 0), "size": Vector2(30, 22), "active": true
	})
	front_door = _make_item({
		"id": "front_door", "name": "Front Door", "tex": "front_door_closed",
		"pos": Vector2(292, 0), "size": Vector2(36, 82), "active": true
	})
	front_door.z_index = 4

	# === KITCHEN (+340 to +660) ===
	kitchen_door = _make_item({
		"id": "kitchen_door", "name": "Kitchen Door", "tex": "kitchen_door_open",
		"pos": Vector2(342, 0), "size": Vector2(36, 82), "active": true
	})
	kitchen_door.z_index = 5
	kitchen_door_blocker = _make_door_blocker(Vector2(342, -40))

	kitchen_chair = _make_item({
		"id": "kitchen_chair", "name": "Kitchen Chair", "tex": "kitchen_chair",
		"pos": Vector2(405, 0), "size": Vector2(22, 28), "active": true
	})
	kitchen_sink = _make_item({
		"id": "kitchen_sink", "name": "Leaking Kitchen Tap", "tex": "sink_leaking",
		"pos": Vector2(470, 0), "size": Vector2(44, 40), "active": true
	})
	kitchen_crate = _make_item({
		"id": "kitchen_crate", "name": "Supply Crate", "tex": "kitchen_crate",
		"pos": Vector2(525, 0), "size": Vector2(24, 22), "active": true
	})
	_make_decor("counter", "kitchen_counter", Vector2(575, 0))
	dining_cloth = _make_item({
		"id": "dining_cloth", "name": "Dining Cloth", "tex": "dining_cloth",
		"pos": Vector2(575, -26), "size": Vector2(34, 18), "active": true
	})
	dining_cloth.z_index = 6
	_make_decor("fridge", "fridge", Vector2(636, 0))

func _make_decor(id: String, tex: String, pos: Vector2) -> void:
	var spr := Sprite2D.new()
	spr.name = id
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var t := PixelArt.get_tex(tex)
	spr.texture = t
	spr.position = pos + Vector2(0, -t.get_height() * 0.5)
	spr.z_index = 1
	world_tilt_root.add_child(spr)

func _make_item(cfg: Dictionary) -> Interactable:
	var item := Interactable.new()
	item.object_id = cfg.get("id", "")
	item.display_name = cfg.get("name", "")
	item.activatable = cfg.get("active", false)
	item.bounds_size = cfg.get("size", Vector2(24, 24))
	item.position = cfg.get("pos", Vector2.ZERO)
	item.z_index = 3
	world_tilt_root.add_child(item)
	item.setup_visual(cfg.get("tex", "stone"), true)
	all_items[item.object_id] = item
	return item

func _make_door_blocker(pos: Vector2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	b.position = pos
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(12, 80)
	cs.shape = sh
	cs.disabled = true
	b.add_child(cs)
	b.set_meta("shape", cs)
	world_tilt_root.add_child(b)
	return b

func _set_door_blocked(blocker: StaticBody2D, blocked: bool) -> void:
	var cs: CollisionShape2D = blocker.get_meta("shape")
	cs.set_deferred("disabled", not blocked)

func _build_chase_obstacles() -> void:
	var specs := [
		{"tex": "scattered_box", "x": -185.0},
		{"tex": "scattered_box", "x": -105.0},
		{"tex": "fallen_chair", "x": 55.0},
		{"tex": "scattered_box", "x": 145.0},
	]
	for sp in specs:
		var spr := Sprite2D.new()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var t := PixelArt.get_tex(sp["tex"])
		spr.texture = t
		spr.position = Vector2(sp["x"], -t.get_height() * 0.5)
		chase_obstacles_group.add_child(spr)

		var sb := StaticBody2D.new()
		sb.collision_layer = 2
		sb.collision_mask = 0
		sb.position = Vector2(sp["x"], -t.get_height() * 0.4)
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(t.get_width() - 4, t.get_height() - 4)
		cs.shape = rect
		cs.disabled = true
		sb.add_child(cs)
		sb.set_meta("shape", cs)
		chase_obstacles_group.add_child(sb)

func _set_chase_obstacles_active(active: bool) -> void:
	chase_obstacles_group.visible = active
	for ch in chase_obstacles_group.get_children():
		if ch is StaticBody2D:
			var cs: CollisionShape2D = ch.get_meta("shape")
			cs.set_deferred("disabled", not active)

func _connect_signals() -> void:
	player.action_interact.connect(_on_player_interact)
	player.nearest_changed.connect(_on_nearest_changed)
	counterpart.caught_player.connect(_on_counterpart_caught)
	GameState.stage_changed.connect(_on_stage_changed)
	GameState.chase_restart_requested.connect(_on_chase_restart)

func bind_task_overlay(ov: TaskOverlay) -> void:
	task_overlay = ov
	task_overlay.task_finished.connect(_on_task_finished)

func _on_nearest_changed(item: Interactable) -> void:
	if item == null:
		prompt_updated.emit("")
		return
	match item.object_id:
		"bedroom_door":
			if GameState.current_stage == GameState.Stage.FINAL_CHASE and not GameState.bedroom_door_open_chase:
				prompt_updated.emit("[E] Open Door")
			else:
				prompt_updated.emit("")
		"front_door":
			if GameState.has_golden_key:
				prompt_updated.emit("[E] Unlock Front Door")
			else:
				prompt_updated.emit("[E] Front Door (Locked)")
		"kitchen_door":
			if GameState.current_stage == GameState.Stage.HIDE_WARNING and not GameState.kitchen_door_closed:
				prompt_updated.emit("[E] Close & Hide Inside Kitchen")
			elif GameState.current_stage == GameState.Stage.KITCHEN_KNOCKS and GameState.knocks_done:
				prompt_updated.emit("[E] Open Kitchen Door")
			else:
				prompt_updated.emit("Kitchen Door")
		"kitchen_chair", "kitchen_crate":
			if GameState.current_stage == GameState.Stage.BARRICADE_KITCHEN:
				prompt_updated.emit("[E] Barricade Door with " + item.display_name)
			else:
				prompt_updated.emit(item.display_name)
		_:
			prompt_updated.emit("[E] Interact — " + item.display_name)

func _process(delta: float) -> void:
	_update_camera(delta)
	_update_shake(delta)
	_update_attic_darkness()
	_update_counterpart_mirror(delta)
	_update_chase(delta)
	bg_layer.queue_redraw()

func _update_camera(delta: float) -> void:
	var target_pos: Vector2
	if _use_focus_cam:
		target_pos = _cam_focus_pos
	else:
		var cam_y := -290.0 if player.position.y < -120.0 else -82.0
		target_pos = Vector2(player.position.x, cam_y)
	camera.position = camera.position.lerp(target_pos, minf(delta * 8.0, 1.0))
	camera.zoom = camera.zoom.lerp(Vector2(_cam_zoom_target, _cam_zoom_target), minf(delta * 7.5, 1.0))

func _update_shake(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 15.0, 0.0)
		camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	else:
		camera.offset = Vector2.ZERO

func _update_attic_darkness() -> void:
	var in_attic := player.position.y < -120.0
	attic_darkness.visible = in_attic and not GameState.attic_lit

func _update_counterpart_mirror(delta: float) -> void:
	if not _counterpart_anim_active:
		return
	_counterpart_anim_timer += delta
	# Phase A (0..1.1s): copies player offset, then Phase B (1.1..2.0s): moves independently ahead & drops glass!
	if _counterpart_anim_timer < 1.1:
		mini_counterpart_spr.position.x = clampf((player.position.x - showcase.position.x) * 0.2, -10.0, 10.0)
	elif _counterpart_anim_timer < 1.9:
		mini_counterpart_spr.position.x = lerpf(mini_counterpart_spr.position.x, 8.0, delta * 6.0)
	else:
		_counterpart_anim_active = false
		_trigger_glass_shatter_consequence()

func _update_chase(delta: float) -> void:
	if GameState.current_stage == GameState.Stage.BARRICADE_KITCHEN and not GameState.is_modal_open:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.34
			SoundManager.play_sfx("step", -11.0, 0.72)

	if not _chase_running or GameState.is_modal_open:
		return
	_chase_time_left = maxf(_chase_time_left - delta, 0.0)
	chase_timer_updated.emit(_chase_time_left, true)
	if _chase_time_left <= 0.0:
		_on_counterpart_caught()

func _update_room_lighting() -> void:
	if _flicker_timer > 0.0:
		return
	match GameState.current_stage:
		GameState.Stage.OPENING_MINIATURE, GameState.Stage.ATTIC_LIGHT, GameState.Stage.ATTIC_CLEAN:
			modulate = Color(1.0, 0.98, 0.95, 1.0)
		GameState.Stage.ATTIC_CHIT, GameState.Stage.COUNTERPART_DROP, GameState.Stage.TASK_SINK, GameState.Stage.TASK_DIARY:
			modulate = Color(0.95, 0.93, 0.96, 1.0)
		GameState.Stage.TASK_NOTICE_BOARD, GameState.Stage.TASK_DINING_CLOTH, GameState.Stage.TASK_SUITCASE, GameState.Stage.RESTORE_DREAMCATCHER:
			modulate = Color(0.88, 0.85, 0.92, 1.0)
		GameState.Stage.HIDE_WARNING, GameState.Stage.BARRICADE_KITCHEN, GameState.Stage.KITCHEN_KNOCKS, GameState.Stage.HANG_DREAMCATCHER:
			modulate = Color(0.76, 0.74, 0.84, 1.0)
		GameState.Stage.SEARCH_DRAWER, GameState.Stage.FINAL_CHASE:
			modulate = Color(0.68, 0.65, 0.76, 1.0)

# ========================
# INTERACTIONS
# ========================

func _on_player_interact(target: Interactable) -> void:
	if target == null or GameState.is_modal_open:
		return

	match target.object_id:
		"showcase":
			_interact_showcase()
		"attic_fireplace":
			_interact_attic_fireplace()
		"broom":
			_interact_broom()
		"dust_mess":
			_interact_dust_mess()
		"glowing_chit":
			_interact_glowing_chit()
		"attic_hatch":
			_interact_attic_hatch()
		"kitchen_sink":
			_interact_task_object("sink", GameState.Stage.TASK_SINK, kitchen_sink.position + Vector2(0, -24))
		"storage_box":
			_interact_task_object("diary", GameState.Stage.TASK_DIARY, storage_box.position + Vector2(0, -48))
		"notice_board":
			_interact_task_object("notice_board", GameState.Stage.TASK_NOTICE_BOARD, notice_board.position + Vector2(0, -14))
		"dining_cloth":
			_interact_task_object("dining_cloth", GameState.Stage.TASK_DINING_CLOTH, dining_cloth.position + Vector2(0, -10))
		"suitcase":
			_interact_task_object("suitcase", GameState.Stage.TASK_SUITCASE, suitcase.position + Vector2(0, -14))
		"kitchen_door":
			_interact_kitchen_door()
		"kitchen_chair", "kitchen_crate":
			_interact_barricade_prop(target)
		"wall_hook":
			_interact_wall_hook()
		"bedroom_drawer":
			_interact_bedroom_drawer()
		"bedroom_door":
			_interact_bedroom_door()
		"front_door":
			_interact_front_door()

func _interact_showcase() -> void:
	if GameState.current_stage == GameState.Stage.OPENING_MINIATURE and not GameState.miniature_tilted:
		GameState.miniature_tilted = true
		player.movement_locked = true
		SoundManager.play_sfx("tilt")
		GameState.caption("[A heavy groan echoes as the bedroom floor tilts...]", 3.2)

		var tw := create_tween()
		tw.tween_property(mini_room_spr, "rotation_degrees", -18.0, 0.35)
		tw.parallel().tween_property(world_tilt_root, "rotation_degrees", -4.5, 0.45)
		tw.tween_property(world_tilt_root, "rotation_degrees", 4.0, 0.4)
		tw.tween_property(world_tilt_root, "rotation_degrees", 0.0, 0.25)
		tw.tween_callback(func():
			_shake = 5.0
			SoundManager.play_sfx("crash", -8.0)
			SoundManager.set_music_phase(SoundManager.MusicPhase.MYSTICAL)
			player.position = Vector2(-430, -220)
			pet_cat.snap_to_player()
			player.movement_locked = false
			GameState.advance_to(GameState.Stage.ATTIC_LIGHT)
			GameState.say([
				{"speaker": "Nora", "text": "Whoa—the floor gave way! We fell into the attic!"},
				{"speaker": "Nora", "text": "It's freezing and pitch dark up here. Let's light that fireplace."}
			])
		)
	elif GameState.current_stage >= GameState.Stage.HANG_DREAMCATCHER:
		GameState.say([{"speaker": "Nora", "text": "The showcase glass is shattered... and the miniature room is completely empty."}])
	else:
		GameState.say([{"speaker": "Nora", "text": "The miniature room sits silently behind the glass."}])

func _interact_attic_fireplace() -> void:
	if GameState.attic_lit:
		return
	GameState.attic_lit = true
	attic_fireplace.setup_visual("attic_fireplace_on", true)
	SoundManager.play_sfx("fire_light")
	GameState.caption("[Fireplace crackles warmly, illuminating the dusty attic]", 3.0)
	GameState.advance_to(GameState.Stage.ATTIC_CLEAN)
	GameState.say([{"speaker": "Nora", "text": "Better! Look at all this dust... there's a broomstick nearby."}])

func _interact_broom() -> void:
	if GameState.has_broom:
		return
	GameState.has_broom = true
	broom_item.visible = false
	broom_item.set_held(true)
	SoundManager.play_sfx("click")
	GameState.say([{"speaker": "Nora", "text": "Got the broomstick. Let's sweep away that messy pile."}])

func _interact_dust_mess() -> void:
	if not GameState.has_broom:
		GameState.say([{"speaker": "Nora", "text": "Too thick to clear by hand. Look for a broomstick."}])
		return
	if GameState.attic_cleaned:
		return
	GameState.attic_cleaned = true
	dust_mess.visible = false
	dust_mess.set_held(true)
	glowing_chit.visible = true
	SoundManager.play_sfx("broom_sweep")
	SoundManager.play_sfx("chit")
	GameState.caption("[Sweeping clears the dust, revealing an eerie glowing note]", 3.0)
	GameState.advance_to(GameState.Stage.ATTIC_CHIT)

func _interact_glowing_chit() -> void:
	if GameState.chit_read:
		return
	GameState.chit_read = true
	glowing_chit.visible = false
	glowing_chit.set_held(true)
	SoundManager.play_sfx("chit")
	SoundManager.set_music_phase(SoundManager.MusicPhase.MYSTERY)
	GameState.advance_to(GameState.Stage.COUNTERPART_DROP)
	GameState.say([
		{"speaker": "Narration", "text": "The glowing chit reads: 'What shifts above wakes what waits below. Return to your room.'"},
		{"speaker": "Nora", "text": "Something feels wrong... Let's climb down the hatch."}
	])

func _interact_attic_hatch() -> void:
	if GameState.current_stage < GameState.Stage.COUNTERPART_DROP:
		GameState.say([{"speaker": "Nora", "text": "I shouldn't leave before checking what's hidden up here."}])
		return
	SoundManager.play_sfx("door_open")
	player.position = Vector2(-315, 0)
	pet_cat.snap_to_player()
	if not GameState.counterpart_dropped_glass:
		mini_counterpart_spr.visible = true
		_counterpart_anim_active = true
		_counterpart_anim_timer = 0.0

func _trigger_glass_shatter_consequence() -> void:
	if GameState.counterpart_dropped_glass:
		return
	GameState.counterpart_dropped_glass = true
	mini_glass_spr.visible = false
	_shake = 4.5
	SoundManager.play_sfx("glass_shatter", -5.0)
	real_glass.texture = PixelArt.get_tex("glass_shards")
	real_glass.position = Vector2(-368, -4)
	GameState.caption("[Glass shatters violently across the bedroom floor!]", 3.5)
	GameState.advance_to(GameState.Stage.TASK_SINK)
	GameState.say([
		{"speaker": "Nora", "text": "Did you see that?! The figure inside the miniature moved BEFORE I did!"},
		{"speaker": "Counterpart", "text": "It doesn't copy you forever. Eventually, it takes your place."},
		{"speaker": "Nora", "text": "Listen—water is leaking in the kitchen. Follow the clues!"}
	])

func _interact_task_object(task_id: String, required_stage: int, focus_pos: Vector2) -> void:
	if GameState.current_stage != required_stage:
		GameState.say([{"speaker": "Nora", "text": "Not right now—let's follow the current clue first."}])
		return
	_cam_focus_pos = focus_pos
	_cam_zoom_target = 1.65
	_use_focus_cam = true
	task_overlay.open_task(task_id)

func _on_task_finished(task_id: String, completed: bool) -> void:
	_use_focus_cam = false
	_cam_zoom_target = 1.0
	if not completed:
		return

	match task_id:
		"sink":
			GameState.sink_fixed = true
			kitchen_sink.setup_visual("sink_fixed", true)
			GameState.advance_to(GameState.Stage.TASK_DIARY)
			GameState.say([{"speaker": "Nora", "text": "Leak fixed! Now check high in the living room for Mother's things."}])
		"diary":
			GameState.diary_read = true
			GameState.advance_to(GameState.Stage.TASK_NOTICE_BOARD)
			GameState.say([
				{"speaker": "Nora", "text": "Mom held the exact same miniature in that photo..."},
				{"speaker": "Mother", "text": "It doesn't copy you forever. Eventually, it takes your place."}
			])
		"notice_board":
			GameState.notice_board_done = true
			GameState.add_item("dreamcatcher_incomplete")
			GameState.advance_to(GameState.Stage.TASK_DINING_CLOTH)
			GameState.say([{"speaker": "Nora", "text": "Found Mother's woven dreamcatcher! One tassel is missing—maybe the kitchen holds the next clue."}])
		"dining_cloth":
			GameState.dining_cloth_done = true
			dining_cloth.setup_visual("dining_cloth_lifted", true)
			GameState.add_item("code_paper")
			GameState.advance_to(GameState.Stage.TASK_SUITCASE)
			GameState.say([{"speaker": "Nora", "text": "A folded paper with the code " + GameState.SUITCASE_CODE + "! That must unlock the living room suitcase."}])
		"suitcase":
			GameState.suitcase_done = true
			suitcase.setup_visual("suitcase_open", true)
			GameState.add_item("missing_tassel")
			GameState.advance_to(GameState.Stage.RESTORE_DREAMCATCHER)
			GameState.say([{"speaker": "Nora", "text": "The missing tassel! Click 'Combine' in the inventory bar to restore the dreamcatcher."}])
		"drawer":
			_trigger_golden_key_clang_and_chase()

func _interact_kitchen_door() -> void:
	if GameState.current_stage == GameState.Stage.HIDE_WARNING and not GameState.kitchen_door_closed:
		if player.position.x < 342.0:
			player.position.x = 370.0
			pet_cat.snap_to_player()
		GameState.kitchen_door_closed = true
		kitchen_door.setup_visual("kitchen_door_closed", true)
		_set_door_blocked(kitchen_door_blocker, true)
		SoundManager.play_sfx("door_close")
		GameState.advance_to(GameState.Stage.BARRICADE_KITCHEN)
		GameState.caption("[Footsteps approaching rapidly down the hallway...]", 3.5)
	elif GameState.current_stage == GameState.Stage.KITCHEN_KNOCKS and GameState.knocks_done:
		kitchen_door.setup_visual("kitchen_door_open", true)
		_set_door_blocked(kitchen_door_blocker, false)
		kitchen_chair.position = Vector2(415, 0)
		kitchen_crate.position = Vector2(525, 0)
		SoundManager.play_sfx("door_open")
		_shake = 5.5
		SoundManager.play_sfx("crash", -5.0)
		GameState.caption("[A loud crash echoes from the bedroom!]", 3.6)
		showcase.setup_visual("showcase_shattered", true)
		mini_counterpart_spr.visible = false
		GameState.advance_to(GameState.Stage.HANG_DREAMCATCHER)
		GameState.say([{"speaker": "Nora", "text": "That crash came from my bedroom! Let's hurry back."}])

func _interact_barricade_prop(prop: Interactable) -> void:
	if GameState.current_stage != GameState.Stage.BARRICADE_KITCHEN:
		return
	if prop.position.x <= 378.0:
		return
	GameState.barricade_count += 1
	prop.position.x = 362.0 + (GameState.barricade_count - 1) * 14.0
	SoundManager.play_sfx("barricade")
	if GameState.barricade_count >= 2:
		_start_knock_sequence()

func _start_knock_sequence() -> void:
	GameState.advance_to(GameState.Stage.KITCHEN_KNOCKS)
	player.movement_locked = true
	await get_tree().create_timer(1.1).timeout
	for i in range(3):
		SoundManager.play_sfx("knock", -4.0)
		_shake = 2.5
		var tw := create_tween()
		tw.tween_property(kitchen_door, "position:x", 344.0, 0.05)
		tw.tween_property(kitchen_door, "position:x", 342.0, 0.08)
		GameState.caption("[KNOCK. KNOCK. KNOCK.] (%d/3)" % (i + 1), 1.4)
		await get_tree().create_timer(0.62).timeout

	SoundManager.play_sfx("voice_mother", -6.0)
	player.movement_locked = false
	GameState.knocks_done = true
	GameState.say([
		{"speaker": "Mother", "text": "I know you're in there."},
		{"speaker": "Nora", "text": "...That sounded just like Mom. Wait a second—it's quiet now. Let's open the door."}
	])

func _interact_wall_hook() -> void:
	if GameState.current_stage != GameState.Stage.HANG_DREAMCATCHER or GameState.dreamcatcher_hung:
		return
	if not GameState.has_item("dreamcatcher_restored"):
		return
	GameState.dreamcatcher_hung = true
	GameState.remove_item("dreamcatcher_restored")
	hung_dreamcatcher_spr.visible = true
	bedroom_drawer.setup_visual("drawer_open", true)
	SoundManager.play_sfx("chime")
	SoundManager.play_sfx("door_open", -10.0)
	GameState.caption("[A bedroom drawer creaks open nearby]", 3.0)
	GameState.advance_to(GameState.Stage.SEARCH_DRAWER)
	GameState.say([{"speaker": "Nora", "text": "The miniature is empty... and the drawer just popped open!"}])

func _interact_bedroom_drawer() -> void:
	if GameState.current_stage != GameState.Stage.SEARCH_DRAWER or GameState.has_golden_key:
		return
	_cam_focus_pos = bedroom_drawer.position + Vector2(0, -18)
	_cam_zoom_target = 1.65
	_use_focus_cam = true
	task_overlay.open_task("drawer")

func _trigger_golden_key_clang_and_chase() -> void:
	GameState.has_golden_key = true
	GameState.add_item("golden_key")
	_shake = 8.0
	SoundManager.play_sfx("clang_rumble", -3.0)
	GameState.caption("[CLANG!! A deep distorted rumble shakes the entire house!]", 3.5)

	# Brief bedroom light flicker + evil laugh
	_flicker_timer = 0.7
	modulate = Color(0.25, 0.22, 0.3, 1.0)
	await get_tree().create_timer(0.15).timeout
	modulate = Color(0.95, 0.9, 0.95, 1.0)
	await get_tree().create_timer(0.15).timeout
	modulate = Color(0.3, 0.24, 0.32, 1.0)
	await get_tree().create_timer(0.18).timeout
	_flicker_timer = 0.0
	_update_room_lighting()

	SoundManager.play_sfx("evil_laugh", -6.0)
	_activate_chase_state()

func _activate_chase_state() -> void:
	GameState.advance_to(GameState.Stage.FINAL_CHASE)
	SoundManager.set_music_phase(SoundManager.MusicPhase.CHASE)
	bedroom_door.setup_visual("bedroom_door_closed", true)
	_set_door_blocked(bedroom_door_blocker, true)
	_set_chase_obstacles_active(true)
	_chase_time_left = GameState.CHASE_DURATION
	_chase_running = true
	chase_timer_updated.emit(_chase_time_left, true)
	counterpart.start_chase(Vector2(-595, 0), player)
	GameState.show_warning("ESCAPE! RUN TO THE FRONT DOOR!", Color("ff4757"))

func _on_chase_restart() -> void:
	player.position = Vector2(-345, 0)
	pet_cat.snap_to_player()
	player.movement_locked = false
	_activate_chase_state()

func _on_counterpart_caught() -> void:
	if not _chase_running:
		return
	_chase_running = false
	counterpart.stop_chase()
	player.movement_locked = true
	SoundManager.play_sfx("error", -5.0)
	chase_timer_updated.emit(0.0, false)
	chase_failed.emit()

func _interact_bedroom_door() -> void:
	if GameState.current_stage == GameState.Stage.FINAL_CHASE and not GameState.bedroom_door_open_chase:
		GameState.bedroom_door_open_chase = true
		bedroom_door.setup_visual("bedroom_door_open", true)
		_set_door_blocked(bedroom_door_blocker, false)
		SoundManager.play_sfx("door_open", -6.0)
		_on_nearest_changed(bedroom_door)

func _interact_front_door() -> void:
	if GameState.current_stage != GameState.Stage.FINAL_CHASE:
		GameState.say([{"speaker": "Nora", "text": "The front door is locked. I don't have the golden key yet."}])
		return
	if not GameState.has_golden_key:
		return
	GameState.front_door_unlocked = true
	_chase_running = false
	counterpart.stop_chase()
	player.movement_locked = true
	front_door.setup_visual("front_door_open", true)
	SoundManager.play_sfx("door_open", -5.0)
	chase_timer_updated.emit(_chase_time_left, false)
	GameState.advance_to(GameState.Stage.ENDING)
	ending_reached.emit()

func _on_stage_changed(new_stage: int) -> void:
	_update_room_lighting()
	if new_stage == GameState.Stage.HIDE_WARNING:
		SoundManager.set_music_phase(SoundManager.MusicPhase.TENSE)
		GameState.show_warning("GETTING CLOSER...", Color("ff4757"))
		SoundManager.play_sfx("evil_laugh", -7.0)
		GameState.caption("[A distorted laugh echoes through the house]", 3.2)
		SoundManager.play_sfx("voice_mother", -8.0)
		GameState.say([
			{"speaker": "Mother", "text": "Darling, hide."},
			{"speaker": "Nora", "text": "Run to the kitchen and shut the door!"}
		])

func _make_house_draw_script() -> GDScript:
	var s := GDScript.new()
	s.source_code = """extends Node2D
func _draw():
	# Bedroom (-640..-240), Hallway (-240..-60), Living Room (-60..340), Kitchen (340..680)
	# Main floor walls
	draw_rect(Rect2(-640, -196, 400, 196), Color("4a3744")) # Bedroom warm plum-brown
	draw_rect(Rect2(-240, -196, 180, 196), Color("3c323b")) # Hallway
	draw_rect(Rect2(-60, -196, 400, 196), Color("453b36"))  # Living room warm taupe
	draw_rect(Rect2(340, -196, 340, 196), Color("3e484a"))  # Kitchen sage-slate

	# Wainscot trim & floor
	draw_rect(Rect2(-640, -56, 1320, 56), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-640, -58, 1320, 3), Color("69452f"))
	draw_rect(Rect2(-640, 0, 1320, 22), Color("754b31"))
	for x in range(-620, 680, 36):
		draw_line(Vector2(x, 0), Vector2(x, 22), Color("52321e"), 1.0)
	draw_line(Vector2(-640, 0), Vector2(680, 0), Color("1c161d"), 2.0)

	# Room dividers (doorframes)
	draw_rect(Rect2(-246, -196, 12, 114), Color("291d24"))
	draw_rect(Rect2(336, -196, 12, 114), Color("291d24"))

	# Attic (-640..-220, y = -380..-220)
	draw_rect(Rect2(-640, -380, 420, 160), Color("2e252b"))
	draw_rect(Rect2(-640, -220, 420, 16), Color("5c3d28"))
	draw_line(Vector2(-640, -220), Vector2(-220, -220), Color("1c161d"), 2.0)
	# Attic roof rafters
	for x in range(-600, -230, 70):
		draw_line(Vector2(x, -380), Vector2(x + 28, -320), Color("452c1e"), 4.0)
"""
	s.reload()
	return s
