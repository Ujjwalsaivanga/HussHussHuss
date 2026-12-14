extends RoomBase

const LIGHT_TORCH_PANEL_SCENE: PackedScene = preload("res://scenes/LightTorchPanel.tscn")

const STAIRS_POS := Vector2(76.0, 174.0)
const KITCHEN_DOOR_POS := Vector2(592.0, 156.0)
const FIREPLACE_POS := Vector2(320.0, 152.0)
const FIREPLACE_INTERACT_POS := Vector2(320.0, 166.0)
const TORCH_PICKUP_POS := Vector2(284.0, 162.0)
const CART_TEXTURE_PATH := "res://assets/living/cart.png"
const CART_SIZE := Vector2(44.0, 52.0)
const CART_HEIGHT := 52.0
const CART_MOVE_RATIO := 0.6
const CART_INTERACT_RADIUS := 42.0
const CART_TARGET_POS := Vector2(512.0, 204.0)
const CART_TARGET_SIZE := Vector2(62.0, 72.0)
const CUPBOARD_INTERACT_POS := Vector2(512.0, 190.0)
const BOX_CLICK_RECT := Rect2(482.0, 62.0, 42.0, 34.0)
const CUPBOARD_CLICK_RECT := Rect2(484.0, 62.0, 56.0, 108.0)
const FRONT_DOOR_POS := Vector2(566.0, 332.0)

var _tex := {}
var _fp_frames: Array[Texture2D] = []
var _fp_anim_time: float = 0.0
var _world_torch: Area2D
var _world_torch_sprite: Sprite2D
var _world_torch_mat: ShaderMaterial
var _torch_tex_1: Texture2D
var _torch_tex_4: Texture2D
var _picking_up: bool = false
var _light_panel: LightTorchPanel
var _pending_fly_from: Vector2 = Vector2.ZERO
var _pending_complete: bool = false
var _fp_loop_active: bool = false
var _cart: CharacterBody2D
var _cart_sprite: Sprite2D
var _cart_outline: Line2D
var _cart_target: Area2D
var _cart_target_shape: CollisionShape2D
var _grab_icon: Node2D
var _cart_grabbed: bool = false
var on_cart: bool = false
var _cart_jumping: bool = false
var _cart_snapping: bool = false
var _cart_roll_timer: float = 0.0
var _cart_wobble_time: float = 0.0
var _climb_side: Vector2 = Vector2.RIGHT
var _cart_jump_tween: Tween
var _cart_snap_tween: Tween
var _cupboard_box_top: Sprite2D
var _cupboard_box_mat: ShaderMaterial
var _box_video_cutscene: BoxVideoCutscenePanel
var _box_cutscene: BoxCutscenePanel
var _kitchen_door_nudge_bright: bool = false
var _chase_setup_done: bool = false
var _chase_sliding_obs: StaticBody2D
var _chase_front_door_node: Node2D
var _chase_door_handle: Node2D
var _chase_key_turn_node: Node2D
var _chase_unlock_pct: float = 0.0
var _chase_escape_light_node: Node2D


func _ready() -> void:
	room_id = "living"
	room_title = "Living Room"
	default_spawn = Vector2(76.0, 184.0)
	default_facing = Vector2.RIGHT

	_exits = [
		{
			"pos": STAIRS_POS,
			"radius": 38.0,
			"label": "E - Go upstairs to Bedroom",
			"target_room": "bedroom",
			"target_tag": "from_living",
			"spawn_tag": "from_bedroom",
			"spawn_pos": Vector2(76.0, 184.0),
		},
		{
			"pos": KITCHEN_DOOR_POS,
			"radius": 36.0,
			"label": "E - Enter Kitchen",
			"target_room": "kitchen",
			"target_tag": "from_living",
			"spawn_tag": "from_kitchen",
			"spawn_pos": Vector2(582.0, 172.0),
		},
	]

	for key in [
		"wall", "floor", "ladder", "rug",
		"window_curtains", "clock", "ceiling_lamp", "shelf_cat", "shelf_frame", "banner"
	]:
		var p: String = "res://assets/living/" + String(key) + ".png"
		if key == "floor":
			p = "res://assets/bedroom/room_empty.png"
		var t := Player._load_tex(p)
		if t == null:
			_missing_assets.append(p)
		_tex[key] = t

	_fp_frames.clear()
	for i in range(6):
		var fp := "res://assets/living/fireplace_%d.png" % i
		var ft := Player._load_tex(fp)
		if ft == null:
			_missing_assets.append(fp)
		_fp_frames.append(ft)

	_torch_tex_1 = Player._load_tex("res://assets/items/torch_1.png")
	if _torch_tex_1 == null:
		_missing_assets.append("res://assets/items/torch_1.png")
	_torch_tex_4 = Player._load_tex("res://assets/items/torch_4.png")
	if _torch_tex_4 == null:
		_missing_assets.append("res://assets/items/torch_4.png")

	var gs := _get_game_state()
	var launch_after_box := false
	if not Engine.has_meta("used_after_box") and "--after-box" in OS.get_cmdline_user_args():
		Engine.set_meta("used_after_box", true)
		launch_after_box = true
		if gs != null:
			gs.lamp_puzzle_solved = true
			gs.torch_collected = true
			gs.torch_lit = true
			gs.miniature_double_seen = true
			gs.box_collected = false
			gs.cart_placed = true
			gs.story_step = 4

	_setup_room_common()
	if player != null:
		player.set_darkness_light_enabled(false)

	if gs != null and not gs.story_step_changed.is_connected(_on_story_step_changed):
		gs.story_step_changed.connect(_on_story_step_changed)
	if gs != null and int(gs.story_step) >= 4:
		_setup_cart()

	_spawn_world_torch()
	_setup_light_panel()
	_setup_cupboard_box()
	if launch_after_box:
		_jump_to_cupboard_box()
		if _cupboard_box_top != null:
			_cupboard_box_top.visible = false
		set_modal_open(true)
		call_deferred("_on_box_video_finished")
	elif gs != null and String(gs.spawn_tag) == "at_box":
		gs.spawn_tag = ""
		_jump_to_cupboard_box()
	elif gs != null and bool(gs.miniature_double_seen) and not bool(gs.box_collected) and not bool(gs.sink_leak_active) and not bool(gs.hide_seek_done):
		gs.set_objective("Follow the riddle and check the Living Room cupboard.")
		call_deferred("_show_dialogue", "Box Riddle", String(gs.get("BOX_RIDDLE_TEXT")))
	_update_y_sort()

	if _backdrop != null:
		_backdrop.queue_redraw()
	_sync_fireplace_loop()


