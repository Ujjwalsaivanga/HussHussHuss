extends RoomBase

const LEFT_DOOR_POS := Vector2(68.0, 156.0)
const SINK_SPRITE_POS := Vector2(478.0, 125.0)
const SINK_INTERACT_POS := Vector2(478.0, 198.0)
const FRIDGE_NOTE_POS := Vector2(168.0, 143.0)
const CLOTH_POS := Vector2(414.0, 123.0)
const CLOTH_INTERACT_POS := Vector2(414.0, 206.0)
const BACK_DOOR_POS := Vector2(576.0, 148.0)
const INTERACT_RADIUS := 64.0
const PAPER_POS := CLOTH_POS
const WET_NOTE_POS := Vector2(478.0, 158.0)
const PUDDLE_POS := Vector2(478.0, 190.0)
const HIDE_SPOT_POS := Vector2(92.0, 178.0)
const HIDE_SPOT_RADIUS := 42.0

var _tex := {}
var _sink_sprite: Sprite2D
var _fridge_sprite: Sprite2D
var _cloth_sprite: Sprite2D
var _paper_sprite: Sprite2D
var _wet_note_sprite: Sprite2D
var _water_fx: Node2D
var _puddle_fx: Node2D
var _chit_glow_fx: Node2D
var _sink_outline: ShaderMaterial
var _fridge_outline: ShaderMaterial
var _cloth_outline: ShaderMaterial
var _task_panel: KitchenTaskPanel
var _sink_modal: MiniatureTaskModal
var _sink_won_pending: bool = false
var _sink_sfx_timer: float = 0.08
var _leak_time: float = 0.0
var _hide_spot_area: Area2D
var _hide_spot_fx: Node2D
var _door_shut_flash: float = 0.0
var _puddle_alpha: float = 0.56
var _puddle_scale: float = 1.0
var _puddle_dry_time: float = 0.0
var _sink_fixed_pending: bool = false
var _pending_dialogue: String = ""
var _pending_speaker: String = "Girl"
var _water_gush_playing: bool = false
var _chase_setup_done: bool = false
var _chase_back_door_node: Node2D
var _chase_key_turn_node: Node2D
var _chase_escape_light_node: Node2D
var _chase_unlock_pct: float = 0.0
var _chase_lock_broken: bool = false


func _ready() -> void:
	room_id = "kitchen"
	room_title = "Kitchen"
	default_spawn = Vector2(74.0, 174.0)
	default_facing = Vector2.RIGHT

	_exits = [
		{
			"pos": LEFT_DOOR_POS,
			"radius": 38.0,
			"label": "E - Return to Living Room",
			"target_room": "living",
			"target_tag": "from_kitchen",
			"spawn_tag": "from_living",
			"spawn_pos": default_spawn,
		}
	]

	for key in ["top_trim", "wall", "baseboard", "floor", "clock", "shelves", "upper_cabinets", "knives", "utensils", "rug"]:
		var path := "res://assets/kitchen/" + String(key) + ".png"
		var texture := Player._load_tex(path)
		if texture == null:
			_missing_assets.append(path)
		_tex[key] = texture

	_setup_room_common()
	_setup_kitchen_tasks()
	var gs_ready := _get_game_state()
	if gs_ready != null:
		if String(gs_ready.spawn_tag) == "at_sink":
			gs_ready.spawn_tag = ""
			_jump_to_kitchen_sink()
		elif String(gs_ready.spawn_tag) == "at_cloth":
			gs_ready.spawn_tag = ""
			_jump_to_kitchen_cloth()
	if player != null:
		player.set_darkness_light_enabled(false)
	if _backdrop != null:
		_backdrop.queue_redraw()


func _jump_to_kitchen_sink() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(SINK_INTERACT_POS))
		player.set_facing(Vector2.UP)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(-28.0, 6.0))
		cat.reset_trail()
	_update_y_sort()


func _jump_to_kitchen_cloth() -> void:
	if player != null and room_world != null:
		player.global_position = _clamp_to_walkable(room_world.to_global(CLOTH_INTERACT_POS))
		player.set_facing(Vector2.UP)
	if cat != null and player != null:
		cat.global_position = _clamp_to_walkable(player.global_position + Vector2(-28.0, 6.0))
		cat.reset_trail()
	_update_y_sort()


func _ensure_music_started() -> void:
	pass


