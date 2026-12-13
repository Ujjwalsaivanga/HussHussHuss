extends RoomBase

const LADDER_POS := Vector2(492.0, 154.0)
const DOOR_POS := Vector2(76.0, 154.0)
const LAMP_POS := Vector2(276.0, 166.0)
const LAMP_INTERACT_RADIUS := 54.0
const SHOWCASE_POS := Vector2(346.0, 188.0)
const SHOWCASE_INTERACT_RADIUS := 56.0
const SUITCASE_POS := Vector2(104.0, 260.0)
const SUITCASE_INTERACT_RADIUS := 54.0
const NOTICE_BOARD_POS := Vector2(414.0, 84.0)
const NOTICE_BOARD_INTERACT_POS := Vector2(414.0, 154.0)
const NOTICE_BOARD_INTERACT_RADIUS := 68.0
const NOTICE_BOARD_TARGET_WIDTH := 104.0

const DREAMCATCHER_HOOK_POS := Vector2(122.0, 132.0)
const DREAMCATCHER_NAIL_LOCAL := Vector2(122.0, 74.0)
const DREAMCATCHER_HOOK_RADIUS := 42.0
const DRAWER_POS := Vector2(276.0, 166.0)
const DRAWER_INTERACT_RADIUS := 54.0

var _tex := {}
var _lamp_sprite: Sprite2D
var _lamp_mat: ShaderMaterial
var _lamp_modal: MiniatureTaskModal
var _lamp_won_pending_restore: bool = false
var _showcase_sprite: Sprite2D
var _showcase_mat: ShaderMaterial
var _showcase_hint_node: Node2D
var _showcase_pulse_t: float = 0.0
var _double_seq: MiniatureDoubleSequence = null
var _notice_board_sprite: Sprite2D
var _notice_board_mat: ShaderMaterial
var _notice_hook_node: Node2D
var _notice_board_panel: NoticeBoardPanel
var _notice_board_size: Vector2 = Vector2(104.0, 72.0)

# Wall Hook, Hanging Dreamcatcher, Drawer, Golden Key Reaction, Crash State
var _hook_node: Node2D
var _hanging_dc_root: Node2D
var _hanging_hoop_spr: Sprite2D
var _hanging_tassels_spr: Sprite2D
var _hanging_glow: PointLight2D
var _hanging_sparkle_node: Node2D
var _hanging_sparkles: Array[Dictionary] = []
var _hang_animating: bool = false
var _sway_time: float = 0.0
var _drawer_body: StaticBody2D
var _drawer_sprite: Sprite2D
var _drawer_mat: ShaderMaterial
var _drawer_tray: Node2D
var _drawer_dust_node: Node2D
var _drawer_dust: Array[Dictionary] = []
var _drawer_slide_offset: float = 0.0
var _drawer_panel: BedroomDrawerPanel
var _crash_mess_node: Node2D
var _miniature_empty_node: Node2D
var _key_flicker_timer: float = 0.0
var _key_flicker_step: float = 0.0
var _chase_setup_done: bool = false
var _chase_door_leaf: Node2D
var _chase_door_handle: Node2D
var _chase_door_open_pct: float = 0.0

# Suitcase & Lock / Tassel UI
var _suitcase_body: StaticBody2D
var _suitcase_sprite: Sprite2D
var _suitcase_mat: ShaderMaterial
var _suitcase_closed_tex: Texture2D
var _suitcase_open_tex: Texture2D
var _lock_ui_tex: Texture2D
var _tassel_tex: Texture2D
var _dreamcatcher_full_tex: Texture2D
var _suitcase_modal: CanvasLayer
var _suitcase_digits: Array[int] = [0, 0, 0, 0]
var _suitcase_digit_labels: Array[Label] = []
var _suitcase_lock_group: VBoxContainer
var _suitcase_open_group: VBoxContainer
var _suitcase_status_label: Label
var _suitcase_tassel_btn: TextureButton


func _ready() -> void:
	room_id = "bedroom"
	room_title = "Bedroom"
	default_spawn = Vector2(492.0, 172.0)
	default_facing = Vector2.DOWN

	_exits = [
		{
			"pos": LADDER_POS,
			"radius": 36.0,
			"label": "E - Climb up to Attic",
			"target_room": "attic",
			"target_tag": "from_bedroom",
			"spawn_tag": "from_attic",
			"spawn_pos": Vector2(492.0, 172.0),
		},
		{
			"pos": DOOR_POS,
			"radius": 38.0,
			"label": "E - Go downstairs to Living Room",
			"target_room": "living",
			"target_tag": "from_bedroom",
			"spawn_tag": "from_living",
			"spawn_pos": Vector2(76.0, 172.0),
		},
	]

	for key in ["room_empty", "door", "notice_board", "window"]:
		var p: String = "res://assets/bedroom/" + String(key) + ".png"
		var t := Player._load_tex(p)
		if t == null:
			_missing_assets.append(p)
		_tex[key] = t

	_setup_room_common()
	_setup_suitcase()
	if player != null:
		player.set_darkness_light_enabled(false)
	if room_world != null:
		_lamp_sprite = room_world.get_node_or_null("Prop_drawer_unit/table_lamp") as Sprite2D
		if _lamp_sprite != null:
			_lamp_mat = _make_outline_mat()
			_lamp_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_lamp_sprite.material = _lamp_mat
		var sc_body := room_world.get_node_or_null("Prop_miniature_showcase")
		if sc_body != null:
			for ch in sc_body.get_children():
				if ch is Sprite2D and (ch as Sprite2D).texture != null and (ch as Sprite2D).texture.get_height() >= 60:
					_showcase_sprite = ch as Sprite2D
					break
		if _showcase_sprite != null:
			_showcase_mat = _make_outline_mat()
			_showcase_mat.set_shader_parameter("outline_color", Color("#a8d6ff"))
			_showcase_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_showcase_sprite.material = _showcase_mat
		if sc_body != null:
			_showcase_hint_node = Node2D.new()
			_showcase_hint_node.name = "ShowcaseDoubleHint"
			_showcase_hint_node.position = Vector2(0.0, -56.0)
			_showcase_hint_node.z_index = 2
			_showcase_hint_node.visible = false
			_showcase_hint_node.draw.connect(_draw_showcase_hint)
			sc_body.add_child(_showcase_hint_node)
		_setup_notice_board()
		_setup_post_hide_seek_bedroom()
	var gs_ready := _get_game_state()
	if gs_ready != null:
		if String(gs_ready.spawn_tag) == "at_lamp":
			gs_ready.spawn_tag = ""
			_jump_to_lamp()
		elif String(gs_ready.spawn_tag) == "at_showcase":
			gs_ready.spawn_tag = ""
			_jump_to_showcase()
		elif String(gs_ready.spawn_tag) == "at_board":
			gs_ready.spawn_tag = ""
			_jump_to_notice_board()
		elif String(gs_ready.spawn_tag) == "at_suitcase":
			gs_ready.spawn_tag = ""
			_jump_to_suitcase()
		elif String(gs_ready.spawn_tag) == "at_merge":
			gs_ready.spawn_tag = ""
			_jump_to_dreamcatcher_merge()
		elif String(gs_ready.spawn_tag) == "after_hide_seek":
			gs_ready.spawn_tag = ""
			_jump_after_hide_seek()
		elif String(gs_ready.spawn_tag) == "at_drawer":
			gs_ready.spawn_tag = ""
			_jump_to_drawer()
		elif bool(gs_ready.chit_collected) and not bool(gs_ready.lamp_puzzle_solved):
			call_deferred("_show_dialogue", "Chit Riddle", String(gs_ready.get("RIDDLE_TEXT")))
		elif bool(gs_ready.miniature_double_seen) and not bool(gs_ready.box_collected) and not bool(gs_ready.hide_seek_done):
			call_deferred("_show_dialogue", "Box Riddle", String(gs_ready.get("BOX_RIDDLE_TEXT")))
	if _backdrop != null:
		_backdrop.queue_redraw()


func _jump_to_lamp() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(LAMP_POS + Vector2(0.0, 28.0)))
		player.set_facing(Vector2.UP)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(-28.0, 0.0))
		cat.reset_trail()
	_update_y_sort()


func _jump_to_showcase() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(SHOWCASE_POS + Vector2(-34.0, 24.0)))
		player.set_facing(Vector2.RIGHT)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(-26.0, 6.0))
		cat.reset_trail()
	_update_y_sort()