func _exit_tree() -> void:
	_fp_loop_active = false
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("StopLoopSFX"):
		am.StopLoopSFX("world", "fire_crackle")


func _sync_fireplace_loop() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am == null:
		return
	var target_vol := -19.0 if (_modal_open or bool(am.get("_tension_mode"))) else -12.5
	if not _fp_loop_active and am.has_method("PlayLoopSFX"):
		_fp_loop_active = am.PlayLoopSFX("world", "fire_crackle", target_vol)
	elif _fp_loop_active and am.has_method("SetLoopSFXVolume"):
		am.SetLoopSFXVolume("world", "fire_crackle", target_vol)


func _jump_to_cupboard_box() -> void:
	var gs := _get_game_state()
	if gs != null:
		gs.cart_placed = true
		gs.cart_position = CART_TARGET_POS
	if _cart == null:
		_setup_cart()
	if _cart != null:
		_cart.global_position = room_world.to_global(CART_TARGET_POS) if room_world != null else CART_TARGET_POS
	on_cart = true
	_cart_grabbed = false
	_cart_jumping = false
	_climb_side = Vector2.LEFT
	if player != null and _cart != null:
		player.global_position = _cart.global_position
		player.visual_height_offset = -CART_HEIGHT
		if player.shadow_sprite != null:
			player.shadow_sprite.position = Vector2(0.0, -CART_HEIGHT)
		player.movement_locked = true
		player.set_facing(Vector2.UP)
	_update_y_sort()


func _spawn_world_torch() -> void:
	var gs := _get_game_state()
	if gs != null and bool(gs.torch_collected):
		return

	_world_torch = Area2D.new()
	_world_torch.name = "WorldTorch"
	_world_torch.position = TORCH_PICKUP_POS
	_world_torch.collision_layer = 2
	_world_torch.collision_mask = 1

	var shadow := Sprite2D.new()
	shadow.z_as_relative = false
	shadow.z_index = -5
	shadow.texture = Player._create_oval_shadow_tex(14, 6, 0.28)
	_world_torch.add_child(shadow)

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
	_world_torch_mat = ShaderMaterial.new()
	_world_torch_mat.shader = shader

	_world_torch_sprite = Sprite2D.new()
	_world_torch_sprite.texture = _torch_tex_1 if _torch_tex_1 != null else Player._create_placeholder_tex(28, 120, Color("#7c4b32"))
	_world_torch_sprite.flip_v = false
	_world_torch_sprite.scale = Vector2(0.24, 0.24)
	_world_torch_sprite.position = Vector2(0.0, -21.0)
	_world_torch_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_torch_sprite.material = _world_torch_mat
	_world_torch.add_child(_world_torch_sprite)

	var shape := CircleShape2D.new()
	shape.radius = 22.0
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0.0, -14.0)
	_world_torch.add_child(col)

	room_world.add_child(_world_torch)
	register_sort_entity(_world_torch)


func _setup_light_panel() -> void:
	_light_panel = LIGHT_TORCH_PANEL_SCENE.instantiate() as LightTorchPanel
	add_child(_light_panel)
	_light_panel.task_completed.connect(_on_torch_task_completed)
	_light_panel.panel_closed.connect(_on_torch_panel_closed)


func _process(delta: float) -> void:
	super._process(delta)
	var dt := minf(delta, 0.05)
	_fp_anim_time += dt
	if _backdrop != null:
		_backdrop.queue_redraw()

	_sync_fireplace_loop()

	if _world_torch != null and is_instance_valid(_world_torch) and _world_torch_mat != null and player != null:
		var near := player.global_position.distance_to(_world_torch.global_position) <= 44.0
		_world_torch_mat.set_shader_parameter("outline_alpha", 1.0 if near else 0.0)

	if _cart != null and is_instance_valid(_cart) and player != null:
		var near_cart := player.global_position.distance_to(_cart.global_position) <= CART_INTERACT_RADIUS
		if _cart_outline != null:
			_cart_outline.visible = near_cart and not _cart_jumping and not on_cart
		if _grab_icon != null:
			_grab_icon.visible = _cart_grabbed
			_grab_icon.position.x = -14.0 if player.sprite.flip_h else 14.0
		if on_cart or _cart_jumping:
			player.z_index = _cart.z_index + 1

	if _cupboard_box_mat != null:
		if _modal_open or _is_box_collected():
			_cupboard_box_mat.set_shader_parameter("outline_alpha", 0.0)
		elif _can_open_cupboard_box():
			_cupboard_box_mat.set_shader_parameter("outline_alpha", 1.0)
		elif _cart_at_cupboard():
			_cupboard_box_mat.set_shader_parameter("outline_alpha", 0.45 + 0.30 * sin(_fp_anim_time * 5.0))
		else:
			_cupboard_box_mat.set_shader_parameter("outline_alpha", 0.0)