func _setup_kitchen_tasks() -> void:
	var fridge_body := room_world.get_node_or_null("Prop_fridge")
	if fridge_body != null:
		_fridge_sprite = fridge_body.get_node_or_null("Sprite2D") as Sprite2D
	if _fridge_sprite != null:
		_fridge_outline = _make_outline_mat()
		_fridge_sprite.material = _fridge_outline
		_fridge_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_sink_sprite = Sprite2D.new()
	_sink_sprite.name = "LeakingSink"
	_sink_sprite.texture = Player._load_tex("res://assets/kitchen/sink_active.png")
	if _sink_sprite.texture == null:
		var sink_path := "res://assets/kitchen/sink_active.png"
		_missing_assets.append(sink_path)
		_sink_sprite.texture = Player._create_placeholder_tex(55, 40, Color("#439db5"))
	_sink_sprite.position = SINK_SPRITE_POS
	_sink_sprite.z_as_relative = false
	_sink_sprite.z_index = 177
	_sink_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sink_outline = _make_outline_mat()
	_sink_sprite.material = _sink_outline
	room_world.add_child(_sink_sprite)

	_cloth_sprite = Sprite2D.new()
	_cloth_sprite.name = "KitchenCloth"
	var loaded_cloth := Player._load_tex("res://assets/kitchen/cloth.png")
	if loaded_cloth == null:
		var cloth_path := "res://assets/kitchen/cloth.png"
		_missing_assets.append(cloth_path)
		_cloth_sprite.texture = Player._create_placeholder_tex(32, 20, Color("#79a99a"))
	else:
		_cloth_sprite.texture = loaded_cloth
		if loaded_cloth.get_width() >= 60 and loaded_cloth.get_height() >= 24:
			_cloth_sprite.region_enabled = true
			_cloth_sprite.region_rect = Rect2(0.0, 0.0, float(loaded_cloth.get_width()), 18.0)
	_cloth_sprite.position = CLOTH_POS
	_cloth_sprite.scale = Vector2(0.82, 0.72)
	_cloth_sprite.rotation = 0.0
	_cloth_sprite.z_as_relative = false
	_cloth_sprite.z_index = 178
	_cloth_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cloth_outline = _make_outline_mat()
	_cloth_sprite.material = _cloth_outline
	room_world.add_child(_cloth_sprite)

	_paper_sprite = Sprite2D.new()
	_paper_sprite.name = "RevealedCodePaper"
	_paper_sprite.texture = Player._load_tex("res://assets/attic/chit_glow.png")
	if _paper_sprite.texture == null:
		_paper_sprite.texture = Player._load_tex("res://assets/attic/chit.png")
	if _paper_sprite.texture == null:
		_missing_assets.append("res://assets/attic/chit_glow.png")
		_paper_sprite.texture = Player._create_placeholder_tex(48, 44, Color("#b9c9de"))
	_paper_sprite.position = PAPER_POS
	_paper_sprite.scale = Vector2(0.32, 0.32)
	_paper_sprite.modulate = Color("#e8f2ff")
	_paper_sprite.z_as_relative = false
	_paper_sprite.z_index = 178
	_paper_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper_sprite.material = _make_outline_mat()
	_paper_sprite.visible = false
	room_world.add_child(_paper_sprite)

	_wet_note_sprite = Sprite2D.new()
	_wet_note_sprite.name = "SinkWetNote"
	_wet_note_sprite.texture = Player._load_tex("res://assets/attic/chit.png")
	if _wet_note_sprite.texture == null:
		_wet_note_sprite.texture = Player._create_placeholder_tex(48, 44, Color("#b9d8ee"))
	_wet_note_sprite.position = WET_NOTE_POS
	_wet_note_sprite.scale = Vector2(0.32, 0.32)
	_wet_note_sprite.modulate = Color("#c8ecff")
	_wet_note_sprite.z_as_relative = false
	_wet_note_sprite.z_index = 178
	_wet_note_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wet_note_sprite.material = _make_outline_mat()
	_wet_note_sprite.visible = false
	room_world.add_child(_wet_note_sprite)

	_chit_glow_fx = Node2D.new()
	_chit_glow_fx.name = "ChitGlowEffects"
	_chit_glow_fx.z_as_relative = false
	_chit_glow_fx.z_index = 177
	_chit_glow_fx.draw.connect(_draw_chit_glow_effects)
	room_world.add_child(_chit_glow_fx)

	_puddle_fx = Node2D.new()
	_puddle_fx.name = "SinkPuddleEffects"
	_puddle_fx.z_as_relative = false
	_puddle_fx.z_index = 5
	_puddle_fx.draw.connect(_draw_puddle_effects)
	room_world.add_child(_puddle_fx)

	_water_fx = Node2D.new()
	_water_fx.name = "SinkWaterEffects"
	_water_fx.z_as_relative = false
	_water_fx.z_index = 178
	_water_fx.draw.connect(_draw_water_effects)
	room_world.add_child(_water_fx)

	_hide_spot_area = Area2D.new()
	_hide_spot_area.name = "HideSpot"
	_hide_spot_area.position = HIDE_SPOT_POS
	_hide_spot_area.collision_layer = 2
	_hide_spot_area.collision_mask = 1
	var hshape := CircleShape2D.new()
	hshape.radius = HIDE_SPOT_RADIUS
	var hcol := CollisionShape2D.new()
	hcol.shape = hshape
	_hide_spot_area.add_child(hcol)
	room_world.add_child(_hide_spot_area)

	_hide_spot_fx = Node2D.new()
	_hide_spot_fx.name = "HideSpotFX"
	_hide_spot_fx.z_as_relative = false
	_hide_spot_fx.z_index = 4
	_hide_spot_fx.draw.connect(_draw_hide_spot_fx)
	room_world.add_child(_hide_spot_fx)

	_task_panel = KitchenTaskPanel.new()
	_task_panel.name = "KitchenTaskPanel"
	add_child(_task_panel)
	_task_panel.task_completed.connect(_on_sink_task_completed)
	_task_panel.panel_closed.connect(_on_task_panel_closed)
	_task_panel.note_read.connect(_on_fridge_note_read)
	_task_panel.cloth_pulled.connect(_on_cloth_pulled)
	_task_panel.code_paper_picked_up.connect(_on_code_paper_picked_up)
	_task_panel.leak_feedback_changed.connect(_on_leak_feedback_changed)

	var gs := _get_game_state()
	if gs != null:
		var in_hide_seek := bool(gs.hide_seek_active)
		if bool(gs.sink_fixed):
			_puddle_dry_time = 3.0
			_puddle_alpha = 0.0
			if not in_hide_seek and not bool(gs.hide_seek_done):
				if not bool(gs.board_solved) and not bool(gs.dreamcatcher_collected):
					gs.set_objective("Find the picture wall in the bedroom.")
				elif bool(gs.dreamcatcher_collected) and not bool(gs.code_paper_found):
					gs.set_objective("Something is missing from the dreamcatcher. Follow the riddle.")
					if not bool(gs.cloth_pulled) and not in_hide_seek:
						call_deferred("_show_dialogue", "Dreamcatcher Riddle", String(gs.get("DREAMCATCHER_CLOTH_RIDDLE_TEXT")))
				elif bool(gs.code_paper_found):
					gs.set_objective("Open the suitcase in the bedroom.")
		elif int(gs.story_step) >= 4 and not in_hide_seek and not bool(gs.hide_seek_done):
			gs.set_objective("Check the kitchen. Something is leaking.")
		if bool(gs.cloth_pulled):
			_cloth_sprite.visible = false
			_paper_sprite.visible = not bool(gs.code_paper_found)
		if _wet_note_sprite != null:
			_wet_note_sprite.visible = _is_wet_note_available()
		if not _is_sink_fixed() and not in_hide_seek and ResourceLoader.exists("res://assets/audio/sfx/world/sink_leak.wav"):
			_play_sfx("world", "sink_leak")


