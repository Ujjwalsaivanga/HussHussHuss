extends RoomBase

const DUST_SWEEP_PANEL_SCENE: PackedScene = preload("res://scenes/DustSweepPanel.tscn")

const LADDER_POS := Vector2(500.0, 176.0)
const HOLDER_POS := Vector2(64.0, 96.0)
const HOLDER_INTERACT_POS := Vector2(64.0, 152.0)
const BROOM_POS := Vector2(566.0, 212.0)
const DUST_POS := Vector2(246.0, 212.0)
const LIT_TORCH_IN_HOLDER_TEX := "res://assets/items/torch_6.png"

const ATTIC_DARK_COLOR := Color(0.015, 0.02, 0.06, 1.0)
const ATTIC_LIT_COLOR := Color(0.84, 0.78, 0.72, 1.0)

var _tex := {}
var _holder_sprite: Sprite2D
var _holder_mat: ShaderMaterial
var _torch_6_tex: Texture2D
var _holder_tex: Texture2D

var _world_broom: Area2D
var _world_broom_sprite: Sprite2D
var _world_broom_mat: ShaderMaterial
var _broom_tex: Texture2D
var _picking_broom: bool = false

var _dust_heap: StaticBody2D
var _dust_heap_sprite: Sprite2D
var _dust_heap_mat: ShaderMaterial
var _dust_tex: Texture2D

var _dust_smudge: Sprite2D
var _chit_pickup: Area2D
var _chit_pickup_sprite: Sprite2D
var _chit_pickup_mat: ShaderMaterial
var _chit_tex: Texture2D
var _chit_glow_tex: Texture2D
var _picking_chit: bool = false

var _sweep_panel: DustSweepPanel
var _pending_sweep_complete: bool = false

var _crackle_timer: float = 0.8
var _flicker_time: float = 0.0

@onready var wall_decor_layer: Node2D = $RoomWorld/WallDecorLayer
@onready var clutter: AtticClutter = $AtticClutter
@onready var canvas_modulate: CanvasModulate = $CanvasModulate
@onready var holder_light: PointLight2D = $HolderLight
@onready var chit_world_light: PointLight2D = $ChitWorldLight


func _ready() -> void:
	room_id = "attic"
	room_title = "Attic"
	default_spawn = Vector2(438.0, 198.0)
	default_facing = Vector2.LEFT

	_exits = [
		{
			"pos": LADDER_POS,
			"radius": 38.0,
			"label": "E - Climb down to Bedroom",
			"target_room": "bedroom",
			"target_tag": "from_attic",
			"spawn_tag": "from_bedroom",
			"spawn_pos": default_spawn,
		}
	]

	for key in ["wall", "floor_wood", "cobweb_0", "cobweb_1", "holder"]:
		var p: String = "res://assets/attic/" + String(key) + ".png"
		var t := Player._load_tex(p)
		if t == null:
			_missing_assets.append(p)
		_tex[key] = t

	_holder_tex = _tex.get("holder", null)
	_torch_6_tex = Player._load_tex(LIT_TORCH_IN_HOLDER_TEX)
	if _torch_6_tex == null:
		_missing_assets.append(LIT_TORCH_IN_HOLDER_TEX)

	_broom_tex = Player._load_tex("res://assets/attic/broom_0.png")
	if _broom_tex == null:
		_missing_assets.append("res://assets/attic/broom_0.png")

	_dust_tex = Player._load_tex("res://assets/attic/dust_pile.png")
	if _dust_tex == null:
		_missing_assets.append("res://assets/attic/dust_pile.png")

	_chit_tex = Player._load_tex("res://assets/attic/chit.png")
	if _chit_tex == null:
		_missing_assets.append("res://assets/attic/chit.png")

	_chit_glow_tex = Player._load_tex("res://assets/attic/chit_glow.png")
	if _chit_glow_tex == null:
		_missing_assets.append("res://assets/attic/chit_glow.png")

	_setup_room_common()
	_setup_wall_holder()
	_spawn_world_broom()
	_setup_dust_or_chit()
	_setup_sweep_panel()

	if clutter != null:
		clutter.generate(
			room_world,
			wall_decor_layer,
			default_spawn,
			LADDER_POS,
			[BROOM_POS, HOLDER_INTERACT_POS, DUST_POS]
		)
		for n in clutter.get_sortable_nodes():
			register_sort_entity(n)
		for m in clutter.missing_assets:
			if not _missing_assets.has(m):
				_missing_assets.append(m)

	_apply_attic_lighting_state(true)
	_update_y_sort()
	if _backdrop != null:
		_backdrop.queue_redraw()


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