func _physics_process(delta: float) -> void:
	var gs_ch := _get_game_state()
	if gs_ch != null and bool(gs_ch.get("chase_active")):
		var fc := get_node_or_null("/root/FinalChaseController") as FinalChaseController
		if fc != null and fc.is_chase_active() and FinalChaseController.ESCAPE_DOOR == "kitchen_back" and player != null and room_world != null:
			if player.global_position.distance_to(room_world.to_global(KITCHEN_DOOR_POS)) <= 28.0:
				_play_sfx("world", "door_open")
				gs_ch.change_room("kitchen", "from_living")
		return
	if _cart == null or not is_instance_valid(_cart) or player == null:
		return

	var hold_e := Input.is_key_pressed(KEY_E) or (gs_ch != null and bool(gs_ch.get("touch_interact_held")))
	if not _cart_grabbed and not on_cart and not _cart_jumping and not _cart_snapping \
			and hold_e \
			and player.global_position.distance_to(_cart.global_position) <= CART_INTERACT_RADIUS:
		_start_cart_grab()
	if _cart_grabbed and not hold_e:
		_release_cart()

	player.movement_speed_scale = 1.0
	var moved_cart := false
	if _cart_grabbed and not _cart_jumping and not _cart_snapping:
		player.movement_speed_scale = CART_MOVE_RATIO
		var input_vec := player._read_move_input()
		if input_vec.length_squared() > 0.0:
			var motion := input_vec.normalized() * Player.MOVE_SPEED * CART_MOVE_RATIO * delta
			if player.test_move(player.global_transform, motion):
				player.movement_speed_scale = 0.0
			else:
				var collision := _cart.move_and_collide(motion)
				if collision != null:
					var ratio := 0.0
					if motion.length_squared() > 0.001:
						ratio = clampf(collision.get_travel().length() / motion.length(), 0.0, 1.0)
					player.movement_speed_scale = CART_MOVE_RATIO * ratio
					moved_cart = ratio > 0.0
					if moved_cart:
						_play_cart_roll(delta)
				else:
					moved_cart = true
					_play_cart_roll(delta)
				var gs := _get_game_state()
				if gs != null:
					gs.cart_position = _cart.global_position

	if _cart_sprite != null:
		if moved_cart:
			_cart_wobble_time += delta * 24.0
			_cart_sprite.position.y = -CART_SIZE.y * 0.5 + roundf(sin(_cart_wobble_time) * 0.5)
		else:
			_cart_sprite.position.y = -CART_SIZE.y * 0.5

	_update_cart_placement_flag()


func _on_story_step_changed(step: int) -> void:
	if step >= 4 and _cart == null:
		_setup_cart()


func _setup_cart() -> void:
	if room_world == null or player == null or _cart != null:
		return

	var gs := _get_game_state()
	_cart = CharacterBody2D.new()
	_cart.name = "LivingRoomCart"
	_cart.collision_layer = 4
	_cart.collision_mask = 1
	_cart.position = gs.cart_position if gs != null else Vector2(390.0, 272.0)

	var shadow := Sprite2D.new()
	shadow.name = "ContactShadow"
	shadow.z_index = -2
	shadow.texture = Player._create_oval_shadow_tex(38, 9, 0.22)
	shadow.position = Vector2(0.0, 1.0)
	_cart.add_child(shadow)

	var texture := Player._load_tex(CART_TEXTURE_PATH)
	var use_placeholder := texture == null
	if texture == null:
		texture = Player._create_placeholder_tex(int(CART_SIZE.x), int(CART_SIZE.y), Color("#b8793e"))

	_cart_sprite = Sprite2D.new()
	_cart_sprite.name = "Sprite"
	_cart_sprite.texture = texture
	_cart_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cart_sprite.scale = Vector2(CART_SIZE.x / float(texture.get_width()), CART_SIZE.y / float(texture.get_height()))
	_cart_sprite.position = Vector2(0.0, -CART_SIZE.y * 0.5)
	_cart.add_child(_cart_sprite)

	if use_placeholder:
		var frame := Line2D.new()
		frame.name = "CartFrame"
		frame.points = PackedVector2Array([
			Vector2(-21.0, -CART_SIZE.y + 3.0),
			Vector2(21.0, -CART_SIZE.y + 3.0),
			Vector2(21.0, -5.0),
			Vector2(-21.0, -5.0),
		])
		frame.closed = true
		frame.width = 2.0
		frame.default_color = Color("#59371f")
		frame.z_index = 1
		_cart.add_child(frame)

	for wheel_x in [-14.0, 14.0]:
		var wheel := Polygon2D.new()
		wheel.position = Vector2(wheel_x, -2.0)
		var wheel_points := PackedVector2Array()
		for i in range(12):
			var angle := TAU * float(i) / 12.0
			wheel_points.append(Vector2(cos(angle), sin(angle)) * 3.5)
		wheel.polygon = wheel_points
		wheel.color = Color("#38271e")
		wheel.z_index = 2
		_cart.add_child(wheel)

	_cart_outline = Line2D.new()
	_cart_outline.name = "HighlightOutline"
	_cart_outline.points = PackedVector2Array([
		Vector2(-24.0, -CART_SIZE.y - 2.0),
		Vector2(24.0, -CART_SIZE.y - 2.0),
		Vector2(24.0, 3.0),
		Vector2(-24.0, 3.0),
	])
	_cart_outline.closed = true
	_cart_outline.width = 1.5
	_cart_outline.default_color = Color("#ffe28a")
	_cart_outline.z_index = 3
	_cart_outline.visible = false
	_cart.add_child(_cart_outline)

	var cart_shape := RectangleShape2D.new()
	cart_shape.size = Vector2(32.0, 8.0)
	var cart_collision := CollisionShape2D.new()
	cart_collision.name = "BaseCollision"
	cart_collision.shape = cart_shape
	cart_collision.position = Vector2(0.0, -4.0)
	_cart.add_child(cart_collision)

	room_world.add_child(_cart)
	register_sort_entity(_cart)

	_cart_target = Area2D.new()
	_cart_target.name = "CartTarget"
	_cart_target.position = CART_TARGET_POS
	_cart_target.collision_layer = 0
	_cart_target.collision_mask = 4
	var target_shape := RectangleShape2D.new()
	target_shape.size = CART_TARGET_SIZE
	_cart_target_shape = CollisionShape2D.new()
	_cart_target_shape.shape = target_shape
	_cart_target.add_child(_cart_target_shape)
	room_world.add_child(_cart_target)

	_grab_icon = _create_grab_icon()
	player.add_child(_grab_icon)
	_update_y_sort()