func _process(delta: float) -> void:
	super._process(delta)
	var dt := minf(delta, 0.05)
	var gs_proc := _get_game_state()
	var hide_active := gs_proc != null and bool(gs_proc.hide_seek_active)
	if not _is_sink_fixed():
		_leak_time += dt
		_puddle_scale = clampf(0.76 + _leak_time * 0.008, 0.76, 1.0)
		if not _modal_open and not hide_active:
			_sink_sfx_timer -= dt
			if _sink_sfx_timer <= 0.0:
				_sink_sfx_timer = 1.95
				if ResourceLoader.exists("res://assets/audio/sfx/world/sink_leak.wav"):
					_play_sfx("world", "sink_leak")
	elif _puddle_dry_time < 3.0:
		_puddle_dry_time += dt
		var dry_ratio := clampf(_puddle_dry_time / 3.0, 0.0, 1.0)
		_puddle_alpha = 0.56 * (1.0 - dry_ratio)
		_puddle_scale = lerpf(1.0, 0.86, dry_ratio)
	if _puddle_fx != null:
		_puddle_fx.queue_redraw()
	if _water_fx != null:
		_water_fx.queue_redraw()
	if _chit_glow_fx != null:
		_chit_glow_fx.queue_redraw()

	# Keep tablecloth seated naturally flat on counter; pulse revealed code chit only
	var t := Time.get_ticks_msec() * 0.001
	if _cloth_sprite != null and _cloth_sprite.visible:
		_cloth_sprite.rotation = 0.0
		_cloth_sprite.position = CLOTH_POS
	if _paper_sprite != null and _paper_sprite.visible:
		var pulse := 0.32 + 0.03 * sin(t * 5.0)
		_paper_sprite.scale = Vector2(pulse, pulse)
		_paper_sprite.position.y = PAPER_POS.y - 2.0 + sin(t * 4.0) * 1.5
	if _wet_note_sprite != null and _wet_note_sprite.visible:
		var wpulse := 0.32 + 0.025 * sin(t * 4.5)
		_wet_note_sprite.scale = Vector2(wpulse, wpulse)
		_wet_note_sprite.position.y = WET_NOTE_POS.y + sin(t * 3.5) * 1.2

	if player != null and not _modal_open:
		var has_dialogue := _dialogue_panel != null and _dialogue_panel.visible
		var near_sink := not _is_sink_fixed() and _is_near(SINK_INTERACT_POS)
		var near_wet_note := _is_wet_note_available() and _is_near(SINK_INTERACT_POS)
		var near_fridge := _is_near(FRIDGE_NOTE_POS)
		var near_cloth := _can_use_cloth() and _is_near(CLOTH_INTERACT_POS)
		var near_paper := _is_revealed_paper_available() and _is_near(CLOTH_INTERACT_POS)
		if _sink_outline != null:
			_sink_outline.set_shader_parameter("outline_alpha", 1.0 if near_sink and not has_dialogue else 0.0)
		if _wet_note_sprite != null and _wet_note_sprite.material is ShaderMaterial:
			(_wet_note_sprite.material as ShaderMaterial).set_shader_parameter("outline_alpha", 1.0 if near_wet_note and not has_dialogue else 0.0)
		if _fridge_outline != null:
			_fridge_outline.set_shader_parameter("outline_alpha", 1.0 if near_fridge and not has_dialogue else 0.0)
		if _cloth_outline != null:
			_cloth_outline.set_shader_parameter("outline_alpha", 1.0 if near_cloth and not has_dialogue else 0.0)
		if _paper_sprite != null and _paper_sprite.material is ShaderMaterial:
			(_paper_sprite.material as ShaderMaterial).set_shader_parameter("outline_alpha", 1.0 if near_paper and not has_dialogue else 0.0)

	if _door_shut_flash > 0.0:
		_door_shut_flash = maxf(0.0, _door_shut_flash - dt)
	if _hide_spot_fx != null:
		_hide_spot_fx.queue_redraw()

	var gs_hs := _get_game_state()
	if gs_hs != null and bool(gs_hs.hide_seek_active) and int(gs_hs.hide_seek_phase) == 2 and player != null:
		var hs := HideAndSeekController.get_or_create(get_tree())
		if hs != null:
			var spot_world := room_world.to_global(HIDE_SPOT_POS) if room_world != null else HIDE_SPOT_POS
			var in_spot := (_hide_spot_area != null and _hide_spot_area.overlaps_body(player)) or player.global_position.distance_to(spot_world) <= HIDE_SPOT_RADIUS
			var move_in := player._read_move_input()
			var is_moving := move_in.length_squared() > 0.01 or player.velocity.length() > 4.0
			hs.update_kitchen_hide_state(in_spot, is_moving, self, dt)