func _setup_wall_holder() -> void:
	_holder_mat = _make_outline_mat()
	_holder_sprite = Sprite2D.new()
	_holder_sprite.name = "WallHolderSprite"
	_holder_sprite.position = HOLDER_POS
	_holder_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_holder_sprite.material = _holder_mat
	wall_decor_layer.add_child(_holder_sprite)

	if holder_light != null:
		holder_light.texture = Player._create_radial_light_texture(128, 62.0)
		holder_light.color = Color(1.0, 0.66, 0.24, 1.0)
		holder_light.energy = 1.15
		holder_light.blend_mode = Light2D.BLEND_MODE_ADD
		holder_light.global_position = room_world.to_global(HOLDER_POS)


func _spawn_world_broom() -> void:
	var gs := _get_game_state()
	if gs != null and bool(gs.broom_collected):
		return

	_world_broom = Area2D.new()
	_world_broom.name = "WorldBroom"
	_world_broom.position = BROOM_POS
	_world_broom.collision_layer = 2
	_world_broom.collision_mask = 1

	var shadow := Sprite2D.new()
	shadow.z_as_relative = false
	shadow.z_index = -5
	shadow.texture = Player._create_oval_shadow_tex(16, 6, 0.28)
	_world_broom.add_child(shadow)

	_world_broom_mat = _make_outline_mat()
	_world_broom_sprite = Sprite2D.new()
	_world_broom_sprite.texture = _broom_tex if _broom_tex != null else Player._create_placeholder_tex(16, 44, Color("#8f643e"))
	_world_broom_sprite.flip_v = false
	_world_broom_sprite.position = Vector2(0.0, -22.0)
	_world_broom_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_broom_sprite.material = _world_broom_mat
	_world_broom.add_child(_world_broom_sprite)

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 22.0
	col.shape = sh
	col.position = Vector2(0.0, -16.0)
	_world_broom.add_child(col)

	room_world.add_child(_world_broom)
	register_sort_entity(_world_broom)


func _setup_dust_or_chit() -> void:
	var gs := _get_game_state()
	var cleared := gs != null and bool(gs.dust_cleared)
	var chit_done := gs != null and bool(gs.chit_collected)

	if not cleared:
		_spawn_dust_heap()
	else:
		_spawn_dust_smudge()
		if not chit_done:
			_spawn_glowing_chit()


func _spawn_dust_heap() -> void:
	_dust_heap = StaticBody2D.new()
	_dust_heap.name = "DustHeap"
	_dust_heap.position = DUST_POS
	_dust_heap.collision_layer = 1
	_dust_heap.collision_mask = 1

	var tex := _dust_tex if _dust_tex != null else Player._create_placeholder_tex(64, 28, Color("#8b7e70"))
	var target_w := 64.0
	var s := target_w / maxf(1.0, float(tex.get_width()))
	var draw_h := float(tex.get_height()) * s

	var shadow := Sprite2D.new()
	shadow.z_as_relative = false
	shadow.z_index = -5
	shadow.texture = Player._create_oval_shadow_tex(62, 12, 0.30)
	_dust_heap.add_child(shadow)

	_dust_heap_mat = _make_outline_mat()
	_dust_heap_sprite = Sprite2D.new()
	_dust_heap_sprite.texture = tex
	_dust_heap_sprite.flip_v = false
	_dust_heap_sprite.scale = Vector2(s, s)
	_dust_heap_sprite.position = Vector2(0.0, -draw_h * 0.5)
	_dust_heap_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dust_heap_sprite.material = _dust_heap_mat
	_dust_heap.add_child(_dust_heap_sprite)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44.0, 12.0)
	col.shape = rect
	col.position = Vector2(0.0, -6.0)
	_dust_heap.add_child(col)

	room_world.add_child(_dust_heap)
	register_sort_entity(_dust_heap)