func _create_grab_icon() -> Node2D:
	var icon := Node2D.new()
	icon.name = "CartGrabIcon"
	icon.position = Vector2(14.0, -30.0)
	icon.z_index = 10
	icon.visible = false
	var hand_points := PackedVector2Array([
		Vector2(-4.0, 2.0), Vector2(-4.0, -1.0), Vector2(-3.0, -1.0),
		Vector2(-3.0, -5.0), Vector2(-2.0, -5.0), Vector2(-2.0, -1.0),
		Vector2(-1.0, -1.0), Vector2(-1.0, -6.0), Vector2(0.0, -6.0),
		Vector2(0.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, -5.0),
		Vector2(2.0, -5.0), Vector2(2.0, -1.0), Vector2(3.0, -2.0),
		Vector2(4.0, -2.0), Vector2(4.0, 1.0), Vector2(2.0, 4.0),
		Vector2(-2.0, 4.0),
	])
	var hand := Polygon2D.new()
	hand.polygon = hand_points
	hand.color = Color("#f3cf91")
	icon.add_child(hand)
	var outline := Line2D.new()
	outline.points = hand_points
	outline.closed = true
	outline.width = 1.0
	outline.default_color = Color("#553621")
	icon.add_child(outline)
	return icon


func _play_cart_roll(delta: float) -> void:
	_cart_roll_timer -= delta
	if _cart_roll_timer > 0.0:
		return
	_cart_roll_timer = 0.42
	_play_cart_sfx_if_present("cart_roll")


func _play_cart_sfx_if_present(clip: String) -> void:
	var path := "res://assets/audio/sfx/world/%s.wav" % clip
	if ResourceLoader.exists(path):
		_play_sfx("world", clip)


func _start_cart_grab() -> void:
	if _cart_grabbed or on_cart or _cart_jumping or _cart_snapping or _cart == null:
		return
	_cart_grabbed = true
	_cart_roll_timer = 0.0
	_set_player_grab_collision_layer()
	player.set_facing(_cart.global_position - player.global_position)


func _set_player_grab_collision_layer() -> void:
	player.set_collision_layer_value(1, false)
	player.set_collision_layer_value(3, true)


func _restore_player_collision_layer() -> void:
	if player == null:
		return
	player.set_collision_layer_value(1, true)
	player.set_collision_layer_value(3, false)


func _release_cart() -> void:
	if not _cart_grabbed:
		return
	_cart_grabbed = false
	_restore_player_collision_layer()
	if player != null:
		player.movement_speed_scale = 1.0
	if _cart_in_target() and not _cart_is_placed():
		_snap_cart_to_target()


func _cart_in_target() -> bool:
	if _cart == null or _cart_target == null:
		return false
	var target_rect := Rect2(CART_TARGET_POS - CART_TARGET_SIZE * 0.5, CART_TARGET_SIZE)
	var cart_rect := Rect2(_cart.position + Vector2(-20.0, -8.0), Vector2(40.0, 8.0))
	return target_rect.intersects(cart_rect)


func _cart_is_placed() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.cart_placed)


func _snap_cart_to_target() -> void:
	if _cart == null or _cart_snapping:
		return
	_cart_snapping = true
	if _cart_snap_tween != null and _cart_snap_tween.is_valid():
		_cart_snap_tween.kill()
	_cart_snap_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cart_snap_tween.tween_property(_cart, "position", CART_TARGET_POS, 0.2)
	_cart_snap_tween.finished.connect(func() -> void:
		_cart_snapping = false
		var gs := _get_game_state()
		if gs != null:
			gs.cart_placed = true
			gs.cart_position = _cart.position
		_play_cart_sfx_if_present("cart_lock")
	)


func _update_cart_placement_flag() -> void:
	if _cart_snapping or not _cart_is_placed():
		return
	if not _cart_in_target():
		var gs := _get_game_state()
		if gs != null:
			gs.cart_placed = false


func _start_cart_jump(climb: bool) -> void:
	if _cart == null or _cart_jumping or _cart_grabbed or player == null:
		return
	var gs_j := _get_game_state()
	var hold_e := Input.is_key_pressed(KEY_E) or (gs_j != null and bool(gs_j.get("touch_interact_held")))
	if climb and (hold_e or player.global_position.distance_to(_cart.global_position) > CART_INTERACT_RADIUS):
		return

	_cart_jumping = true
	player.movement_locked = true
	var start_pos := player.global_position
	var end_pos := _cart.global_position
	if climb:
		var away := start_pos - end_pos
		_climb_side = away.normalized() if away.length_squared() > 0.01 else Vector2.RIGHT
		player.set_facing(end_pos - start_pos)
	else:
		end_pos += _climb_side * 32.0

	if _cart_jump_tween != null and _cart_jump_tween.is_valid():
		_cart_jump_tween.kill()
	_cart_jump_tween = create_tween()
	_cart_jump_tween.tween_method(func(t: float) -> void:
		player.global_position = start_pos.lerp(end_pos, t)
		var height_offset := -CART_HEIGHT * (t if climb else 1.0 - t)
		height_offset -= 14.0 * 4.0 * t * (1.0 - t)
		player.visual_height_offset = height_offset
		player.shadow_sprite.position = Vector2(0.0, -CART_HEIGHT * (t if climb else 1.0 - t))
	, 0.0, 1.0, 0.3)
	_cart_jump_tween.finished.connect(func() -> void:
		_cart_jumping = false
		on_cart = climb
		player.global_position = end_pos
		player.visual_height_offset = -CART_HEIGHT if climb else 0.0
		player.shadow_sprite.position = Vector2(0.0, -CART_HEIGHT if climb else 0.0)
		player.movement_locked = climb or _modal_open
		if climb:
			player.set_facing(room_world.to_global(CUPBOARD_INTERACT_POS) - player.global_position)
		else:
			player.global_position = _clamp_to_walkable(end_pos)
		_update_y_sort()
	)