func on_hide_seek_door_shut() -> void:
	_door_shut_flash = 1.6
	if _hide_spot_fx != null:
		_hide_spot_fx.queue_redraw()


func _draw_hide_spot_fx() -> void:
	if _hide_spot_fx == null:
		return
	var gs := _get_game_state()
	if _door_shut_flash > 0.0:
		var a := clampf(_door_shut_flash / 1.6, 0.0, 1.0)
		_hide_spot_fx.draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#4a3123", 0.85 * a))
		_hide_spot_fx.draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#c2965c", a), false, 2.0)
	if gs != null and bool(gs.hide_seek_active) and int(gs.hide_seek_phase) == 2:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		_hide_spot_fx.draw_circle(HIDE_SPOT_POS, HIDE_SPOT_RADIUS * 0.72, Color(0.18, 0.14, 0.28, 0.25 + 0.12 * pulse))
		_hide_spot_fx.draw_arc(HIDE_SPOT_POS, HIDE_SPOT_RADIUS * 0.72, 0.0, TAU, 28, Color(0.95, 0.85, 0.55, 0.55 + 0.35 * pulse), 1.6)


func _exit_tree() -> void:
	_stop_loop_sfx("world", "sink_drip")
	_stop_loop_sfx("world", "water_gush")


func _draw_chit_glow_effects() -> void:
	if _chit_glow_fx == null:
		return
	var gs := _get_game_state()
	if gs != null and bool(gs.code_paper_found):
		return
	var t := Time.get_ticks_msec() * 0.001
	var pulse := 0.55 + 0.45 * sin(t * 4.2)
	var center := CLOTH_POS + Vector2(0.0, 2.0)
	_chit_glow_fx.draw_circle(center, 18.0 + 4.0 * pulse, Color(0.55, 0.88, 1.0, 0.16 * pulse))
	_chit_glow_fx.draw_circle(center, 10.0 + 2.5 * pulse, Color(1.0, 0.92, 0.55, 0.24 * pulse))
	for i in range(4):
		var phase := fposmod(t * 0.9 + float(i) * 0.25, 1.0)
		var mx := center.x + sin(t * 2.4 + float(i) * 1.7) * 10.0
		var my := center.y + 4.0 - phase * 18.0
		_chit_glow_fx.draw_circle(Vector2(mx, my), 1.4, Color(0.82, 0.96, 1.0, (1.0 - phase) * 0.8))


func _draw_puddle_effects() -> void:
	if _puddle_fx == null or _puddle_alpha <= 0.01:
		return
	var puddle_points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		puddle_points.append(PUDDLE_POS + Vector2(cos(angle) * 26.0 * _puddle_scale, sin(angle) * 7.0 * _puddle_scale))
	var puddle := Color(0.23, 0.65, 0.85, _puddle_alpha)
	_puddle_fx.draw_colored_polygon(puddle_points, puddle)
	_puddle_fx.draw_arc(PUDDLE_POS, 16.0 * _puddle_scale, PI, TAU, 24, Color(0.72, 0.91, 0.98, _puddle_alpha * 0.7), 1.0)


func _draw_water_effects() -> void:
	if _water_fx == null or _is_sink_fixed():
		return
	var wave := sin(_leak_time * 7.0)
	var drip_y := 146.0 + fposmod(_leak_time * 28.0, 28.0)
	_water_fx.draw_line(Vector2(478.0, 141.0), Vector2(478.0 + wave * 1.5, drip_y), Color(0.35, 0.78, 0.98, 0.85), 2.0)
	_water_fx.draw_circle(Vector2(478.0 + wave * 1.5, drip_y + 2.0), 2.0, Color(0.56, 0.87, 1.0, 0.92))
	_water_fx.draw_circle(Vector2(467.0, 184.0), 1.5, Color(0.67, 0.91, 1.0, 0.6))
	_water_fx.draw_circle(Vector2(489.0, 187.0), 1.5, Color(0.67, 0.91, 1.0, 0.6))


func _is_sink_fixed() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.sink_fixed)


func _can_use_cloth() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.sink_fixed) and bool(gs.dreamcatcher_collected) and not bool(gs.cloth_pulled)


func _is_revealed_paper_available() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.cloth_pulled) and not bool(gs.code_paper_found)


func _is_wet_note_available() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.sink_fixed) and not bool(gs.wet_note_found)


func _is_near(local_pos: Vector2) -> bool:
	if player == null or room_world == null:
		return false
	return player.global_position.distance_to(room_world.to_global(local_pos)) <= INTERACT_RADIUS