func _jump_to_drawer() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(DRAWER_POS + Vector2(0.0, 26.0)))
		player.set_facing(Vector2.UP)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(-28.0, 6.0))
		cat.reset_trail()
	_update_y_sort()


func _jump_after_hide_seek() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(Vector2(176.0, 174.0)))
		player.set_facing(Vector2.LEFT)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(28.0, 6.0))
		cat.reset_trail()
	_update_y_sort()


func _jump_to_dreamcatcher_merge() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(Vector2(122.0, 152.0)))
		player.set_facing(Vector2.UP)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(28.0, 6.0))
		cat.reset_trail()
	if _bag_panel != null:
		_bag_panel.visible = true
		_refresh_bag_panel()
	_update_y_sort()


func _jump_to_notice_board() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(NOTICE_BOARD_INTERACT_POS))
		player.set_facing(Vector2.UP)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(28.0, 6.0))
		cat.reset_trail()
	_update_y_sort()


func _jump_to_suitcase() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(Vector2(146.0, 260.0)))
		player.set_facing(Vector2.LEFT)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(28.0, 6.0))
		cat.reset_trail()
	_update_y_sort()


func _setup_notice_board() -> void:
	var nbtex: Texture2D = _tex.get("notice_board", null)
	if nbtex == null:
		nbtex = Player._create_placeholder_tex(78, 54, Color("#8f673f"))
	var sc := NOTICE_BOARD_TARGET_WIDTH / maxf(1.0, float(nbtex.get_width()))
	_notice_board_size = Vector2(float(nbtex.get_width()) * sc, float(nbtex.get_height()) * sc)

	_notice_board_sprite = Sprite2D.new()
	_notice_board_sprite.name = "NoticeBoard"
	_notice_board_sprite.texture = nbtex
	_notice_board_sprite.position = NOTICE_BOARD_POS
	_notice_board_sprite.scale = Vector2(sc, sc)
	_notice_board_sprite.z_as_relative = false
	_notice_board_sprite.z_index = 2
	_notice_board_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_notice_board_mat = _make_outline_mat()
	_notice_board_sprite.material = _notice_board_mat
	room_world.add_child(_notice_board_sprite)

	_notice_hook_node = Node2D.new()
	_notice_hook_node.name = "EmptyHookOverlay"
	_notice_hook_node.z_as_relative = false
	_notice_hook_node.z_index = 3
	_notice_hook_node.draw.connect(_draw_notice_empty_hook)
	_notice_board_sprite.add_child(_notice_hook_node)

	_notice_board_panel = NoticeBoardPanel.new()
	_notice_board_panel.name = "NoticeBoardPanel"
	add_child(_notice_board_panel)
	_notice_board_panel.board_solved.connect(_on_notice_board_solved)
	_notice_board_panel.dreamcatcher_claimed.connect(_on_dreamcatcher_claimed)
	_notice_board_panel.panel_closed.connect(_on_notice_board_closed)
	for m in _notice_board_panel.missing_assets:
		if not _missing_assets.has(m):
			_missing_assets.append(m)


func _draw_notice_empty_hook() -> void:
	if _notice_hook_node == null:
		return
	var gs := _get_game_state()
	if gs == null or not bool(gs.dreamcatcher_collected):
		return
	# Small empty hook & faded cork spot where the dreamcatcher hung
	_notice_hook_node.draw_rect(Rect2(Vector2(-10.0, -10.0), Vector2(20.0, 22.0)), Color(0.45, 0.30, 0.18, 0.45))
	_notice_hook_node.draw_circle(Vector2(0.0, -8.0), 2.2, Color("#d4b06a"))
	_notice_hook_node.draw_arc(Vector2(0.0, -6.5), 2.0, 0.0, PI, 10, Color("#a38142"), 1.2)


func _process(delta: float) -> void:
	super._process(delta)
	var dt := minf(delta, 0.05)
	_sway_time += dt
	_showcase_pulse_t += dt
	var gs := _get_game_state()
	var near_lamp := player != null and _can_interact_lamp() and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS
	if _lamp_mat != null:
		_lamp_mat.set_shader_parameter("outline_alpha", 1.0 if not _modal_open and near_lamp else 0.0)
	var can_sc := _can_inspect_showcase()
	if _showcase_hint_node != null:
		_showcase_hint_node.visible = can_sc and not _modal_open
		if _showcase_hint_node.visible:
			_showcase_hint_node.queue_redraw()
	if _showcase_mat != null and player != null:
		if not _modal_open and can_sc:
			var near_sc := player.global_position.distance_to(_showcase_world_pos()) <= SHOWCASE_INTERACT_RADIUS
			if near_sc:
				_showcase_mat.set_shader_parameter("outline_color", Color("#ffe08a"))
				_showcase_mat.set_shader_parameter("outline_alpha", 1.0)
				if _dialogue_panel != null and _dialogue_panel.visible and _dialogue_label != null and "miniature showcase" in _dialogue_label.text:
					_dialogue_panel.visible = false
			else:
				_showcase_mat.set_shader_parameter("outline_color", Color("#a8d6ff"))
				_showcase_mat.set_shader_parameter("outline_alpha", 0.42 + 0.34 * sin(_showcase_pulse_t * 4.5))
		else:
			_showcase_mat.set_shader_parameter("outline_alpha", 0.0)
	if _drawer_mat != null and player != null:
		var near_drawer := not _can_interact_lamp() and gs != null and bool(gs.dreamcatcher_hung) and player.global_position.distance_to(_drawer_world_pos()) <= DRAWER_INTERACT_RADIUS
		_drawer_mat.set_shader_parameter("outline_alpha", 1.0 if not _modal_open and near_drawer else 0.0)
	if _suitcase_mat != null and player != null:
		var show_sc_outline := not _modal_open and _can_interact_suitcase() and player.global_position.distance_to(_suitcase_world_pos()) <= SUITCASE_INTERACT_RADIUS
		_suitcase_mat.set_shader_parameter("outline_alpha", 1.0 if show_sc_outline else 0.0)
	var near_board := player != null and _is_near_notice_board()
	if _notice_board_mat != null:
		_notice_board_mat.set_shader_parameter("outline_alpha", 1.0 if not _modal_open and near_board else 0.0)
	if _notice_hook_node != null:
		_notice_hook_node.queue_redraw()
	if _hook_node != null:
		_hook_node.queue_redraw()
	_update_hanging_dreamcatcher_sway(dt)
	_update_drawer_dust(dt)
	_update_key_reaction_flicker(dt)
	var fc := get_node_or_null("/root/FinalChaseController") as FinalChaseController
	if gs != null and bool(gs.get("chase_active")) and fc != null and fc.is_chase_active():
		if fc.bedroom_door_open and player != null and player.global_position.distance_to(room_world.to_global(DOOR_POS)) <= 30.0:
			fc.enter_stairs_to_living(self)


func _draw_showcase_hint() -> void:
	if _showcase_hint_node == null:
		return
	var pulse := 0.55 + 0.35 * sin(_showcase_pulse_t * 4.2)
	_showcase_hint_node.draw_rect(Rect2(-6.0, -14.0, 12.0, 18.0), Color(0.18, 0.09, 0.30, 0.55 * pulse))
	_showcase_hint_node.draw_rect(Rect2(-2.0, -9.0, 2.0, 2.0), Color(1.0, 0.28, 0.36, 0.85 * pulse))
	_showcase_hint_node.draw_rect(Rect2(1.0, -9.0, 2.0, 2.0), Color(1.0, 0.28, 0.36, 0.85 * pulse))


func _is_near_notice_board() -> bool:
	if player == null:
		return false
	var target := room_world.to_global(NOTICE_BOARD_INTERACT_POS) if room_world != null else NOTICE_BOARD_INTERACT_POS
	return player.global_position.distance_to(target) <= NOTICE_BOARD_INTERACT_RADIUS


func _can_interact_lamp() -> bool:
	var gs := _get_game_state()
	if gs == null or bool(gs.lamp_puzzle_solved):
		return false
	return bool(gs.chit_collected) or gs.has_item("chit_riddle")


func _lamp_world_pos() -> Vector2:
	return room_world.to_global(LAMP_POS) if room_world != null else LAMP_POS


func _can_inspect_showcase() -> bool:
	var gs := _get_game_state()
	if gs == null or _is_restoring:
		return false
	return bool(gs.lamp_puzzle_solved) and not bool(gs.miniature_double_seen) and not bool(gs.hide_seek_done)