func _get_room_interactable() -> Dictionary:
	if player == null:
		return {}
	var gs_ch := _get_game_state()
	if gs_ch != null and bool(gs_ch.get("chase_active")):
		if FinalChaseController.ESCAPE_DOOR == "front":
			if player.global_position.distance_to(room_world.to_global(FRONT_DOOR_POS)) <= 50.0:
				return {"type": "chase_front_door", "label": "E - Unlock"}
		else:
			if player.global_position.distance_to(room_world.to_global(KITCHEN_DOOR_POS)) <= 46.0:
				return {"type": "chase_kitchen_exit", "label": "E - Enter Kitchen"}
		return {}
	if _cart_grabbed and _cart != null:
		return {"type": "cart", "label": "Release E to let go"}
	if on_cart and _cart != null and not _cart_jumping:
		if _can_open_cupboard_box():
			return {"type": "cupboard_box", "label": "E / Click - Pick up Mother's Box   |   Space: Jump Down"}
		return {"type": "cart", "label": "Space: jump down"}
	if _cart != null and not _cart_jumping and player.global_position.distance_to(_cart.global_position) <= CART_INTERACT_RADIUS:
		return {"type": "cart", "label": "E: grab   Space: climb"}
	if not on_cart and not _is_box_collected() and player.global_position.distance_to(room_world.to_global(CUPBOARD_INTERACT_POS)) <= 48.0:
		return {"type": "cupboard_box", "label": "E - Inspect Cupboard Box"}
	if _world_torch != null and is_instance_valid(_world_torch) and not _picking_up:
		if player.global_position.distance_to(_world_torch.global_position) <= 44.0:
			return {"type": "pickup_torch", "label": "E - Pick up Unlit Torch"}

	var fp_world := room_world.to_global(FIREPLACE_INTERACT_POS)
	if player.global_position.distance_to(fp_world) <= 46.0:
		var gs := _get_game_state()
		if gs != null and gs.has_item("torch_unlit"):
			return {"type": "use_fireplace", "label": "E - Light Torch at Fireplace"}
		return {"type": "use_fireplace", "label": "E - Inspect Fireplace"}
	return {}


func set_kitchen_door_nudge_bright(bright: bool) -> void:
	_kitchen_door_nudge_bright = bright


func _on_room_interact(data: Dictionary) -> void:
	var t := String(data.get("type", ""))
	if t == "chase_front_door":
		var fc := get_node_or_null("/root/FinalChaseController") as FinalChaseController
		if fc != null:
			fc.begin_escape_door_unlock(self)
	elif t == "chase_kitchen_exit":
		_play_sfx("world", "door_open")
		var gs := _get_game_state()
		if gs != null:
			gs.change_room("kitchen", "from_living")
		if gs != null:
			gs.change_room("kitchen", "from_living")
	elif t == "cart":
		_start_cart_grab()
	elif t == "cupboard_box":
		_interact_cupboard_box()
	elif t == "pickup_torch":
		_pickup_world_torch()
	elif t == "use_fireplace":
		_interact_fireplace()


func _setup_cupboard_box() -> void:
	if room_world == null:
		return
	var cupboard_body := room_world.get_node_or_null("Prop_cupboard_box") as StaticBody2D
	if cupboard_body == null:
		return
	var cupboard_spr: Sprite2D = null
	for child in cupboard_body.get_children():
		if child is Sprite2D and child.z_index == 0 and child.texture != null:
			cupboard_spr = child as Sprite2D
			break
	if cupboard_spr == null or cupboard_spr.texture == null:
		return

	var src := cupboard_spr.texture.get_image()
	if src == null or src.is_empty():
		return
	var w := src.get_width()
	var h := src.get_height()
	var base_img := src.duplicate() as Image
	var box_img := Image.create(w, h + 3, false, Image.FORMAT_RGBA8)

	for y in range(mini(14, h)):
		for x in range(mini(32, w)):
			var col := src.get_pixel(x, y)
			var is_green_ivy := col.a > 0.08 and col.g > col.r and col.g > col.b
			if col.a > 0.08 and not is_green_ivy:
				box_img.set_pixel(x, y + 3, col)
				base_img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))

	cupboard_spr.texture = ImageTexture.create_from_image(base_img)

	_cupboard_box_mat = _make_outline_mat()
	_cupboard_box_top = Sprite2D.new()
	_cupboard_box_top.name = "CupboardBoxTop"
	_cupboard_box_top.texture = ImageTexture.create_from_image(box_img)
	_cupboard_box_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cupboard_box_top.position = cupboard_spr.position + Vector2(0.0, -1.5)
	_cupboard_box_top.material = _cupboard_box_mat
	_cupboard_box_top.z_index = 1
	_cupboard_box_top.visible = not _is_box_collected()
	cupboard_body.add_child(_cupboard_box_top)


func _is_box_collected() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.box_collected)


func _cart_at_cupboard() -> bool:
	return _cart_is_placed() or _cart_in_target()


func _can_open_cupboard_box() -> bool:
	var gs := _get_game_state()
	return gs != null and int(gs.story_step) >= 4 and not bool(gs.box_collected) and on_cart and _cart_at_cupboard()


func _interact_cupboard_box() -> void:
	var gs := _get_game_state()
	if gs == null:
		return
	if bool(gs.box_collected):
		_play_sfx("ui", "interact")
		gs.say("Girl", "I already took Mother's box from the cupboard.")
	elif _can_open_cupboard_box():
		_open_box_cutscene()
	elif int(gs.story_step) < 4:
		_play_sfx("ui", "interact")
		gs.say("Girl", "Everything's upside down — I can't reach up there.")
	elif _cart_at_cupboard() and not on_cart:
		_play_sfx("ui", "interact")
		gs.say("Girl", "The cart is in place — press Space near the cart to climb up and reach the box!")
	else:
		_play_sfx("ui", "interact")
		gs.say("Girl", "It's too high on top of the cupboard. Grab the cart (E), push it over, and climb up (Space).")


func _open_box_cutscene() -> void:
	if (_box_video_cutscene != null and is_instance_valid(_box_video_cutscene)) or (_box_cutscene != null and is_instance_valid(_box_cutscene)):
		return
	_play_sfx("ui", "interact")
	set_modal_open(true)
	if _cupboard_box_top != null:
		_cupboard_box_top.visible = false
	_box_video_cutscene = BoxVideoCutscenePanel.new()
	_box_video_cutscene.video_finished.connect(_on_box_video_finished)
	add_child(_box_video_cutscene)