func _spawn_dust_smudge() -> void:
	if _dust_smudge != null and is_instance_valid(_dust_smudge):
		return
	var tex := _dust_tex if _dust_tex != null else Player._create_placeholder_tex(64, 28, Color("#8b7e70"))
	_dust_smudge = Sprite2D.new()
	_dust_smudge.name = "DustSmudge"
	_dust_smudge.z_as_relative = false
	_dust_smudge.z_index = -6
	_dust_smudge.texture = tex
	_dust_smudge.scale = Vector2(0.055, 0.025)
	_dust_smudge.modulate = Color(0.85, 0.80, 0.74, 0.35)
	_dust_smudge.position = DUST_POS + Vector2(6.0, -4.0)
	_dust_smudge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	room_world.add_child(_dust_smudge)


func _spawn_glowing_chit() -> void:
	if _chit_pickup != null and is_instance_valid(_chit_pickup):
		return
	_chit_pickup = Area2D.new()
	_chit_pickup.name = "ChitPickup"
	_chit_pickup.position = DUST_POS
	_chit_pickup.collision_layer = 2
	_chit_pickup.collision_mask = 1

	_chit_pickup_mat = _make_outline_mat()
	_chit_pickup_sprite = Sprite2D.new()
	var tex := _chit_glow_tex if _chit_glow_tex != null else Player._create_placeholder_tex(24, 22, Color("#f2d179"))
	_chit_pickup_sprite.texture = tex
	_chit_pickup_sprite.scale = Vector2(0.20, 0.20)
	_chit_pickup_sprite.position = Vector2(0.0, -10.0)
	_chit_pickup_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_chit_pickup_sprite.material = _chit_pickup_mat
	_chit_pickup.add_child(_chit_pickup_sprite)

	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 20.0
	col.shape = sh
	col.position = Vector2(0.0, -8.0)
	_chit_pickup.add_child(col)

	room_world.add_child(_chit_pickup)
	register_sort_entity(_chit_pickup)

	if chit_world_light != null:
		chit_world_light.texture = Player._create_radial_light_texture(96, 40.0)
		chit_world_light.color = Color(1.0, 0.85, 0.42, 1.0)
		chit_world_light.energy = 0.85
		chit_world_light.blend_mode = Light2D.BLEND_MODE_ADD
		chit_world_light.global_position = room_world.to_global(DUST_POS + Vector2(0.0, -10.0))
		chit_world_light.enabled = true


func _setup_sweep_panel() -> void:
	_sweep_panel = DUST_SWEEP_PANEL_SCENE.instantiate() as DustSweepPanel
	add_child(_sweep_panel)
	_sweep_panel.task_completed.connect(_on_sweep_task_completed)
	_sweep_panel.panel_closed.connect(_on_sweep_panel_closed)


func _apply_attic_lighting_state(immediate: bool) -> void:
	var gs := _get_game_state()
	var lit := gs != null and bool(gs.torch_placed_in_holder)

	if lit:
		if _torch_6_tex != null:
			_holder_sprite.texture = _torch_6_tex
			_holder_sprite.scale = Vector2(0.32, 0.32)
		if _holder_mat != null:
			_holder_mat.set_shader_parameter("outline_alpha", 0.0)
		if holder_light != null:
			holder_light.global_position = room_world.to_global(HOLDER_POS)
			holder_light.enabled = true
		if player != null:
			player.set_darkness_light_enabled(false)
		if canvas_modulate != null:
			if immediate:
				canvas_modulate.color = ATTIC_LIT_COLOR
			else:
				var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_property(canvas_modulate, "color", ATTIC_LIT_COLOR, 0.65)
	else:
		_holder_sprite.texture = _holder_tex if _holder_tex != null else Player._create_placeholder_tex(28, 34, Color("#4a3b34"))
		_holder_sprite.scale = Vector2.ONE
		if holder_light != null:
			holder_light.enabled = false
		if player != null:
			player.set_darkness_light_enabled(true)
			player.set_facing(Vector2.LEFT)
		if canvas_modulate != null:
			canvas_modulate.color = ATTIC_DARK_COLOR