func _showcase_world_pos() -> Vector2:
	return room_world.to_global(SHOWCASE_POS) if room_world != null else SHOWCASE_POS


func _get_room_interactable() -> Dictionary:
	if player == null or _hang_animating:
		return {}
	var gs := _get_game_state()
	if gs != null and bool(gs.get("chase_active")):
		var fc := get_node_or_null("/root/FinalChaseController") as FinalChaseController
		if fc != null and player.global_position.distance_to(room_world.to_global(DOOR_POS)) <= 54.0:
			if not fc.bedroom_door_open:
				return {"type": "chase_bedroom_door", "label": "E - Open Door"}
			return {"type": "chase_stairs", "label": "E - Run Downstairs"}
		return {}
	if _can_interact_lamp() and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS:
		return {"type": "lamp_puzzle", "label": "E / Click - Use Table Lamp (Counterbalance)"}
	if _can_inspect_showcase() and player.global_position.distance_to(_showcase_world_pos()) <= SHOWCASE_INTERACT_RADIUS:
		return {"type": "showcase_double", "label": "E / Click - Inspect Miniature Showcase"}
	if not _can_interact_lamp() and gs != null and bool(gs.dreamcatcher_hung) and player.global_position.distance_to(_drawer_world_pos()) <= DRAWER_INTERACT_RADIUS:
		return {"type": "drawer", "label": "E: open"}
	if _can_interact_suitcase() and player.global_position.distance_to(_suitcase_world_pos()) <= SUITCASE_INTERACT_RADIUS:
		if gs != null and bool(gs.suitcase_unlocked):
			return {"type": "suitcase", "label": "E - Search Open Suitcase"}
		return {"type": "suitcase", "label": "E - Unlock Suitcase"}
	if gs != null and not bool(gs.dreamcatcher_hung) and player.global_position.distance_to(_hook_world_pos()) <= DREAMCATCHER_HOOK_RADIUS:
		if String(gs.held_item) == "dreamcatcher_restored":
			return {"type": "dreamcatcher_hook", "label": "E - Hang Dreamcatcher"}
	if gs != null and _is_near_notice_board() and bool(gs.wet_note_found) and not bool(gs.dreamcatcher_collected):
		return {"type": "notice_board", "label": "E: look closer"}
	return {}


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E and not _modal_open and not _hang_animating:
		if _get_room_interactable().is_empty():
			var gs := _get_game_state()
			if gs != null and player != null and not bool(gs.dreamcatcher_hung) and player.global_position.distance_to(_hook_world_pos()) <= DREAMCATCHER_HOOK_RADIUS:
				if gs.has_item("dreamcatcher_restored"):
					gs.say("Girl", "I should hold the dreamcatcher first.")
				else:
					gs.say("Girl", "There's a nail here. I wonder what hung on it.")
				return
			if gs != null and player != null and not _can_interact_lamp() and not bool(gs.dreamcatcher_hung) and player.global_position.distance_to(_drawer_world_pos()) <= DRAWER_INTERACT_RADIUS:
				gs.say("Girl", "It won't budge.")
				return
			if _is_near_notice_board():
				if gs != null and not bool(gs.wet_note_found):
					gs.say("Girl", "Just some old pictures.")
					return
				elif gs != null and bool(gs.dreamcatcher_collected):
					gs.say("Girl", "Just the empty hook left on the board.")
					return
	super._unhandled_input(event)


func _on_room_interact(data: Dictionary) -> void:
	var typ := String(data.get("type", ""))
	if typ == "chase_bedroom_door":
		var fc := get_node_or_null("/root/FinalChaseController") as FinalChaseController
		if fc != null:
			fc.open_bedroom_door_chase(self)
	elif typ == "chase_stairs":
		var fc2 := get_node_or_null("/root/FinalChaseController") as FinalChaseController
		if fc2 != null:
			fc2.enter_stairs_to_living(self)
	elif typ == "lamp_puzzle":
		_open_lamp_puzzle()
	elif typ == "showcase_double":
		_open_miniature_double_sequence()
	elif typ == "drawer":
		_interact_with_drawer()
	elif typ == "suitcase":
		_open_suitcase_modal()
	elif typ == "dreamcatcher_hook":
		_hang_dreamcatcher()
	elif typ == "notice_board":
		_interact_with_notice_board()


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
	if _hang_animating:
		return true
	var gs_chase := _get_game_state()
	if gs_chase != null and bool(gs_chase.get("chase_active")):
		return false
	var hook_rect := Rect2(DREAMCATCHER_NAIL_LOCAL - Vector2(18.0, 14.0), Vector2(36.0, 56.0))
	if hook_rect.has_point(room_local_pos):
		var gs_h := _get_game_state()
		if gs_h != null and not bool(gs_h.dreamcatcher_hung):
			if gs_h.has_item("dreamcatcher_restored"):
				if String(gs_h.held_item) == "dreamcatcher_restored":
					gs_h.say("Girl", "Press E near the nail to hang the dreamcatcher.")
				else:
					gs_h.say("Girl", "I should hold the dreamcatcher first.")
			else:
				gs_h.say("Girl", "There's a nail here. I wonder what hung on it.")
			return true
	if _can_interact_suitcase():
		var sc_rect := Rect2(SUITCASE_POS.x - 24.0, SUITCASE_POS.y - 42.0, 48.0, 44.0)
		if sc_rect.has_point(room_local_pos):
			if player != null and player.global_position.distance_to(_suitcase_world_pos()) <= SUITCASE_INTERACT_RADIUS + 8.0:
				_open_suitcase_modal()
			else:
				var gs := _get_game_state()
				if gs != null:
					gs.say("Girl", "I should walk closer to the suitcase.")
			return true
	var board_rect := Rect2(NOTICE_BOARD_POS - _notice_board_size * 0.5, _notice_board_size)
	if board_rect.has_point(room_local_pos):
		var gs := _get_game_state()
		if gs != null and not bool(gs.wet_note_found):
			gs.say("Girl", "Just some old pictures.")
		elif gs != null and bool(gs.dreamcatcher_collected):
			gs.say("Girl", "Just the empty hook left on the board.")
		elif _is_near_notice_board():
			_interact_with_notice_board()
		elif gs != null:
			gs.say("Girl", "I should walk closer to look at the board.")
		return true
	if _can_inspect_showcase():
		var sc_rect := Rect2(SHOWCASE_POS.x - 32.0, SHOWCASE_POS.y - 96.0, 64.0, 102.0)
		if sc_rect.has_point(room_local_pos):
			if player != null and player.global_position.distance_to(_showcase_world_pos()) <= SHOWCASE_INTERACT_RADIUS + 8.0:
				_open_miniature_double_sequence()
			else:
				var gs := _get_game_state()
				if gs != null:
					gs.say("Girl", "I should walk closer to inspect the miniature showcase.")
			return true
	var drawer_rect := Rect2(DRAWER_POS.x - 22.0, DRAWER_POS.y - 46.0, 44.0, 50.0)
	if not _can_interact_lamp() and drawer_rect.has_point(room_local_pos):
		var gs_d := _get_game_state()
		if player != null and player.global_position.distance_to(_drawer_world_pos()) <= DRAWER_INTERACT_RADIUS + 8.0:
			if gs_d != null and bool(gs_d.dreamcatcher_hung):
				_interact_with_drawer()
			elif gs_d != null:
				gs_d.say("Girl", "It won't budge.")
		elif gs_d != null:
			gs_d.say("Girl", "I should walk closer to the drawer.")
		return true
	if not _can_interact_lamp():
		return false
	var lamp_rect := Rect2(LAMP_POS.x - 24.0, LAMP_POS.y - 76.0, 48.0, 82.0)
	if not lamp_rect.has_point(room_local_pos):
		return false
	if player != null and player.global_position.distance_to(_lamp_world_pos()) <= LAMP_INTERACT_RADIUS + 8.0:
		_open_lamp_puzzle()
	else:
		var gs := _get_game_state()
		if gs != null:
			gs.say("Girl", "I should walk closer to the table lamp.")
	return true