func _on_box_video_finished() -> void:
	_box_video_cutscene = null
	_box_cutscene = BoxCutscenePanel.new()
	_box_cutscene.alert_triggered.connect(_on_box_cutscene_alert)
	_box_cutscene.cutscene_finished.connect(_on_box_cutscene_finished)
	add_child(_box_cutscene)


func _on_box_cutscene_alert() -> void:
	trigger_camera_shake(0.38, 4.5)
	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_sink_leak_alert"):
		sa.on_sink_leak_alert()
	else:
		_play_sfx("story", "room_rumble")
		_play_sfx("world", "sink_leak")


func _on_box_cutscene_finished() -> void:
	_box_cutscene = null
	on_cart = false
	if player != null:
		player.visual_height_offset = 0.0
		if player.shadow_sprite != null:
			player.shadow_sprite.position = Vector2.ZERO
		if _cart != null and is_instance_valid(_cart):
			player.global_position = _clamp_to_walkable(_cart.global_position + _climb_side * 32.0)
	set_modal_open(false)
	_update_y_sort()

	var gs := _get_game_state()
	if gs != null:
		gs.box_collected = true
		gs.remove_item("box_riddle")
		gs.add_item("moms_box")
		gs.set_held_item("moms_box")
		gs.sink_leak_active = true
		if int(gs.story_step) < 5:
			gs.set_story_step(5)
		gs.set_objective("Go to the Kitchen and fix the leaking sink.")
		gs.say("Girl", "A pipe burst in the Kitchen! I need to check the sink.")


func _unhandled_input(event: InputEvent) -> void:
	var dialogue_was_visible := _dialogue_panel != null and _dialogue_panel.visible
	super._unhandled_input(event)
	if _modal_open or dialogue_was_visible or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or key_event.keycode != KEY_SPACE:
		return
	if on_cart:
		_start_cart_jump(false)
	elif _cart != null and not _cart_grabbed:
		_start_cart_jump(true)


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
	if not _is_box_collected() and (BOX_CLICK_RECT.has_point(room_local_pos) or CUPBOARD_CLICK_RECT.has_point(room_local_pos)):
		_interact_cupboard_box()
		return true

	if _world_torch != null and is_instance_valid(_world_torch) and not _picking_up:
		if room_local_pos.distance_to(_world_torch.position + Vector2(0.0, -18.0)) <= 24.0:
			if player != null and player.global_position.distance_to(_world_torch.global_position) <= 56.0:
				_pickup_world_torch()
			else:
				var gs := _get_game_state()
				if gs != null:
					gs.say("Girl", "I should move closer to pick up that torch.")
			return true

	var fp_rect := Rect2(FIREPLACE_POS.x - 43.0, FIREPLACE_POS.y - 96.0, 86.0, 102.0)
	if fp_rect.has_point(room_local_pos):
		var fp_world := room_world.to_global(FIREPLACE_INTERACT_POS)
		if player != null and player.global_position.distance_to(fp_world) <= 58.0:
			_interact_fireplace()
		else:
			var gs := _get_game_state()
			if gs != null:
				gs.say("Girl", "I should walk up to the fireplace first.")
		return true

	return false


func _pickup_world_torch() -> void:
	if _picking_up or _world_torch == null or not is_instance_valid(_world_torch):
		return
	_picking_up = true
	var from_screen := _world_torch.get_global_transform_with_canvas().origin + Vector2(0.0, -16.0)
	_sort_entities.erase(_world_torch)
	_world_torch.queue_free()
	_world_torch = null

	var gs := _get_game_state()
	if gs != null:
		gs.torch_collected = true
		gs.add_item("torch_unlit")
		gs.set_held_item("torch_unlit")
		gs.set_objective("Light the torch at the fireplace.")

	_play_sfx("ui", "interact")
	var tex := _torch_tex_1 if _torch_tex_1 != null else Player._create_placeholder_tex(28, 120, Color("#7c4b32"))
	play_fly_to_inventory(from_screen, tex, Vector2(0.24, 0.24), func() -> void:
		_picking_up = false
		_play_sfx("ui", "success")
	)


func _interact_fireplace() -> void:
	var gs := _get_game_state()
	if gs == null:
		return
	if gs.has_item("torch_unlit"):
		if _light_panel != null:
			_pending_complete = false
			set_modal_open(true)
			_light_panel.open_panel()
	elif bool(gs.torch_lit):
		_play_sfx("ui", "interact")
		gs.say("Girl", "It's burning. I should take it upstairs.")
	else:
		_play_sfx("ui", "interact")
		gs.say("Girl", "The fire is too small to carry.")


func _on_torch_task_completed(torch_screen_pos: Vector2) -> void:
	_pending_fly_from = torch_screen_pos
	_pending_complete = true


func _on_torch_panel_closed() -> void:
	set_modal_open(false)
	if not _pending_complete:
		return
	_pending_complete = false

	var gs := _get_game_state()
	var tex := _torch_tex_4 if _torch_tex_4 != null else Player._create_placeholder_tex(28, 120, Color("#ff8a24"))
	play_fly_to_inventory(_pending_fly_from, tex, Vector2(0.65, 0.65), func() -> void:
		if gs != null:
			gs.replace_item("torch_unlit", "torch_lit")
			gs.set_held_item("torch_lit")
			gs.torch_lit = true
			gs.set_story_step(3)
			gs.set_objective("Take the firestick to the attic.")
			gs.say("Girl", "It's burning. I should take it upstairs.")
		var sa := get_node_or_null("/root/StoryAudio")
		if sa != null and sa.has_method("on_item_pickup"):
			sa.on_item_pickup()
		else:
			_play_sfx("ui", "success")
	)