func _process(delta: float) -> void:
	super._process(delta)
	var dt := minf(delta, 0.05)
	_flicker_time += dt

	var gs := _get_game_state()
	var lit := gs != null and bool(gs.torch_placed_in_holder)

	if lit:
		if holder_light != null and holder_light.enabled:
			holder_light.global_position = room_world.to_global(HOLDER_POS)
			var jitter := 0.12 * sin(_flicker_time * 17.0) + 0.07 * cos(_flicker_time * 29.0)
			holder_light.energy = clampf(1.15 + jitter, 0.9, 1.4)
		_crackle_timer -= dt
		if _crackle_timer <= 0.0:
			_crackle_timer = 2.4
			_play_sfx("world", "fire_crackle")
	elif _holder_mat != null and player != null:
		var holder_world := room_world.to_global(HOLDER_INTERACT_POS)
		var near_holder := player.global_position.distance_to(holder_world) <= 46.0
		_holder_mat.set_shader_parameter("outline_alpha", 1.0 if near_holder else 0.0)

	if _world_broom != null and is_instance_valid(_world_broom) and _world_broom_mat != null and player != null:
		var near_broom := player.global_position.distance_to(_world_broom.global_position) <= 44.0
		_world_broom_mat.set_shader_parameter("outline_alpha", 1.0 if near_broom else 0.0)

	if _dust_heap != null and is_instance_valid(_dust_heap) and _dust_heap_mat != null and player != null:
		var near_dust := player.global_position.distance_to(_dust_heap.global_position) <= 52.0
		_dust_heap_mat.set_shader_parameter("outline_alpha", 1.0 if near_dust else 0.0)

	if _chit_pickup != null and is_instance_valid(_chit_pickup) and _chit_pickup_sprite != null:
		var pulse := 1.0 + 0.10 * sin(_flicker_time * 5.0)
		_chit_pickup_sprite.scale = Vector2(0.20 * pulse, 0.20 * pulse)
		if chit_world_light != null and chit_world_light.enabled:
			chit_world_light.global_position = room_world.to_global(DUST_POS + Vector2(0.0, -10.0))
			chit_world_light.energy = 0.75 + 0.25 * sin(_flicker_time * 5.0)
		if _chit_pickup_mat != null and player != null:
			var near_chit := player.global_position.distance_to(_chit_pickup.global_position) <= 46.0
			_chit_pickup_mat.set_shader_parameter("outline_alpha", 1.0 if near_chit else 0.0)


func _get_room_interactable() -> Dictionary:
	if player == null:
		return {}
	var gs := _get_game_state()

	if gs != null and not bool(gs.torch_placed_in_holder):
		var holder_world := room_world.to_global(HOLDER_INTERACT_POS)
		if player.global_position.distance_to(holder_world) <= 46.0:
			if gs.has_item("torch_lit"):
				return {"type": "place_torch_ring", "label": "E - Place Torch in Ring"}
			return {"type": "inspect_torch_ring", "label": "E - Inspect Torch Ring"}

	if _world_broom != null and is_instance_valid(_world_broom) and not _picking_broom:
		if player.global_position.distance_to(_world_broom.global_position) <= 44.0:
			return {"type": "pickup_broom", "label": "E - Pick up Broom"}

	if _dust_heap != null and is_instance_valid(_dust_heap):
		if player.global_position.distance_to(_dust_heap.global_position) <= 52.0:
			if gs != null and String(gs.held_item) == "clean_broom":
				return {"type": "sweep_dust", "label": "E - Sweep Dust Pile"}
			return {"type": "sweep_dust", "label": "E - Inspect Dust Pile"}

	if _chit_pickup != null and is_instance_valid(_chit_pickup) and not _picking_chit:
		if player.global_position.distance_to(_chit_pickup.global_position) <= 46.0:
			return {"type": "pickup_chit", "label": "E - Read Glowing Chit"}

	return {}