func _open_miniature_double_sequence() -> void:
	if not _can_inspect_showcase():
		return
	if _double_seq != null and is_instance_valid(_double_seq):
		return
	if player != null:
		var look_dir := _showcase_world_pos() - player.global_position
		if look_dir.length_squared() > 1.0:
			player.set_facing(look_dir)
	_play_sfx("ui", "interact")
	set_modal_open(true)
	if _hud_layer != null:
		_hud_layer.visible = false
	_double_seq = MiniatureDoubleSequence.launch(self)
	_double_seq.sequence_finished.connect(_on_miniature_double_finished)


func _on_miniature_double_finished() -> void:
	_double_seq = null
	if _hud_layer != null:
		_hud_layer.visible = true
	set_modal_open(false)
	if player != null:
		player.set_emotion(Player.Emotion.FEARED)
	var gs := _get_game_state()
	if gs != null:
		gs.miniature_double_seen = true
		gs.add_item("box_riddle")
		gs.set_held_item("box_riddle")
		gs.set_objective("Head downstairs to the Living Room. Follow the riddle.")
		gs.say("Box Riddle", String(gs.get("BOX_RIDDLE_TEXT")))
		call_deferred("_open_item_inspect_modal", "box_riddle")


func _interact_with_notice_board() -> void:
	var gs := _get_game_state()
	if gs == null or _modal_open or _notice_board_panel == null:
		return
	if not bool(gs.wet_note_found):
		gs.say("Girl", "Just some old pictures.")
		return
	if bool(gs.dreamcatcher_collected):
		gs.say("Girl", "Just the empty hook left on the board.")
		return
	_play_sfx("ui", "interact")
	set_modal_open(true)
	_notice_board_panel.open_board(gs.board_found_diffs)


func _on_notice_board_solved() -> void:
	var gs := _get_game_state()
	if gs != null:
		gs.board_solved = true


func _on_dreamcatcher_claimed(screen_pos: Vector2) -> void:
	var gs := _get_game_state()
	if gs != null:
		gs.board_solved = true
		gs.dreamcatcher_collected = true
		gs.add_item("dreamcatcher_broken")
		gs.add_item("cloth_riddle")
		gs.set_held_item("dreamcatcher_broken")
		gs.set_story_step(maxi(7, int(gs.story_step)))
		gs.set_objective("Something is missing from the dreamcatcher. Follow the riddle.")
	if _notice_hook_node != null:
		_notice_hook_node.queue_redraw()
	var dc_tex := Player._load_tex("res://assets/bedroom/dreamcatcher.png")
	if dc_tex == null:
		dc_tex = Player._create_placeholder_tex(64, 120, Color("#c69f68"))
	play_fly_to_inventory(screen_pos, dc_tex, Vector2(0.19, 0.19), func() -> void:
		_play_sfx("ui", "success")
		var gs_after := _get_game_state()
		if gs_after != null:
			gs_after.say("Dreamcatcher Riddle", String(gs_after.get("DREAMCATCHER_CLOTH_RIDDLE_TEXT")))
			call_deferred("_open_item_inspect_modal", "cloth_riddle")
	, Vector2(0.035, 0.035))


func _on_notice_board_closed() -> void:
	set_modal_open(false)


func _open_lamp_puzzle() -> void:
	if not _can_interact_lamp():
		return
	if _lamp_modal != null and is_instance_valid(_lamp_modal):
		return
	_lamp_won_pending_restore = false
	_play_sfx("ui", "interact")
	_lamp_modal = MiniatureTaskModal.launch(
		self,
		MiniaturePuzzle.Stage.SEESAW,
		Callable(self, "_on_lamp_puzzle_completed"),
		true,
		1.2
	)
	_lamp_modal.lbl_caption.text = "Counterbalance the plank with the heavy boxes, jump the hurdle, and reach the gate to restore gravity!"
	_lamp_modal.task_closed.connect(_on_lamp_modal_closed)


func _on_lamp_puzzle_completed() -> void:
	_lamp_won_pending_restore = true
	var gs := _get_game_state()
	if gs != null:
		gs.lamp_puzzle_solved = true


func _on_lamp_modal_closed() -> void:
	_lamp_modal = null
	if not _lamp_won_pending_restore:
		return
	_lamp_won_pending_restore = false
	var gs := _get_game_state()
	if gs != null:
		gs.lamp_puzzle_solved = true
		gs.remove_item("chit_riddle")
		gs.set_story_step(4)
		gs.set_objective("Inspect the miniature showcase in the bedroom.")
		gs.say("Girl", "The room fell back into place! Something near the miniature showcase looks different.")


func _draw_backdrop(canvas: Node2D) -> void:
	var bg: Texture2D = _tex.get("room_empty", null)
	if bg != null:
		canvas.draw_texture_rect(bg, Rect2(0.0, 0.0, ROOM_W, ROOM_H), false)
	else:
		canvas.draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#261f2d"))
		canvas.draw_rect(FLOOR_RECT, Color("#6e4d37"))

	var dtex: Texture2D = _tex.get("door", null)
	if dtex != null:
		canvas.draw_texture_rect(dtex, Rect2(46.0, 142.0 - float(dtex.get_height()), float(dtex.get_width()), float(dtex.get_height())), false)

	_draw_bedroom_ladder(canvas)

	var wtex: Texture2D = _tex.get("window", null)
	if wtex != null:
		canvas.draw_texture_rect(wtex, Rect2(534.0, 36.0, float(wtex.get_width()), float(wtex.get_height())), false)


func _setup_suitcase() -> void:
	if room_world == null:
		return
	_suitcase_closed_tex = Player._load_tex("res://assets/bedroom/suitcase_closed.png")
	_suitcase_open_tex = Player._load_tex("res://assets/bedroom/suitcase_open.png")
	_lock_ui_tex = Player._load_tex("res://assets/bedroom/suitcase_lock_ui.png")
	_tassel_tex = Player._load_tex("res://assets/items/tassel.png")
	_dreamcatcher_full_tex = Player._load_tex("res://assets/bedroom/dreamcatcher_detailed.png")

	_suitcase_body = StaticBody2D.new()
	_suitcase_body.name = "BedroomSuitcase"
	_suitcase_body.position = SUITCASE_POS
	_suitcase_body.z_as_relative = false
	_suitcase_body.z_index = roundi(SUITCASE_POS.y)
	room_world.add_child(_suitcase_body)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(36.0, 16.0)
	col.shape = shape
	col.position = Vector2(0.0, -6.0)
	_suitcase_body.add_child(col)

	var shadow := Sprite2D.new()
	shadow.texture = Player._create_oval_shadow_tex(40, 12, 0.25)
	shadow.position = Vector2(0.0, 1.0)
	shadow.z_index = -1
	_suitcase_body.add_child(shadow)

	_suitcase_sprite = Sprite2D.new()
	_suitcase_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_suitcase_mat = _make_outline_mat()
	_suitcase_sprite.material = _suitcase_mat
	_suitcase_body.add_child(_suitcase_sprite)
	_refresh_suitcase_sprite()


func _refresh_suitcase_sprite() -> void:
	if _suitcase_sprite == null:
		return
	var gs := _get_game_state()
	var is_open := gs != null and bool(gs.suitcase_unlocked)
	var t := _suitcase_open_tex if is_open else _suitcase_closed_tex
	if t != null:
		_suitcase_sprite.texture = t
		_suitcase_sprite.position = Vector2(0.0, -float(t.get_height()) * 0.5)


func _suitcase_world_pos() -> Vector2:
	return room_world.to_global(SUITCASE_POS) if room_world != null else SUITCASE_POS


func _can_interact_suitcase() -> bool:
	var gs := _get_game_state()
	if gs == null:
		return false
	return not bool(gs.tassel_collected)