func _draw_backdrop(canvas: Node2D) -> void:
	canvas.draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#181218"))

	var wall_t: Texture2D = _tex.get("wall", null)
	if wall_t != null:
		_draw_tiled_region(canvas, wall_t, Rect2(20.0, 20.0, 600.0, float(wall_t.get_height())), Color.WHITE, 1.0)
	else:
		canvas.draw_rect(Rect2(20.0, 20.0, 600.0, 122.0), Color("#4c372b"))

	var floor_t: Texture2D = _tex.get("floor", null)
	if floor_t != null:
		var fw := float(floor_t.get_width())
		var fh := float(floor_t.get_height())
		var src := Rect2(20.0 / 640.0 * fw, 142.0 / 360.0 * fh, 600.0 / 640.0 * fw, 198.0 / 360.0 * fh)
		canvas.draw_texture_rect_region(floor_t, FLOOR_RECT, src)
	else:
		canvas.draw_rect(FLOOR_RECT, Color("#6e4d37"))

	canvas.draw_rect(Rect2(20.0, 20.0, 600.0, 320.0), Color("#2d1f18"), false, 4.0)

	var ltex: Texture2D = _tex.get("ladder", null)
	if ltex != null:
		canvas.draw_texture(ltex, Vector2(36.0, 24.0))

	# Kitchen doorway on right (pulsing highlight during hide-and-seek chase)
	canvas.draw_rect(Rect2(574.0, 44.0, 42.0, 98.0), Color("#1e1a24"))
	canvas.draw_rect(Rect2(574.0, 44.0, 42.0, 98.0), Color("#6b4932"), false, 3.0)
	var gs := _get_game_state()
	if gs != null and bool(gs.hide_seek_active) and int(gs.hide_seek_phase) == 1:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
		var boost := 1.0 if _kitchen_door_nudge_bright else 0.58
		canvas.draw_rect(Rect2(571.0, 41.0, 48.0, 104.0), Color(1.0, 0.85, 0.35, (0.20 + 0.24 * pulse) * boost))
		canvas.draw_rect(Rect2(571.0, 41.0, 48.0, 104.0), Color(1.0, 0.90, 0.42, (0.55 + 0.45 * pulse) * boost), false, 2.5)

	for wp in [
		{"tex": "window_curtains", "pos": Vector2(126.0, 36.0)},
		{"tex": "clock", "pos": Vector2(236.0, 42.0)},
		{"tex": "ceiling_lamp", "pos": Vector2(306.0, 20.0)},
		{"tex": "shelf_cat", "pos": Vector2(382.0, 38.0)},
		{"tex": "shelf_frame", "pos": Vector2(476.0, 44.0)},
		{"tex": "banner", "pos": Vector2(530.0, 42.0)},
	]:
		var wt: Texture2D = _tex.get(wp["tex"], null)
		if wt != null:
			canvas.draw_texture(wt, wp["pos"])

	# Looping roaring fireplace in the Living Room (frames 3, 4, 5)
	var fp_idx := 3 + (int(floor(_fp_anim_time * 7.0)) % 3)
	var fptex: Texture2D = _fp_frames[fp_idx] if fp_idx < _fp_frames.size() else null
	if fptex != null:
		canvas.draw_texture(fptex, Vector2(320.0 - float(fptex.get_width()) * 0.5, 152.0 - float(fptex.get_height())))

	var rtex: Texture2D = _tex.get("rug", null)
	if rtex != null:
		canvas.draw_texture(rtex, Vector2(320.0 - float(rtex.get_width()) * 0.5, 224.0 - float(rtex.get_height()) * 0.5))


func setup_chase_room_props() -> void:
	if _chase_setup_done or room_world == null:
		return
	_chase_setup_done = true
	var flk := get_node_or_null("/root/FlickerManager")

	# Register flickerable living-room furniture lamps & twitching clock/frames
	for pname in ["Prop_floor_lamp", "Prop_shelf_frame"]:
		var pn := room_world.get_node_or_null(pname)
		if pn != null and flk != null and flk.has_method("register_flickerable"):
			flk.call("register_flickerable", pn, {"kind": "light" if pname == "Prop_floor_lamp" else "twitch", "room": "living"})

	# Ceiling lamp (swings 1-2 px during chase) + flickering clock & window overlay
	var lamp_fx := Node2D.new()
	lamp_fx.name = "LivingCeilingLampFlicker"
	lamp_fx.position = Vector2(320.0, 26.0)
	lamp_fx.z_index = 4
	lamp_fx.draw.connect(func() -> void:
		lamp_fx.draw_circle(Vector2(0.0, 12.0), 16.0, Color(1.0, 0.34, 0.28, 0.22))
	)
	room_world.add_child(lamp_fx)
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", lamp_fx, {"kind": "ceiling_lamp", "room": "living"})

	var clock_twitch := Node2D.new()
	clock_twitch.name = "LivingClockTwitch"
	clock_twitch.position = Vector2(246.0, 52.0)
	clock_twitch.z_index = 4
	clock_twitch.draw.connect(func() -> void:
		clock_twitch.draw_rect(Rect2(-6.0, -6.0, 12.0, 12.0), Color(0.88, 0.78, 0.62, 0.35))
	)
	room_world.add_child(clock_twitch)
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", clock_twitch, {"kind": "twitch", "room": "living", "delay_beat": true})

	# Warm exit glows readable during blackouts
	spawn_exit_glow_marker(STAIRS_POS + Vector2(0.0, -34.0), Vector2(44.0, 52.0), Color(1.0, 0.68, 0.32, 0.22))
	if FinalChaseController.ESCAPE_DOOR == "front":
		_setup_front_escape_door(flk)
	else:
		spawn_exit_glow_marker(KITCHEN_DOOR_POS + Vector2(0.0, -34.0), Vector2(44.0, 62.0), Color(1.0, 0.80, 0.38, 0.28))

	# Fixed Living Room obstacles & scattered clutter along S-curve route
	var tex_shelf := Player._load_tex("res://assets/living/cupboard.png")
	var tex_chair := Player._load_tex("res://assets/living/stool.png")
	var tex_table := Player._load_tex("res://assets/living/coffee_table.png")
	var tex_box := Player._load_tex("res://assets/attic/box_open.png")
	spawn_chase_obstacle(Vector2(154.0, 194.0), tex_shelf, Vector2(36.0, 22.0), false, -20.0, Color("#734f36"), Vector2(36.0, 32.0))
	spawn_chase_obstacle(Vector2(198.0, 260.0), tex_chair, Vector2(30.0, 14.0), true, 90.0, Color("#8f613f"), Vector2(28.0, 18.0))
	spawn_chase_obstacle(Vector2(278.0, 272.0), tex_shelf, Vector2(40.0, 52.0), false, 88.0, Color("#6e4931"), Vector2(44.0, 54.0))
	_chase_sliding_obs = spawn_chase_obstacle(Vector2(336.0, 178.0), tex_box, Vector2(26.0, 16.0), false, 14.0, Color("#855e3d"), Vector2(26.0, 22.0))
	spawn_chase_obstacle(Vector2(412.0, 206.0), tex_shelf, Vector2(36.0, 50.0), false, -86.0, Color("#6b452f"), Vector2(42.0, 52.0))
	spawn_chase_obstacle(Vector2(506.0, 250.0), tex_table, Vector2(30.0, 14.0), true, 16.0, Color("#8b5a3c"), Vector2(32.0, 18.0))

	# Scattered visual papers & cushions on the floor
	var clutter := Node2D.new()
	clutter.name = "ChaseLivingClutter"
	clutter.z_as_relative = false
	clutter.z_index = 6
	clutter.draw.connect(func() -> void:
		for pt in [Vector2(246.0, 212.0), Vector2(352.0, 296.0), Vector2(462.0, 224.0), Vector2(536.0, 298.0)]:
			clutter.draw_rect(Rect2(pt, Vector2(9.0, 6.0)), Color(0.88, 0.82, 0.72, 0.85))
			clutter.draw_rect(Rect2(pt + Vector2(10.0, -3.0), Vector2(11.0, 8.0)), Color("#b86b4a"))
	)
	room_world.add_child(clutter)