func _on_room_interact(data: Dictionary) -> void:
	var t := String(data.get("type", ""))
	if t == "place_torch_ring":
		_place_torch_in_ring()
	elif t == "inspect_torch_ring":
		_play_sfx("ui", "interact")
		var gs := _get_game_state()
		if gs != null:
			gs.say("Girl", "An empty iron ring on the wall. I need a burning torch to light the attic.")
	elif t == "pickup_broom":
		_pickup_world_broom()
	elif t == "sweep_dust":
		_interact_dust_heap()
	elif t == "pickup_chit":
		_pickup_glowing_chit()


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
	var gs := _get_game_state()
	if gs != null and not bool(gs.torch_placed_in_holder):
		if room_local_pos.distance_to(HOLDER_POS) <= 28.0 or room_local_pos.distance_to(HOLDER_INTERACT_POS) <= 24.0:
			var holder_world := room_world.to_global(HOLDER_INTERACT_POS)
			if player != null and player.global_position.distance_to(holder_world) <= 56.0:
				if gs.has_item("torch_lit"):
					_place_torch_in_ring()
				else:
					_play_sfx("ui", "interact")
					gs.say("Girl", "An empty iron ring on the wall. I need a burning torch to light the attic.")
			else:
				_play_sfx("ui", "interact")
				gs.say("Girl", "I should move closer to the wall ring.")
			return true

	if _world_broom != null and is_instance_valid(_world_broom) and not _picking_broom:
		if room_local_pos.distance_to(_world_broom.position + Vector2(0.0, -20.0)) <= 24.0:
			if player != null and player.global_position.distance_to(_world_broom.global_position) <= 56.0:
				_pickup_world_broom()
			else:
				_play_sfx("ui", "interact")
				if gs != null:
					gs.say("Girl", "I should move closer to grab the broom.")
			return true

	if _dust_heap != null and is_instance_valid(_dust_heap):
		if room_local_pos.distance_to(_dust_heap.position + Vector2(0.0, -12.0)) <= 36.0:
			if player != null and player.global_position.distance_to(_dust_heap.global_position) <= 64.0:
				_interact_dust_heap()
			else:
				_play_sfx("ui", "interact")
				if gs != null:
					gs.say("Girl", "I should walk over to that dust pile.")
			return true

	if _chit_pickup != null and is_instance_valid(_chit_pickup) and not _picking_chit:
		if room_local_pos.distance_to(_chit_pickup.position + Vector2(0.0, -10.0)) <= 24.0:
			if player != null and player.global_position.distance_to(_chit_pickup.global_position) <= 56.0:
				_pickup_glowing_chit()
			else:
				_play_sfx("ui", "interact")
				if gs != null:
					gs.say("Girl", "I should get closer to pick up the glowing note.")
			return true

	return false


func _place_torch_in_ring() -> void:
	var gs := _get_game_state()
	if gs == null or bool(gs.torch_placed_in_holder):
		return
	if not gs.has_item("torch_lit"):
		return

	gs.remove_item("torch_lit")
	gs.torch_placed_in_holder = true
	gs.set_objective("Find the broom and sweep the attic dust.")
	gs.say("Girl", "There! Now I can finally see the whole attic.")

	_apply_attic_lighting_state(false)

	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_fire_lit"):
		sa.on_fire_lit()
	_play_sfx("world", "fire_crackle")
	_play_sfx("ui", "success")


func _pickup_world_broom() -> void:
	if _picking_broom or _world_broom == null or not is_instance_valid(_world_broom):
		return
	_picking_broom = true
	var from_screen := _world_broom.get_global_transform_with_canvas().origin + Vector2(0.0, -18.0)
	_sort_entities.erase(_world_broom)
	_world_broom.queue_free()
	_world_broom = null

	var gs := _get_game_state()
	if gs != null:
		gs.broom_collected = true
		gs.add_item("clean_broom")
		gs.set_held_item("clean_broom")
		gs.set_objective("Sweep the large dust pile on the attic floor.")

	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_broom_pickup"):
		sa.on_broom_pickup()
	else:
		_play_sfx("ui", "interact")

	var tex := _broom_tex if _broom_tex != null else Player._create_placeholder_tex(16, 44, Color("#8f643e"))
	play_fly_to_inventory(from_screen, tex, Vector2(0.85, 0.85), func() -> void:
		_picking_broom = false
		_play_sfx("ui", "success")
	)


func _interact_dust_heap() -> void:
	var gs := _get_game_state()
	if gs == null:
		return
	if String(gs.held_item) == "clean_broom":
		if _sweep_panel != null:
			_pending_sweep_complete = false
			set_modal_open(true)
			_sweep_panel.open_panel()
	else:
		_play_sfx("ui", "interact")
		gs.say("Girl", "Too much dust to push by hand.")


func _on_sweep_task_completed() -> void:
	_pending_sweep_complete = true


func _on_sweep_panel_closed() -> void:
	set_modal_open(false)
	if not _pending_sweep_complete:
		return
	_pending_sweep_complete = false

	if _dust_heap != null and is_instance_valid(_dust_heap):
		_sort_entities.erase(_dust_heap)
		_dust_heap.queue_free()
		_dust_heap = null

	_spawn_dust_smudge()
	_spawn_glowing_chit()
	_update_y_sort()

	var gs := _get_game_state()
	if gs != null:
		gs.dust_cleared = true
		gs.set_objective("Look at that glow.")
		gs.say("Girl", "Something is glowing beneath the dust!")