func _open_suitcase_modal() -> void:
	if _suitcase_modal != null and is_instance_valid(_suitcase_modal):
		return
	set_modal_open(true)
	_play_sfx("ui", "interact")

	_suitcase_modal = CanvasLayer.new()
	_suitcase_modal.layer = 22
	add_child(_suitcase_modal)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.04, 0.72)
	_suitcase_modal.add_child(dim)

	var panel := PanelContainer.new()
	panel.position = Vector2(110.0, 24.0)
	panel.size = Vector2(420.0, 312.0)
	_suitcase_modal.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	panel.add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var title := Label.new()
	title.text = "Vintage Travel Suitcase"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(_close_suitcase_modal)
	hdr.add_child(close_btn)

	_suitcase_status_label = Label.new()
	_suitcase_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_suitcase_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_suitcase_status_label.add_theme_font_size_override("font_size", 9)
	_suitcase_status_label.add_theme_color_override("font_color", Color("#f0cf82"))
	root.add_child(_suitcase_status_label)

	# Lock View
	_suitcase_lock_group = VBoxContainer.new()
	_suitcase_lock_group.alignment = BoxContainer.ALIGNMENT_CENTER
	_suitcase_lock_group.add_theme_constant_override("separation", 6)
	root.add_child(_suitcase_lock_group)

	if _lock_ui_tex != null:
		var lock_pic := TextureRect.new()
		lock_pic.texture = _lock_ui_tex
		lock_pic.custom_minimum_size = Vector2(90.0, 72.0)
		lock_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_suitcase_lock_group.add_child(lock_pic)

	var dials_row := HBoxContainer.new()
	dials_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dials_row.add_theme_constant_override("separation", 12)
	_suitcase_lock_group.add_child(dials_row)

	_suitcase_digit_labels.clear()
	for i in range(4):
		var col_box := VBoxContainer.new()
		col_box.alignment = BoxContainer.ALIGNMENT_CENTER
		dials_row.add_child(col_box)

		var up_btn := Button.new()
		up_btn.text = "▲"
		up_btn.focus_mode = Control.FOCUS_NONE
		up_btn.pressed.connect(_step_suitcase_digit.bind(i, 1))
		col_box.add_child(up_btn)

		var dlbl := Label.new()
		dlbl.text = str(_suitcase_digits[i])
		dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dlbl.add_theme_font_size_override("font_size", 14)
		col_box.add_child(dlbl)
		_suitcase_digit_labels.append(dlbl)

		var dn_btn := Button.new()
		dn_btn.text = "▼"
		dn_btn.focus_mode = Control.FOCUS_NONE
		dn_btn.pressed.connect(_step_suitcase_digit.bind(i, -1))
		col_box.add_child(dn_btn)

	var unlock_btn := Button.new()
	unlock_btn.text = "Unlock Suitcase"
	unlock_btn.focus_mode = Control.FOCUS_NONE
	unlock_btn.pressed.connect(_try_unlock_suitcase)
	_suitcase_lock_group.add_child(unlock_btn)

	# Open Suitcase Interior View (Tassel pickup)
	_suitcase_open_group = VBoxContainer.new()
	_suitcase_open_group.alignment = BoxContainer.ALIGNMENT_CENTER
	_suitcase_open_group.add_theme_constant_override("separation", 8)
	root.add_child(_suitcase_open_group)

	if _suitcase_open_tex != null:
		var open_pic := TextureRect.new()
		open_pic.texture = _suitcase_open_tex
		open_pic.custom_minimum_size = Vector2(180.0, 118.0)
		open_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		open_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		open_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_suitcase_open_group.add_child(open_pic)

	_suitcase_tassel_btn = TextureButton.new()
	_suitcase_tassel_btn.texture_normal = _tassel_tex
	_suitcase_tassel_btn.custom_minimum_size = Vector2(54.0, 54.0)
	_suitcase_tassel_btn.ignore_texture_size = true
	_suitcase_tassel_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_suitcase_tassel_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_suitcase_tassel_btn.focus_mode = Control.FOCUS_NONE
	_suitcase_tassel_btn.pressed.connect(_collect_tassel_from_suitcase)
	_suitcase_open_group.add_child(_suitcase_tassel_btn)

	var take_btn := Button.new()
	take_btn.text = "Take Missing Tassel"
	take_btn.focus_mode = Control.FOCUS_NONE
	take_btn.pressed.connect(_collect_tassel_from_suitcase)
	_suitcase_open_group.add_child(take_btn)

	var gs := _get_game_state()
	var unlocked := gs != null and bool(gs.suitcase_unlocked)
	_suitcase_lock_group.visible = not unlocked
	_suitcase_open_group.visible = unlocked
	_suitcase_status_label.text = "Inside the suitcase... the missing tassel!" if unlocked else "Packed for a journey never made,\nIn the living room where shadows fade.\nFour secret digits hold it tight—\nUnlock what’s hidden out of sight."


func _step_suitcase_digit(idx: int, delta: int) -> void:
	_suitcase_digits[idx] = posmod(_suitcase_digits[idx] + delta, 10)
	if idx < _suitcase_digit_labels.size():
		_suitcase_digit_labels[idx].text = str(_suitcase_digits[idx])
	_play_sfx("ui", "tick")


func _try_unlock_suitcase() -> void:
	var entered := "%d%d%d%d" % [_suitcase_digits[0], _suitcase_digits[1], _suitcase_digits[2], _suitcase_digits[3]]
	var gs := _get_game_state()
	var target_code := String(gs.suitcase_code) if gs != null else "7392"
	if entered == target_code:
		_play_sfx("ui", "success")
		if gs != null:
			gs.suitcase_unlocked = true
		_refresh_suitcase_sprite()
		_suitcase_lock_group.visible = false
		_suitcase_open_group.visible = true
		_suitcase_status_label.text = "Unlocked! There's a crimson tassel tucked inside!"
	else:
		_play_sfx("ui", "fail")
		_suitcase_status_label.text = "Wrong code (%s). Check the chit under the kitchen tablecloth." % entered


func _collect_tassel_from_suitcase() -> void:
	_play_sfx("ui", "success")
	var gs := _get_game_state()
	if gs != null:
		gs.tassel_collected = true
		gs.add_item("tassel")
		gs.set_held_item("tassel")
		if _tassel_tex != null:
			play_fly_to_inventory(Vector2(320.0, 180.0), _tassel_tex, Vector2(1.0, 1.0))
		if gs.has_item("dreamcatcher_broken") or gs.has_item("dreamcatcher_incomplete"):
			gs.set_objective("Open Bag [B] and join the Tassel with Mom's Dreamcatcher!")
			gs.say("Girl", "Found the missing crimson tassel! Press B to join it with Mom's half dreamcatcher!")
		else:
			gs.set_objective("Find Mom's half Dreamcatcher in the Living Room box, then join them in Bag [B]!")
			gs.say("Girl", "Found the missing crimson tassel! Now I need Mom's half dreamcatcher from the Living Room.")
	_close_suitcase_modal()


func _hook_world_pos() -> Vector2:
	return room_world.to_global(DREAMCATCHER_HOOK_POS) if room_world != null else DREAMCATCHER_HOOK_POS


func _drawer_world_pos() -> Vector2:
	return room_world.to_global(DRAWER_POS) if room_world != null else DRAWER_POS