func _get_room_interactable() -> Dictionary:
	if _modal_open or player == null:
		return {}
	var gs_ch := _get_game_state()
	if gs_ch != null and bool(gs_ch.get("chase_active")) and not bool(gs_ch.get("chase_done")) and FinalChaseController.ESCAPE_DOOR == "kitchen_back":
		if not _chase_lock_broken and player.global_position.distance_to(room_world.to_global(BACK_DOOR_POS)) <= 52.0:
			return {"type": "chase_back_door", "label": "E - Unlock"}
		return {}
	if gs_ch != null and bool(gs_ch.get("chase_done")):
		return {}
	if not _is_sink_fixed() and _is_near(SINK_INTERACT_POS):
		return {"type": "sink", "label": "E: inspect the leaking sink"}
	if _is_wet_note_available() and _is_near(SINK_INTERACT_POS):
		return {"type": "wet_note", "label": "E: pick up the wet note"}
	if _is_near(FRIDGE_NOTE_POS):
		return {"type": "fridge_note", "label": "E: read the H2O note"}
	if _is_revealed_paper_available() and _is_near(CLOTH_INTERACT_POS):
		return {"type": "code_paper", "label": "E: read the revealed paper"}
	if _can_use_cloth() and _is_near(CLOTH_INTERACT_POS):
		return {"type": "cloth", "label": "E: pull the cloth"}
	return {}


func _on_room_interact(data: Dictionary) -> void:
	match String(data.get("type", "")):
		"chase_back_door":
			var fc := get_node_or_null("/root/FinalChaseController") as FinalChaseController
			if fc != null:
				fc.begin_escape_door_unlock(self)
		"sink":
			_open_sink_panel()
		"wet_note":
			_collect_wet_note()
		"fridge_note":
			_open_note_panel()
		"cloth":
			_open_cloth_panel()
		"code_paper":
			_open_revealed_paper()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_6:
		_skip_sink_puzzle()
		get_viewport().set_input_as_handled()


func _skip_sink_puzzle() -> void:
	if _is_sink_fixed():
		return
	if _sink_modal != null and is_instance_valid(_sink_modal) and _sink_modal.puzzle != null:
		_sink_modal.puzzle.call("_finish_current_stage", MiniaturePuzzle.Stage.POUR, MiniaturePuzzle.Stage.SEESAW)
		return
	_on_sink_puzzle_completed()
	_on_sink_task_completed()
	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_sink_fixed"):
		sa.on_sink_fixed()
	if _sink_fixed_pending:
		_sink_fixed_pending = false
		var gs := _get_game_state()
		if gs != null:
			gs.say("Wet Note Riddle", String(gs.get("WET_NOTE_TEXT")))
			call_deferred("_open_item_inspect_modal", "wet_note")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E and not _modal_open:
		if _get_room_interactable().is_empty() and not _is_sink_fixed() and _is_near(CLOTH_INTERACT_POS):
			var gs := _get_game_state()
			if gs != null:
				gs.say("Girl", "The sink is too loud to think. I should fix it first.")
			return
	super._unhandled_input(event)


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
	if _modal_open:
		return true
	var gs := _get_game_state()
	var sink_rect := Rect2(SINK_SPRITE_POS - Vector2(30.0, 24.0), Vector2(60.0, 48.0))
	var wet_note_rect := Rect2(WET_NOTE_POS - Vector2(18.0, 16.0), Vector2(36.0, 32.0))
	var note_rect := Rect2(FRIDGE_NOTE_POS - Vector2(18.0, 15.0), Vector2(36.0, 30.0))
	var cloth_rect := Rect2(CLOTH_POS - Vector2(27.0, 11.0), Vector2(54.0, 22.0))
	if wet_note_rect.has_point(room_local_pos) and _is_wet_note_available():
		if _is_near(SINK_INTERACT_POS):
			_collect_wet_note()
		elif gs != null:
			gs.say("Girl", "I should get closer to the sink.")
		return true
	if cloth_rect.has_point(room_local_pos) and _is_revealed_paper_available():
		if _is_near(CLOTH_INTERACT_POS):
			_open_revealed_paper()
		elif gs != null:
			gs.say("Girl", "I should get closer to the counter.")
		return true
	if sink_rect.has_point(room_local_pos) and not _is_sink_fixed():
		if _is_near(SINK_INTERACT_POS):
			_open_sink_panel()
		elif gs != null:
			gs.say("Girl", "I should get closer to the sink.")
		return true
	if note_rect.has_point(room_local_pos):
		if _is_near(FRIDGE_NOTE_POS):
			_open_note_panel()
		elif gs != null:
			gs.say("Girl", "I should get closer to read the note.")
		return true
	if cloth_rect.has_point(room_local_pos):
		if not _is_sink_fixed():
			if _is_near(CLOTH_INTERACT_POS) and gs != null:
				gs.say("Girl", "The sink is too loud to think. I should fix it first.")
			elif gs != null:
				gs.say("Girl", "I should get closer to the counter.")
		elif _can_use_cloth():
			if _is_near(CLOTH_INTERACT_POS):
				_open_cloth_panel()
			elif gs != null:
				gs.say("Girl", "I should get closer to the counter.")
		elif not bool(gs.dreamcatcher_collected):
			if _is_near(CLOTH_INTERACT_POS) and gs != null:
				gs.say("Girl", "Just an oily kitchen cloth. Nothing I need right now.")
			elif gs != null:
				gs.say("Girl", "I should get closer to the counter.")
		return true
	return false


func _on_inventory_item_clicked(game_state: Node) -> bool:
	if _modal_open or _task_panel == null:
		return false
	var item := String(game_state.held_item)
	if item == "code_paper" and bool(game_state.code_paper_found):
		_open_code_paper_panel()
		return true
	if item == "sink_note" or (item.is_empty() and game_state.has_item("sink_note")):
		_open_note_panel()
		return true
	return false


