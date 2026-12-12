extends RoomBase

const LIGHT_TORCH_PANEL_SCENE: PackedScene = preload("res://scenes/LightTorchPanel.tscn")

const STAIRS_POS := Vector2(76.0, 174.0)
const KITCHEN_DOOR_POS := Vector2(592.0, 156.0)
const FIREPLACE_POS := Vector2(320.0, 152.0)
const FIREPLACE_INTERACT_POS := Vector2(320.0, 166.0)
const TORCH_PICKUP_POS := Vector2(284.0, 162.0)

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
var _crackle_timer: float = 1.2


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

	_setup_room_common()
	if player != null:
		player.set_darkness_light_enabled(false)

	_spawn_world_torch()
	_setup_light_panel()
	_update_y_sort()

	if _backdrop != null:
		_backdrop.queue_redraw()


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

	if not _modal_open:
		_crackle_timer -= dt
		if _crackle_timer <= 0.0:
			_crackle_timer = 2.6
			_play_sfx("world", "fire_crackle")

	if _world_torch != null and is_instance_valid(_world_torch) and _world_torch_mat != null and player != null:
		var near := player.global_position.distance_to(_world_torch.global_position) <= 44.0
		_world_torch_mat.set_shader_parameter("outline_alpha", 1.0 if near else 0.0)


func _get_room_interactable() -> Dictionary:
	if player == null:
		return {}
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


func _on_room_interact(data: Dictionary) -> void:
	var t := String(data.get("type", ""))
	if t == "pickup_torch":
		_pickup_world_torch()
	elif t == "use_fireplace":
		_interact_fireplace()


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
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
		_draw_tiled_region(canvas, floor_t, FLOOR_RECT, Color.WHITE, 1.0)
	else:
		canvas.draw_rect(FLOOR_RECT, Color("#6e4d37"))

	canvas.draw_rect(Rect2(20.0, 20.0, 600.0, 320.0), Color("#2d1f18"), false, 4.0)

	var ltex: Texture2D = _tex.get("ladder", null)
	if ltex != null:
		canvas.draw_texture(ltex, Vector2(36.0, 24.0))

	# Kitchen doorway on right
	canvas.draw_rect(Rect2(574.0, 44.0, 42.0, 98.0), Color("#1e1a24"))
	canvas.draw_rect(Rect2(574.0, 44.0, 42.0, 98.0), Color("#6b4932"), false, 3.0)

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