func _setup_post_hide_seek_bedroom() -> void:
	if room_world == null:
		return
	if _dreamcatcher_full_tex == null:
		_dreamcatcher_full_tex = Player._load_tex("res://assets/bedroom/dreamcatcher_detailed.png")
		if _dreamcatcher_full_tex == null:
			_missing_assets.append("res://assets/bedroom/dreamcatcher_detailed.png")
			_dreamcatcher_full_tex = Player._create_placeholder_tex(42, 56, Color("#c69f68"))

	# Setup drawer unit animated tray, outline material, and BedroomDrawerPanel
	_drawer_body = room_world.get_node_or_null("Prop_drawer_unit") as StaticBody2D
	if _drawer_body != null:
		for c in _drawer_body.get_children():
			if c is Sprite2D and c.name != "table_lamp" and c.z_index != -5:
				_drawer_sprite = c as Sprite2D
				break
		if _drawer_sprite != null:
			_drawer_mat = _make_outline_mat()
			_drawer_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_drawer_sprite.material = _drawer_mat

		_drawer_tray = Node2D.new()
		_drawer_tray.name = "DrawerAnimatedTray"
		_drawer_tray.z_index = 2
		_drawer_tray.draw.connect(_draw_bedroom_drawer_tray)
		_drawer_body.add_child(_drawer_tray)

		_drawer_dust_node = Node2D.new()
		_drawer_dust_node.name = "DrawerDustPuff"
		_drawer_dust_node.z_index = 4
		_drawer_dust_node.draw.connect(_draw_drawer_dust)
		_drawer_body.add_child(_drawer_dust_node)

	_drawer_panel = BedroomDrawerPanel.new()
	_drawer_panel.name = "BedroomDrawerPanel"
	add_child(_drawer_panel)
	_drawer_panel.key_claimed.connect(_on_drawer_key_claimed)
	_drawer_panel.panel_closed.connect(_on_drawer_panel_closed)
	for m in _drawer_panel.missing_assets:
		if not _missing_assets.has(m):
			_missing_assets.append(m)

	# Setup Wall Hook & Hanging Dreamcatcher (split into hoop + lower tassels for out-of-phase pendulum)
	_hook_node = Node2D.new()
	_hook_node.name = "DreamcatcherWallHook"
	_hook_node.position = DREAMCATCHER_NAIL_LOCAL
	_hook_node.z_as_relative = false
	_hook_node.z_index = 3
	_hook_node.draw.connect(_draw_wall_hook)
	room_world.add_child(_hook_node)

	_hanging_dc_root = Node2D.new()
	_hanging_dc_root.name = "HangingDreamcatcher"
	_hanging_dc_root.position = DREAMCATCHER_NAIL_LOCAL
	_hanging_dc_root.z_as_relative = false
	_hanging_dc_root.z_index = 4
	_hanging_dc_root.visible = false
	room_world.add_child(_hanging_dc_root)

	var tex_w := float(_dreamcatcher_full_tex.get_width())
	var tex_h := float(_dreamcatcher_full_tex.get_height())
	var target_h := 56.0
	var sc := target_h / maxf(1.0, tex_h)
	var split_y := floorf(tex_h * 0.56)

	_hanging_hoop_spr = Sprite2D.new()
	_hanging_hoop_spr.texture = _dreamcatcher_full_tex
	_hanging_hoop_spr.region_enabled = true
	_hanging_hoop_spr.region_rect = Rect2(0.0, 0.0, tex_w, split_y)
	_hanging_hoop_spr.centered = false
	_hanging_hoop_spr.offset = Vector2(-tex_w * 0.5, 0.0)
	_hanging_hoop_spr.scale = Vector2(sc, sc)
	_hanging_hoop_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hanging_dc_root.add_child(_hanging_hoop_spr)

	_hanging_tassels_spr = Sprite2D.new()
	_hanging_tassels_spr.texture = _dreamcatcher_full_tex
	_hanging_tassels_spr.region_enabled = true
	_hanging_tassels_spr.region_rect = Rect2(0.0, split_y, tex_w, tex_h - split_y)
	_hanging_tassels_spr.centered = false
	_hanging_tassels_spr.offset = Vector2(-tex_w * 0.5, 0.0)
	_hanging_tassels_spr.position = Vector2(0.0, split_y * sc - 1.0)
	_hanging_tassels_spr.scale = Vector2(sc, sc)
	_hanging_tassels_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hanging_dc_root.add_child(_hanging_tassels_spr)

	_hanging_glow = PointLight2D.new()
	_hanging_glow.position = Vector2(0.0, 22.0)
	_hanging_glow.color = Color("#ffcf87")
	_hanging_glow.energy = 0.42
	_hanging_glow.texture_scale = 1.0
	_hanging_glow.texture = _make_radial_light_tex(96)
	_hanging_dc_root.add_child(_hanging_glow)

	_hanging_sparkle_node = Node2D.new()
	_hanging_sparkle_node.position = Vector2(0.0, 18.0)
	_hanging_sparkle_node.draw.connect(_draw_hanging_sparkles)
	_hanging_dc_root.add_child(_hanging_sparkle_node)

	# Post-Hide-And-Seek crash mess (decoration only) + empty miniature showcase state
	var gs := _get_game_state()
	if gs != null and bool(gs.hide_seek_done):
		var showcase := room_world.get_node_or_null("Prop_miniature_showcase") as Node2D
		if showcase != null:
			_miniature_empty_node = Node2D.new()
			_miniature_empty_node.name = "EmptyMiniatureOverlay"
			_miniature_empty_node.z_index = 2
			_miniature_empty_node.draw.connect(_draw_empty_miniature_glass)
			showcase.add_child(_miniature_empty_node)

		if not bool(gs.drawer_opened):
			_crash_mess_node = Node2D.new()
			_crash_mess_node.name = "BedroomCrashMess"
			_crash_mess_node.z_as_relative = false
			_crash_mess_node.z_index = 6
			_crash_mess_node.draw.connect(_draw_crash_mess)
			room_world.add_child(_crash_mess_node)

	if gs != null and bool(gs.dreamcatcher_hung):
		_hanging_dc_root.visible = true
		_drawer_slide_offset = 9.0
		if _drawer_tray != null:
			_drawer_tray.queue_redraw()
		if bool(gs.hide_seek_done) and not bool(gs.drawer_opened):
			gs.set_objective("Search the drawer.")
	elif gs != null and bool(gs.hide_seek_done) and not bool(gs.drawer_opened):
		gs.set_objective("Hang the dreamcatcher on the wall.")
		call_deferred("_announce_empty_miniature_enter")


func _announce_empty_miniature_enter() -> void:
	var gs := _get_game_state()
	if gs != null and bool(gs.hide_seek_done) and not bool(gs.dreamcatcher_hung) and not bool(gs.drawer_opened):
		gs.say("Dreamcatcher Riddle", String(gs.get("DREAMCATCHER_RIDDLE_TEXT")))


func _draw_crash_mess() -> void:
	if _crash_mess_node == null:
		return
	# 1) Tilted wall picture frame above the bedside drawer/lamp (clear of ladder & board)
	var frame_pivot := Vector2(276.0, 68.0)
	_crash_mess_node.draw_set_transform(frame_pivot, deg_to_rad(-16.0), Vector2.ONE)
	_crash_mess_node.draw_rect(Rect2(-12.0, -9.0, 24.0, 18.0), Color("#3d281a"))
	_crash_mess_node.draw_rect(Rect2(-9.0, -6.0, 18.0, 12.0), Color("#a89a84"))
	_crash_mess_node.draw_rect(Rect2(-12.0, -9.0, 24.0, 18.0), Color("#1e120a"), false, 1.2)
	_crash_mess_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 2) Knocked bedside book / trinket box lying on the floor below the dresser
	var floor_item := Vector2(474.0, 204.0)
	_crash_mess_node.draw_circle(floor_item + Vector2(1.0, 3.0), 10.0, Color(0.0, 0.0, 0.0, 0.25))
	_crash_mess_node.draw_set_transform(floor_item, deg_to_rad(24.0), Vector2.ONE)
	_crash_mess_node.draw_rect(Rect2(-8.0, -5.0, 16.0, 10.0), Color("#6b3c46"))
	_crash_mess_node.draw_rect(Rect2(-6.0, -3.0, 12.0, 6.0), Color("#d9ceb8"))
	_crash_mess_node.draw_rect(Rect2(-8.0, -5.0, 16.0, 10.0), Color("#2b171b"), false, 1.2)
	_crash_mess_node.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_empty_miniature_glass() -> void:
	if _miniature_empty_node == null:
		return
	# Faint glass reflections on the empty miniature display case (no figure/animation inside)
	_miniature_empty_node.draw_line(Vector2(-15.0, -66.0), Vector2(-9.0, -58.0), Color(0.80, 0.90, 1.0, 0.22), 1.0)
	_miniature_empty_node.draw_line(Vector2(-11.0, -68.0), Vector2(-4.0, -60.0), Color(0.80, 0.90, 1.0, 0.16), 1.0)


func _draw_wall_hook() -> void:
	if _hook_node == null:
		return
	var gs := _get_game_state()
	var can_glow: bool = gs != null and bool(gs.has_item("dreamcatcher_restored")) and not bool(gs.dreamcatcher_hung)
	var holding_dc: bool = gs != null and String(gs.held_item) == "dreamcatcher_restored" and not bool(gs.dreamcatcher_hung)
	var near: bool = player != null and player.global_position.distance_to(_hook_world_pos()) <= DREAMCATCHER_HOOK_RADIUS

	if can_glow and not _hang_animating:
		var pulse := 0.55 + 0.45 * sin(_sway_time * 4.2)
		var base_alpha := 0.28 * pulse if holding_dc else 0.14 * pulse
		_hook_node.draw_circle(Vector2.ZERO, 12.0, Color(1.0, 0.84, 0.46, base_alpha))
		if near and holding_dc:
			_hook_node.draw_arc(Vector2.ZERO, 7.5 + pulse * 1.5, 0.0, TAU, 16, Color(1.0, 0.92, 0.55, 0.85), 1.5)

	# Small wall shadow under the nail head
	_hook_node.draw_rect(Rect2(-1.5, 1.0, 4.0, 4.0), Color(0.0, 0.0, 0.0, 0.42))
	_hook_node.draw_rect(Rect2(-2.0, -2.0, 4.0, 4.0), Color(0.32, 0.26, 0.22, 0.95))
	_hook_node.draw_rect(Rect2(-1.0, -1.0, 2.0, 2.0), Color(0.86, 0.74, 0.54, 1.0))