func _open_sink_panel() -> void:
	if _modal_open or _is_sink_fixed():
		return
	if _sink_modal != null and is_instance_valid(_sink_modal):
		return
	_sink_won_pending = false
	_play_sfx("ui", "interact")
	_sink_modal = MiniatureTaskModal.launch(
		self,
		MiniaturePuzzle.Stage.POUR,
		Callable(self, "_on_sink_puzzle_completed"),
		true,
		1.2
	)
	if _sink_modal.lbl_caption != null:
		_sink_modal.lbl_caption.text = "Plug both cracks, strike E to tilt or shoot the gate, and reach the exit to seal the sink!"
	_sink_modal.task_closed.connect(_on_sink_modal_closed)


func _on_sink_puzzle_completed() -> void:
	_sink_won_pending = true
	var gs := _get_game_state()
	if gs != null:
		gs.sink_leak_active = false
		gs.sink_puzzle_solved = true


func _on_sink_modal_closed() -> void:
	_sink_modal = null
	if not _sink_won_pending:
		return
	_sink_won_pending = false
	_on_sink_task_completed()
	_stop_loop_sfx("world", "water_gush")
	_water_gush_playing = false
	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_sink_fixed"):
		sa.on_sink_fixed()
	if _sink_fixed_pending:
		_sink_fixed_pending = false
		var gs := _get_game_state()
		if gs != null:
			gs.say("Wet Note Riddle", String(gs.get("WET_NOTE_TEXT")))
			call_deferred("_open_item_inspect_modal", "wet_note")


func _open_note_panel() -> void:
	if _task_panel == null or _modal_open:
		return
	_play_sfx("ui", "interact")
	set_modal_open(true)
	_task_panel.open_note()


func _open_cloth_panel() -> void:
	if _task_panel == null or _modal_open or not _can_use_cloth():
		return
	_play_sfx("ui", "interact")
	set_modal_open(true)
	_task_panel.open_cloth()


func _open_code_paper_panel() -> void:
	if _task_panel == null or _modal_open:
		return
	_play_sfx("ui", "interact")
	set_modal_open(true)
	_task_panel.open_code_paper()


func _open_revealed_paper() -> void:
	if not _is_revealed_paper_available() or _modal_open or _task_panel == null:
		return
	var screen_pos := _paper_sprite.get_global_transform_with_canvas().origin if _paper_sprite != null else Vector2(320.0, 180.0)
	_play_sfx("ui", "interact")
	set_modal_open(true)
	_task_panel.open_code_paper()
	_on_code_paper_picked_up(screen_pos)


func _on_fridge_note_read() -> void:
	var gs := _get_game_state()
	if gs == null or gs.has_item("sink_note"):
		return
	gs.add_item("sink_note")
	gs.set_held_item("sink_note")
	_pending_dialogue = "A note on the fridge... it sounds like instructions for the sink."
	_pending_speaker = "Girl"


func _on_sink_task_completed() -> void:
	var gs := _get_game_state()
	if gs == null or bool(gs.sink_fixed):
		return
	gs.sink_fixed = true
	gs.set_story_step(maxi(6, int(gs.story_step)))
	gs.set_objective("Pick up the wet note under the sink drain.")
	if _wet_note_sprite != null:
		_wet_note_sprite.visible = true
		_wet_note_sprite.position = SINK_SPRITE_POS + Vector2(0.0, 10.0)
		var pop := create_tween()
		pop.tween_property(_wet_note_sprite, "position", WET_NOTE_POS, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_sink_fixed_pending = true
	_puddle_dry_time = 0.0
	_stop_loop_sfx("world", "sink_drip")
	_stop_loop_sfx("world", "water_gush")
	_water_gush_playing = false


func _collect_wet_note() -> void:
	var gs := _get_game_state()
	if gs == null or not _is_wet_note_available():
		return
	gs.wet_note_found = true
	if _wet_note_sprite != null:
		_wet_note_sprite.visible = false
	var wet_tex := Player._load_tex("res://assets/attic/chit.png")
	if wet_tex == null:
		wet_tex = Player._create_placeholder_tex(48, 44, Color("#b9d8ee"))
	# Display the wet note on screen for 3 seconds before flying it to inventory
	_open_item_inspect_modal("wet_note")
	if get_tree() != null:
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			_finish_wet_note_collection(wet_tex)
		)


func _finish_wet_note_collection(wet_tex: Texture2D) -> void:
	if not is_inside_tree():
		return
	var gs := _get_game_state()
	if gs != null and gs.has_item("wet_note"):
		return
	_close_item_inspect_modal()
	play_fly_to_inventory(Vector2(320.0, 180.0), wet_tex, Vector2(0.8, 0.8), func() -> void:
		var gs_cb := _get_game_state()
		if gs_cb != null:
			gs_cb.add_item("wet_note")
			gs_cb.set_held_item("wet_note")
			if not bool(gs_cb.board_solved):
				gs_cb.set_objective("Find the picture wall in the bedroom.")
			else:
				gs_cb.set_objective("Something is missing from the dreamcatcher. Search the house.")
			gs_cb.say("Girl", "I'll keep this wet note in my bag so I can check it anytime.")
		_play_sfx("ui", "success")
	)


func _on_leak_feedback_changed(correct_count: int) -> void:
	if _task_panel == null or _is_sink_fixed():
		return
	if correct_count >= 3:
		_stop_loop_sfx("world", "water_gush")
		_water_gush_playing = false
		return
	var levels: Array[float] = [-3.0, -8.0, -14.0]
	var target_db: float = levels[clampi(correct_count, 0, levels.size() - 1)]
	if not _water_gush_playing:
		_water_gush_playing = _play_loop_sfx("world", "water_gush", target_db)
	else:
		var audio := get_node_or_null("/root/AudioManager")
		if audio != null and audio.has_method("SetLoopSFXVolume"):
			audio.SetLoopSFXVolume("world", "water_gush", target_db)