func _pickup_glowing_chit() -> void:
	if _picking_chit or _chit_pickup == null or not is_instance_valid(_chit_pickup):
		return
	_picking_chit = true
	var from_screen := _chit_pickup.get_global_transform_with_canvas().origin + Vector2(0.0, -8.0)
	_sort_entities.erase(_chit_pickup)
	_chit_pickup.queue_free()
	_chit_pickup = null
	if chit_world_light != null:
		chit_world_light.enabled = false

	var gs := _get_game_state()
	if gs != null:
		gs.chit_collected = true
		gs.replace_item("clean_broom", "chit_riddle")
		gs.set_held_item("chit_riddle")
		gs.set_objective("Solve the riddle in the bedroom.")
		gs.say("Chit Riddle", String(gs.get("RIDDLE_TEXT")))

	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_item_pickup"):
		sa.on_item_pickup()
	else:
		_play_sfx("ui", "success")

	var tex := _chit_tex if _chit_tex != null else Player._create_placeholder_tex(24, 22, Color("#efe1bd"))
	play_fly_to_inventory(from_screen, tex, Vector2(0.22, 0.22), func() -> void:
		_picking_chit = false
	)


func _draw_backdrop(canvas: Node2D) -> void:
	canvas.draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#0f0c14"))

	var wall_t: Texture2D = _tex.get("wall", null)
	if wall_t != null:
		_draw_tiled_region(canvas, wall_t, Rect2(20.0, 24.0, 600.0, 112.0), Color(0.85, 0.83, 0.88), 2.0)
	else:
		canvas.draw_rect(Rect2(20.0, 24.0, 600.0, 112.0), Color("#2c2536"))

	var floor_t: Texture2D = _tex.get("floor_wood", null)
	if floor_t != null:
		_draw_tiled_region(canvas, floor_t, FLOOR_RECT, Color(1.12, 1.08, 1.04), 1.0)
	else:
		canvas.draw_rect(FLOOR_RECT, Color("#4e3828"))

	canvas.draw_rect(Rect2(20.0, 136.0, 600.0, 6.0), Color("#14101a"))
	canvas.draw_rect(Rect2(20.0, 24.0, 600.0, 316.0), Color("#251e2e"), false, 2.0)

	_draw_corner_web(canvas, "cobweb_0", Vector2(22.0, 24.0), false)
	_draw_corner_web(canvas, "cobweb_1", Vector2(566.0, 24.0), true)
	_draw_corner_web(canvas, "cobweb_1", Vector2(22.0, 294.0), false)
	_draw_corner_web(canvas, "cobweb_0", Vector2(564.0, 294.0), true)

	_draw_attic_hatch(canvas, LADDER_POS)


func _draw_corner_web(canvas: Node2D, key: String, pos: Vector2, flip_x: bool) -> void:
	var wtex: Texture2D = _tex.get(key, null)
	if wtex == null:
		return
	var ww := float(wtex.get_width())
	var wh := float(wtex.get_height())
	canvas.draw_set_transform(Vector2(pos.x + (ww if flip_x else 0.0), pos.y), 0.0, Vector2(-1.0 if flip_x else 1.0, 1.0))
	canvas.draw_texture_rect(wtex, Rect2(0.0, 0.0, ww, wh), false, Color(1.0, 1.0, 1.0, 0.85))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_attic_hatch(canvas: Node2D, pos: Vector2) -> void:
	var hx := pos.x - 19.0
	var hy := pos.y - 24.0
	canvas.draw_rect(Rect2(hx - 3.0, hy - 3.0, 44.0, 28.0), Color("#6b4a32"))
	canvas.draw_rect(Rect2(hx, hy, 38.0, 22.0), Color("#130f18"))
	var lx := pos.x - 10.0
	canvas.draw_rect(Rect2(lx, hy + 2.0, 2.0, 22.0), Color("#9c6d44"))
	canvas.draw_rect(Rect2(lx + 18.0, hy + 2.0, 2.0, 22.0), Color("#9c6d44"))
	for ry in [hy + 7.0, hy + 13.0, hy + 19.0]:
		canvas.draw_rect(Rect2(lx + 2.0, ry, 16.0, 2.0), Color("#b8895a"))