func _draw_bedroom_drawer_tray() -> void:
	if _drawer_tray == null or _drawer_slide_offset <= 0.2:
		return
	# Dark inner drawer slot revealed as top drawer slides forward (8-10 px down)
	_drawer_tray.draw_rect(Rect2(-14.0, -34.0, 28.0, _drawer_slide_offset + 2.0), Color(0.09, 0.06, 0.05, 0.95))
	_drawer_tray.draw_rect(Rect2(-13.0, -34.0, 26.0, 3.0), Color(0.30, 0.20, 0.14, 0.85))
	# Slid wooden drawer front panel + small brass knob
	var front_y := -34.0 + _drawer_slide_offset
	_drawer_tray.draw_rect(Rect2(-14.0, front_y, 28.0, 10.0), Color("#6b482e"))
	_drawer_tray.draw_rect(Rect2(-14.0, front_y, 28.0, 10.0), Color("#362011"), false, 1.2)
	_drawer_tray.draw_rect(Rect2(-2.5, front_y + 3.5, 5.0, 3.0), Color("#cfa75b"))


func _draw_drawer_dust() -> void:
	if _drawer_dust_node == null:
		return
	for d in _drawer_dust:
		var a := clampf(float(d["life"]) / float(d["max_life"]), 0.0, 1.0) * 0.65
		_drawer_dust_node.draw_circle(d["pos"], float(d["size"]), Color(0.82, 0.78, 0.72, a))


func _spawn_drawer_dust_puff() -> void:
	_drawer_dust.clear()
	for i in range(12):
		var ang := randf_range(-0.4, PI + 0.4)
		_drawer_dust.append({
			"pos": Vector2(randf_range(-12.0, 12.0), -26.0 + randf_range(-2.0, 4.0)),
			"vel": Vector2(cos(ang) * randf_range(8.0, 22.0), randf_range(-8.0, 12.0)),
			"size": randf_range(1.2, 2.8),
			"life": randf_range(0.45, 0.85),
			"max_life": 0.85,
		})


func _update_drawer_dust(dt: float) -> void:
	if _drawer_dust.is_empty():
		return
	for i in range(_drawer_dust.size() - 1, -1, -1):
		var d := _drawer_dust[i]
		d["life"] = float(d["life"]) - dt
		if float(d["life"]) <= 0.0:
			_drawer_dust.remove_at(i)
		else:
			d["pos"] = (d["pos"] as Vector2) + (d["vel"] as Vector2) * dt
			d["vel"] = (d["vel"] as Vector2) * (1.0 - minf(1.0, dt * 3.0))
	if _drawer_dust_node != null:
		_drawer_dust_node.queue_redraw()


func _make_radial_light_tex(tex_size: int = 96) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var half := float(tex_size) * 0.5
	for y in range(tex_size):
		for x in range(tex_size):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = pow(a, 1.8)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _update_hanging_dreamcatcher_sway(dt: float) -> void:
	if _hanging_dc_root == null or not _hanging_dc_root.visible:
		return
	# ~2 deg gentle pendulum, lower feathers/tassels slightly out of phase
	var hoop_ang := deg_to_rad(2.1) * sin(_sway_time * 1.45)
	_hanging_dc_root.rotation = hoop_ang
	if _hanging_tassels_spr != null:
		_hanging_tassels_spr.rotation = deg_to_rad(1.4) * sin(_sway_time * 1.45 - 0.85)
	if _hanging_glow != null:
		_hanging_glow.energy = 0.36 + 0.14 * (0.5 + 0.5 * sin(_sway_time * 2.2))

	# Gentle falling sparkles from web
	if _hanging_sparkles.size() < 4 and randf() < dt * 1.8:
		_hanging_sparkles.append({
			"pos": Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 10.0)),
			"vy": randf_range(7.0, 13.0),
			"vx": randf_range(-3.0, 3.0),
			"life": 1.35,
			"max_life": 1.35,
		})
	for i in range(_hanging_sparkles.size() - 1, -1, -1):
		var sp := _hanging_sparkles[i]
		sp["life"] = float(sp["life"]) - dt
		if float(sp["life"]) <= 0.0:
			_hanging_sparkles.remove_at(i)
		else:
			sp["pos"] = (sp["pos"] as Vector2) + Vector2(float(sp["vx"]), float(sp["vy"])) * dt
	if _hanging_sparkle_node != null:
		_hanging_sparkle_node.queue_redraw()


func _draw_hanging_sparkles() -> void:
	if _hanging_sparkle_node == null:
		return
	for sp in _hanging_sparkles:
		var a := clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var p: Vector2 = sp["pos"]
		_hanging_sparkle_node.draw_rect(Rect2(p.x - 1.0, p.y - 1.0, 2.0, 2.0), Color(1.0, 0.92, 0.62, a * 0.85))