func _on_cloth_pulled() -> void:
	var gs := _get_game_state()
	if gs != null:
		gs.cloth_pulled = true
		gs.remove_item("cloth_riddle")
	if _cloth_sprite != null:
		_cloth_sprite.visible = false
	if _paper_sprite != null and _is_revealed_paper_available():
		_paper_sprite.visible = true


func _on_code_paper_picked_up(screen_pos: Vector2) -> void:
	var gs := _get_game_state()
	if gs == null:
		return
	if not bool(gs.code_paper_found):
		gs.code_paper_found = true
		gs.add_item("code_paper")
		gs.set_held_item("code_paper")
		gs.set_story_step(maxi(8, int(gs.story_step)))
		gs.set_objective("Open the suitcase in the bedroom.")
		_pending_dialogue = "Four numbers... a case upstairs? I think I saw one."
		_pending_speaker = "Girl"
	if _paper_sprite != null:
		_paper_sprite.visible = false
	var paper_tex := Player._load_tex("res://assets/attic/chit.png")
	if paper_tex == null:
		paper_tex = Player._create_placeholder_tex(48, 44, Color("#b9c9de"))
	play_fly_to_inventory(screen_pos, paper_tex, Vector2(0.8, 0.8), func() -> void:
		_play_sfx("ui", "success")
	)


func _on_task_panel_closed() -> void:
	set_modal_open(false)
	_stop_loop_sfx("world", "water_gush")
	_water_gush_playing = false
	if _sink_fixed_pending:
		_sink_fixed_pending = false
		_pending_dialogue = "That's better. A wet note slipped out from under the drain."
		_pending_speaker = "Girl"
	if not _pending_dialogue.is_empty():
		var gs := _get_game_state()
		if gs != null:
			gs.say(_pending_speaker, _pending_dialogue)
		_pending_dialogue = ""


func _play_loop_sfx(category: String, clip: String, volume_db: float) -> bool:
	var audio := get_node_or_null("/root/AudioManager")
	return audio.PlayLoopSFX(category, clip, volume_db) if audio != null and audio.has_method("PlayLoopSFX") else false