func _setup_front_escape_door(flk: Node) -> void:
	# Doorway frame, doormat, handle, and warm threshold glow on front-right foyer
	spawn_exit_glow_marker(FRONT_DOOR_POS + Vector2(0.0, -12.0), Vector2(46.0, 28.0), Color(1.0, 0.86, 0.44, 0.34))
	_chase_front_door_node = Node2D.new()
	_chase_front_door_node.name = "FrontEscapeDoor"
	_chase_front_door_node.position = FRONT_DOOR_POS
	_chase_front_door_node.z_as_relative = false
	_chase_front_door_node.z_index = 290
	_chase_front_door_node.draw.connect(func() -> void:
		var mat_rect := Rect2(-22.0, -14.0, 44.0, 16.0)
		_chase_front_door_node.draw_rect(mat_rect, Color("#6e3128"))
		_chase_front_door_node.draw_rect(mat_rect, Color("#3a1713"), false, 1.5)
		var open_w := lerpf(42.0, 8.0, _chase_unlock_pct)
		_chase_front_door_node.draw_rect(Rect2(-21.0, -2.0, open_w, 12.0), Color("#4a2e1d"))
		_chase_front_door_node.draw_rect(Rect2(-21.0, -2.0, open_w, 12.0), Color("#ffd675"), false, 1.5)
	)
	room_world.add_child(_chase_front_door_node)

	_chase_door_handle = Node2D.new()
	_chase_door_handle.name = "FrontDoorHandle"
	_chase_door_handle.position = FRONT_DOOR_POS + Vector2(12.0, 2.0)
	_chase_door_handle.z_as_relative = false
	_chase_door_handle.z_index = 292
	_chase_door_handle.draw.connect(func() -> void:
		_chase_door_handle.draw_rect(Rect2(-2.0, -2.0, 6.0, 3.0), Color("#ffd466"))
	)
	room_world.add_child(_chase_door_handle)
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", _chase_door_handle, {"kind": "twitch", "room": "living"})

	_chase_escape_light_node = Node2D.new()
	_chase_escape_light_node.name = "EscapePourLight"
	_chase_escape_light_node.position = FRONT_DOOR_POS
	_chase_escape_light_node.z_as_relative = false
	_chase_escape_light_node.z_index = 295
	_chase_escape_light_node.visible = false
	_chase_escape_light_node.draw.connect(func() -> void:
		var beam := PackedVector2Array([
			Vector2(-20.0, 8.0),
			Vector2(20.0, 8.0),
			Vector2(66.0, -145.0),
			Vector2(-82.0, -145.0),
		])
		_chase_escape_light_node.draw_colored_polygon(beam, Color(1.0, 0.95, 0.72, 0.42))
	)
	room_world.add_child(_chase_escape_light_node)


func trigger_chase_sliding_prop() -> void:
	if _chase_sliding_obs == null or not is_instance_valid(_chase_sliding_obs):
		return
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_chase_sliding_obs, "position:y", 206.0, 0.32)


func play_front_door_unlock_anim(duration: float = 0.6) -> void:
	if _chase_key_turn_node != null and is_instance_valid(_chase_key_turn_node):
		_chase_key_turn_node.queue_free()
	var ktex := Player._load_tex("res://assets/items/golden_key.png")
	_chase_key_turn_node = Node2D.new()
	_chase_key_turn_node.position = FRONT_DOOR_POS + Vector2(10.0, -16.0)
	_chase_key_turn_node.z_as_relative = false
	_chase_key_turn_node.z_index = 310
	var spr := Sprite2D.new()
	if ktex != null:
		spr.texture = ktex
	spr.scale = Vector2(0.55, 0.55)
	_chase_key_turn_node.add_child(spr)
	room_world.add_child(_chase_key_turn_node)

	var tw := create_tween()
	tw.tween_property(spr, "rotation", deg_to_rad(95.0), duration * 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _chase_door_handle != null:
		tw.parallel().tween_method(func(t: float) -> void:
			_chase_door_handle.rotation = sin(t * 42.0) * 0.35
		, 0.0, 1.0, duration * 0.75)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_chase_key_turn_node):
			_chase_key_turn_node.queue_free()
	)


func play_escape_door_light_and_shake() -> void:
	if _chase_escape_light_node != null:
		_chase_escape_light_node.visible = true
	var tw := create_tween()
	tw.tween_method(func(p: float) -> void:
		_chase_unlock_pct = p
		if _chase_front_door_node != null:
			_chase_front_door_node.queue_redraw()
	, 0.0, 1.0, 0.28)