func _hang_dreamcatcher() -> void:
	var gs := _get_game_state()
	if gs == null or _hang_animating or _modal_open or bool(gs.dreamcatcher_hung):
		return
	if String(gs.held_item) != "dreamcatcher_restored":
		if gs.has_item("dreamcatcher_restored"):
			gs.say("Girl", "I should hold the dreamcatcher first.")
		else:
			gs.say("Girl", "There's a nail here. I wonder what hung on it.")
		return

	_hang_animating = true
	set_modal_open(true)
	gs.dreamcatcher_hung = true
	gs.remove_item("dreamcatcher_restored")

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayNamedSFX"):
		am.PlayNamedSFX("item_hang", "world")

	# Fly dreamcatcher from player's hands to the wall hook, drop onto nail with bounce
	var fly := Sprite2D.new()
	fly.texture = _dreamcatcher_full_tex
	fly.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var target_h := 56.0
	var sc := target_h / maxf(1.0, float(_dreamcatcher_full_tex.get_height()))
	fly.scale = Vector2(sc * 0.72, sc * 0.72)
	var hand_local := room_world.to_local(player.global_position + Vector2(0.0, -22.0)) if (player != null and room_world != null) else (DREAMCATCHER_NAIL_LOCAL + Vector2(0.0, 42.0))
	fly.position = hand_local
	fly.z_as_relative = false
	fly.z_index = 260
	room_world.add_child(fly)

	var target_center := DREAMCATCHER_NAIL_LOCAL + Vector2(0.0, target_h * 0.5)
	var tw := create_tween()
	tw.tween_property(fly, "position", target_center + Vector2(0.0, -5.0), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(fly, "scale", Vector2(sc, sc), 0.36)
	tw.tween_property(fly, "position", target_center + Vector2(0.0, 4.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(fly, "position", target_center, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(fly):
			fly.queue_free()
		if _hanging_dc_root != null:
			_hanging_dc_root.visible = true
		var am_chime := get_node_or_null("/root/AudioManager")
		if am_chime != null and am_chime.has_method("PlayNamedSFX"):
			am_chime.PlayNamedSFX("dreamcatcher_chime", "world")
	)
	tw.tween_interval(1.0)
	tw.tween_callback(_begin_drawer_auto_open)


func _begin_drawer_auto_open() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayNamedSFX"):
		am.PlayNamedSFX("drawer_unlock", "world")
		am.PlayNamedSFX("drawer_slide", "world")
	_spawn_drawer_dust_puff()

	# Room lights dim by ~15% for 0.5 s and recover cleanly
	set_hide_seek_room_light(0.85, true)
	var light_tw := create_tween()
	light_tw.tween_interval(0.32)
	light_tw.tween_method(func(e: float) -> void:
		set_hide_seek_room_light(e, true)
	, 0.85, 1.0, 0.22)
	light_tw.tween_callback(func() -> void:
		set_hide_seek_room_light(1.0, false)
	)

	var slide_tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slide_tw.tween_method(func(val: float) -> void:
		_drawer_slide_offset = val
		if _drawer_tray != null:
			_drawer_tray.queue_redraw()
	, 0.0, 9.0, 0.4)
	slide_tw.finished.connect(func() -> void:
		_hang_animating = false
		set_modal_open(false)
		var gs := _get_game_state()
		if am != null and am.has_method("PlayNamedSFX") and (gs == null or not bool(gs.golden_key_collected)):
			am.PlayNamedSFX("key_shine", "world", -3.0)
		if gs != null:
			gs.set_objective("Search the drawer.")
			gs.say("Girl", "A drawer just opened by itself...")
	)


func _interact_with_drawer() -> void:
	var gs := _get_game_state()
	if gs == null or _modal_open or _hang_animating:
		return
	if not bool(gs.dreamcatcher_hung):
		gs.say("Girl", "It won't budge.")
		return
	if _drawer_panel == null:
		return
	_play_sfx("ui", "interact")
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayNamedSFX"):
		am.PlayNamedSFX("drawer_slide", "world", -1.5)
	set_modal_open(true)
	_drawer_panel.open_drawer(not bool(gs.golden_key_collected))


func _on_drawer_key_claimed(from_screen_pos: Vector2) -> void:
	var key_tex := Player._load_tex("res://assets/items/golden_key.png")
	if key_tex == null:
		key_tex = Player._create_placeholder_tex(32, 36, Color("#e8c15a"))
	play_fly_to_inventory(from_screen_pos, key_tex, Vector2(2.0, 2.0), _on_golden_key_landed, Vector2(0.75, 0.75))


func _on_golden_key_landed() -> void:
	var gs := _get_game_state()
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("PlayNamedSFX"):
			am.PlayNamedSFX("inventory_add", "ui")
			am.PlayNamedSFX("key_clang", "world")
			am.PlayNamedSFX("key_shine", "world", -2.0)
		if am.has_method("PlayNamedSFXFadeOut"):
			am.PlayNamedSFXFadeOut("evil_laugh", "story", 1.25, 0.0)

	if gs != null:
		gs.add_item("golden_key")
		gs.set_held_item("golden_key")
		gs.drawer_opened = true
		gs.golden_key_collected = true
		gs.set_story_step(maxi(11, int(gs.story_step)))
		gs.set_objective("Get to the front door!")
		gs.say("Girl", "The key... I have to get out of here.")

	if _drawer_panel != null:
		_drawer_panel.close_zoom_out()

	trigger_camera_shake(0.4, 5.0)
	_key_flicker_timer = 1.0
	_key_flicker_step = 0.0

	var hs := HideAndSeekController.get_or_create(get_tree())
	if hs != null and hs.has_method("_show_caption"):
		hs.call("_show_caption", "[A distorted laugh echoes through the house]", 2.4, true)

	if gs != null:
		gs.chase_ready.emit()


func _on_drawer_panel_closed() -> void:
	if not _hang_animating:
		set_modal_open(false)


func _update_key_reaction_flicker(dt: float) -> void:
	if _key_flicker_timer <= 0.0:
		return
	_key_flicker_timer -= dt
	if _key_flicker_timer <= 0.0:
		set_hide_seek_room_light(1.0, false)
		return
	_key_flicker_step -= dt
	if _key_flicker_step <= 0.0:
		_key_flicker_step = randf_range(0.05, 0.13)
		var energy := randf_range(0.28, 0.65) if randf() < 0.5 else randf_range(0.85, 1.0)
		set_hide_seek_room_light(energy, true)


func setup_chase_room_props() -> void:
	if _chase_setup_done or room_world == null:
		return
	_chase_setup_done = true
	var flk := get_node_or_null("/root/FlickerManager")
	if flk != null and flk.has_method("register_flickerable"):
		if _hanging_glow != null:
			flk.call("register_flickerable", _hanging_glow, {"kind": "light", "room": "bedroom"})
		if _lamp_sprite != null:
			flk.call("register_flickerable", _lamp_sprite, {"kind": "lamp", "room": "bedroom"})
		if _notice_board_sprite != null:
			flk.call("register_flickerable", _notice_board_sprite, {"kind": "twitch", "room": "bedroom"})
		if _crash_mess_node != null:
			flk.call("register_flickerable", _crash_mess_node, {"kind": "twitch", "room": "bedroom", "delay_beat": true})

	# Window delayed emergency flicker overlay
	var win_fx := Node2D.new()
	win_fx.name = "BedroomWindowFlicker"
	win_fx.position = Vector2(560.0, 72.0)
	win_fx.z_index = 2
	win_fx.draw.connect(func() -> void:
		win_fx.draw_rect(Rect2(-26.0, -34.0, 52.0, 68.0), Color(0.95, 0.25, 0.25, 0.22))
	)
	room_world.add_child(win_fx)
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", win_fx, {"kind": "light", "room": "bedroom", "delay_beat": true})

	# Warm exit glow on Bedroom doorway so it stays readable during blackouts
	spawn_exit_glow_marker(DOOR_POS + Vector2(0.0, -32.0), Vector2(48.0, 62.0), Color(1.0, 0.72, 0.34, 0.24))

	# Closed chase door leaf + twitching brass handle (opens on E in 0.3s)
	_chase_door_leaf = Node2D.new()
	_chase_door_leaf.name = "ChaseBedroomDoorLeaf"
	_chase_door_leaf.position = Vector2(50.0, 142.0)
	_chase_door_leaf.z_as_relative = false
	_chase_door_leaf.z_index = 148
	_chase_door_leaf.draw.connect(func() -> void:
		var w := lerpf(48.0, 10.0, _chase_door_open_pct)
		_chase_door_leaf.draw_rect(Rect2(0.0, -86.0, w, 86.0), Color(0.32, 0.19, 0.12, 0.94))
		_chase_door_leaf.draw_rect(Rect2(0.0, -86.0, w, 86.0), Color(0.95, 0.32, 0.24, 0.72), false, 1.5)
	)
	room_world.add_child(_chase_door_leaf)

	_chase_door_handle = Node2D.new()
	_chase_door_handle.name = "ChaseBedroomDoorHandle"
	_chase_door_handle.position = Vector2(90.0, 106.0)
	_chase_door_handle.z_as_relative = false
	_chase_door_handle.z_index = 149
	_chase_door_handle.draw.connect(func() -> void:
		_chase_door_handle.draw_rect(Rect2(-2.0, -2.0, 5.0, 3.0), Color("#dfb664"))
	)
	room_world.add_child(_chase_door_handle)
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", _chase_door_handle, {"kind": "twitch", "room": "bedroom"})

	# Fixed deterministic chase obstacles cleanly framing BEDROOM_ROUTE
	var tex_dresser := Player._load_tex("res://assets/bedroom/dresser.png")
	var tex_chair := Player._load_tex("res://assets/living/stool.png")
	var tex_box := Player._load_tex("res://assets/attic/box_open.png")
	spawn_chase_obstacle(Vector2(222.0, 246.0), tex_dresser, Vector2(38.0, 22.0), false, -18.0, Color("#7b563c"), Vector2(40.0, 30.0))
	spawn_chase_obstacle(Vector2(148.0, 286.0), tex_chair, Vector2(28.0, 14.0), true, 90.0, Color("#8a5c3c"), Vector2(26.0, 18.0))
	spawn_chase_obstacle(Vector2(114.0, 224.0), tex_box, Vector2(26.0, 14.0), true, -24.0, Color("#8c6848"), Vector2(26.0, 18.0))


func animate_chase_bedroom_door() -> void:
	if _chase_door_leaf == null:
		return
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(p: float) -> void:
		_chase_door_open_pct = p
		if _chase_door_leaf != null:
			_chase_door_leaf.queue_redraw()
		if _chase_door_handle != null:
			_chase_door_handle.visible = p < 0.35
	, 0.0, 1.0, 0.30)


func _close_suitcase_modal() -> void:
	set_modal_open(false)
	if _suitcase_modal != null and is_instance_valid(_suitcase_modal):
		_suitcase_modal.queue_free()
	_suitcase_modal = null


func _draw_bedroom_ladder(canvas: Node2D) -> void:
	var lx := 480.0
	var top_y := 32.0
	var bot_y := 146.0
	canvas.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#15101c"))
	canvas.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#6b4a32"), false, 2.0)
	canvas.draw_rect(Rect2(lx, top_y, 3.0, bot_y - top_y), Color("#8f643e"))
	canvas.draw_rect(Rect2(lx + 21.0, top_y, 3.0, bot_y - top_y), Color("#8f643e"))
	var ry := top_y + 10.0
	while ry < bot_y - 4.0:
		canvas.draw_rect(Rect2(lx + 3.0, ry, 18.0, 3.0), Color("#b58456"))
		ry += 14.0