func _stop_loop_sfx(category: String, clip: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("StopLoopSFX"):
		audio.StopLoopSFX(category, clip)


func setup_chase_room_props() -> void:
	if _chase_setup_done or room_world == null or FinalChaseController.ESCAPE_DOOR != "kitchen_back":
		return
	_chase_setup_done = true
	var flk := get_node_or_null("/root/FlickerManager")
	spawn_exit_glow_marker(BACK_DOOR_POS + Vector2(0.0, -42.0), Vector2(44.0, 88.0), Color(1.0, 0.84, 0.40, 0.28))

	var lamp_fx := Node2D.new()
	lamp_fx.name = "KitchenCeilingFlicker"
	lamp_fx.position = Vector2(320.0, 26.0)
	lamp_fx.z_index = 4
	lamp_fx.draw.connect(func() -> void:
		lamp_fx.draw_circle(Vector2(0.0, 12.0), 16.0, Color(1.0, 0.34, 0.28, 0.22))
	)
	room_world.add_child(lamp_fx)
	if flk != null and flk.has_method("register_flickerable"):
		flk.call("register_flickerable", lamp_fx, {"kind": "ceiling_lamp", "room": "kitchen"})

	for kname in ["Prop_fridge", "Prop_counter"]:
		var kn := room_world.get_node_or_null(kname)
		if kn != null and flk != null and flk.has_method("register_flickerable"):
			flk.call("register_flickerable", kn, {"kind": "light", "room": "kitchen", "delay_beat": kname == "Prop_counter"})

	_chase_back_door_node = Node2D.new()
	_chase_back_door_node.position = Vector2(576.0, 142.0)
	_chase_back_door_node.z_as_relative = false
	_chase_back_door_node.z_index = 135
	_chase_back_door_node.draw.connect(func() -> void:
		# Door panel swings open cleanly once unlocked
		var open_w := lerpf(44.0, 10.0, _chase_unlock_pct)
		_chase_back_door_node.draw_rect(Rect2(-22.0, -98.0, open_w, 98.0), Color("#4f3529"))
		_chase_back_door_node.draw_rect(Rect2(-22.0, -98.0, open_w, 98.0), Color("#ffd675"), false, 1.5)
		if not _chase_lock_broken:
			# Brass lock plate & padlock over the kitchen exit door
			_chase_back_door_node.draw_rect(Rect2(-7.0, -58.0, 14.0, 18.0), Color("#3c2618"))
			_chase_back_door_node.draw_arc(Vector2(0.0, -56.0), 4.5, PI, TAU, 10, Color("#e8c15a"), 2.0)
			_chase_back_door_node.draw_rect(Rect2(-5.5, -55.0, 11.0, 11.0), Color("#e8c15a"))
			_chase_back_door_node.draw_rect(Rect2(-5.5, -55.0, 11.0, 11.0), Color("#6b4914"), false, 1.2)
			_chase_back_door_node.draw_circle(Vector2(0.0, -50.5), 1.6, Color("#1a1008"))
			_chase_back_door_node.draw_rect(Rect2(-1.0, -49.5, 2.0, 3.5), Color("#1a1008"))
	)
	room_world.add_child(_chase_back_door_node)
	var tex_chair := Player._load_tex("res://assets/living/stool.png")
	var tex_box := Player._load_tex("res://assets/attic/box_open.png")
	spawn_chase_obstacle(Vector2(240.0, 264.0), tex_chair, Vector2(28.0, 14.0), true, 90.0, Color("#8f613f"), Vector2(26.0, 18.0))
	spawn_chase_obstacle(Vector2(340.0, 198.0), tex_box, Vector2(36.0, 24.0), false, 0.0, Color("#6e4931"), Vector2(36.0, 32.0))
	spawn_chase_obstacle(Vector2(420.0, 224.0), tex_chair, Vector2(28.0, 14.0), true, -40.0, Color("#8f613f"), Vector2(26.0, 18.0))


func play_front_door_unlock_anim(duration: float = 0.6) -> void:
	if _chase_key_turn_node != null and is_instance_valid(_chase_key_turn_node):
		_chase_key_turn_node.queue_free()
	var ktex := Player._load_tex("res://assets/items/golden_key.png")
	_chase_key_turn_node = Node2D.new()
	_chase_key_turn_node.position = Vector2(576.0, 92.0)
	_chase_key_turn_node.z_as_relative = false
	_chase_key_turn_node.z_index = 260
	var spr := Sprite2D.new()
	if ktex != null:
		spr.texture = ktex
	spr.scale = Vector2(0.55, 0.55)
	_chase_key_turn_node.add_child(spr)
	room_world.add_child(_chase_key_turn_node)

	var tw := create_tween()
	tw.tween_property(spr, "rotation", deg_to_rad(95.0), duration * 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_chase_lock_broken = true
		if _chase_back_door_node != null:
			_chase_back_door_node.queue_redraw()
		if is_instance_valid(_chase_key_turn_node):
			_chase_key_turn_node.queue_free()
	)


func play_escape_door_light_and_shake() -> void:
	if _chase_escape_light_node == null and room_world != null:
		_chase_escape_light_node = Node2D.new()
		_chase_escape_light_node.position = Vector2(576.0, 142.0)
		_chase_escape_light_node.z_as_relative = false
		_chase_escape_light_node.z_index = 140
		_chase_escape_light_node.draw.connect(func() -> void:
			var beam := PackedVector2Array([
				Vector2(-20.0, 0.0),
				Vector2(20.0, 0.0),
				Vector2(44.0, 142.0),
				Vector2(-108.0, 142.0),
			])
			_chase_escape_light_node.draw_colored_polygon(beam, Color(1.0, 0.95, 0.72, 0.42))
		)
		room_world.add_child(_chase_escape_light_node)
	var tw := create_tween()
	tw.tween_method(func(p: float) -> void:
		_chase_unlock_pct = p
		if _chase_back_door_node != null:
			_chase_back_door_node.queue_redraw()
	, 0.0, 1.0, 0.28)


func _draw_backdrop(canvas: Node2D) -> void:
	canvas.draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#18141a"))

	var trim_t: Texture2D = _tex.get("top_trim", null)
	var wall_t: Texture2D = _tex.get("wall", null)
	var base_t: Texture2D = _tex.get("baseboard", null)
	var trim_h := float(trim_t.get_height()) if trim_t != null else 15.0
	var base_h := float(base_t.get_height()) if base_t != null else 10.0
	var wall_y := 20.0 + trim_h
	var wall_h := 142.0 - base_h - wall_y

	if trim_t != null:
		_draw_tiled_region(canvas, trim_t, Rect2(20.0, 20.0, 600.0, trim_h))
	if wall_t != null:
		_draw_tiled_region(canvas, wall_t, Rect2(20.0, wall_y, 600.0, wall_h))
	else:
		canvas.draw_rect(Rect2(20.0, 20.0, 600.0, 122.0), Color("#6a645a"))
	if base_t != null:
		_draw_tiled_region(canvas, base_t, Rect2(20.0, 142.0 - base_h, 600.0, base_h))

	var floor_t: Texture2D = _tex.get("floor", null)
	if floor_t != null:
		_draw_tiled_region(canvas, floor_t, FLOOR_RECT)
	else:
		canvas.draw_rect(FLOOR_RECT, Color("#9a8b78"))

	canvas.draw_rect(Rect2(20.0, 20.0, 600.0, 320.0), Color("#3a281d"), false, 4.0)
	canvas.draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#1e1a24"))
	canvas.draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#6b4932"), false, 3.0)
	canvas.draw_rect(Rect2(554.0, 44.0, 44.0, 98.0), Color("#4f3529"))
	canvas.draw_rect(Rect2(554.0, 44.0, 44.0, 98.0), Color("#2d1a0d"), false, 2.0)

	for wp in [
		{"tex": "clock", "pos": Vector2(106.0, 44.0)},
		{"tex": "shelves", "pos": Vector2(174.0, 48.0)},
		{"tex": "upper_cabinets", "pos": Vector2(288.0, 40.0)},
		{"tex": "knives", "pos": Vector2(304.0, 102.0)},
		{"tex": "utensils", "pos": Vector2(382.0, 102.0)},
	]:
		var texture: Texture2D = _tex.get(wp["tex"], null)
		if texture != null:
			canvas.draw_texture(texture, wp["pos"])

	var rug: Texture2D = _tex.get("rug", null)
	if rug != null:
		canvas.draw_texture(rug, Vector2(350.0 - float(rug.get_width()) * 0.5, 204.0))
