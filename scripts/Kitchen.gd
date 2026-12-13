extends RoomBase

const LEFT_DOOR_POS := Vector2(68.0, 156.0)
const SINK_SPRITE_POS := Vector2(478.0, 125.0)
const SINK_INTERACT_POS := Vector2(478.0, 198.0)
const FRIDGE_NOTE_POS := Vector2(168.0, 143.0)
const CLOTH_POS := Vector2(396.0, 136.0)
const CLOTH_INTERACT_POS := Vector2(396.0, 200.0)
const INTERACT_RADIUS := 64.0
const PAPER_POS := CLOTH_POS
const PUDDLE_POS := Vector2(478.0, 190.0)

var _tex := {}
var _sink_sprite: Sprite2D
var _fridge_sprite: Sprite2D
var _cloth_sprite: Sprite2D
var _paper_sprite: Sprite2D
var _water_fx: Node2D
var _puddle_fx: Node2D
var _chit_glow_fx: Node2D
var _sink_outline: ShaderMaterial
var _fridge_outline: ShaderMaterial
var _cloth_outline: ShaderMaterial
var _task_panel: KitchenTaskPanel
var _leak_time: float = 0.0
var _puddle_alpha: float = 0.56
var _puddle_scale: float = 1.0
var _puddle_dry_time: float = 0.0
var _sink_fixed_pending: bool = false
var _pending_dialogue: String = ""
var _pending_speaker: String = "Girl"
var _water_gush_playing: bool = false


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
	if player != null:
		player.set_darkness_light_enabled(false)
	if _backdrop != null:
		_backdrop.queue_redraw()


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
	_cloth_sprite.texture = Player._load_tex("res://assets/kitchen/cloth.png")
	if _cloth_sprite.texture == null:
		var cloth_path := "res://assets/kitchen/cloth.png"
		_missing_assets.append(cloth_path)
		_cloth_sprite.texture = Player._create_placeholder_tex(32, 20, Color("#79a99a"))
	_cloth_sprite.position = CLOTH_POS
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
		if bool(gs.sink_fixed):
			_puddle_dry_time = 3.0
			_puddle_alpha = 0.0
			if not bool(gs.code_paper_found):
				gs.set_objective("Look around the kitchen for anything else.")
			else:
				gs.set_objective("Open the suitcase in the bedroom.")
		elif int(gs.story_step) >= 4:
			gs.set_objective("Check the kitchen. Something is leaking.")
		if bool(gs.cloth_pulled):
			_cloth_sprite.visible = false
			_paper_sprite.visible = not bool(gs.code_paper_found)
		if not bool(gs.sink_fixed):
			_play_loop_sfx("world", "sink_drip", -16.0)


func _process(delta: float) -> void:
	super._process(delta)
	var dt := minf(delta, 0.05)
	if not _is_sink_fixed():
		_leak_time += dt
		_puddle_scale = clampf(0.76 + _leak_time * 0.008, 0.76, 1.0)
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

	# Dynamic tablecloth flutter & glowing chit pulse
	var t := Time.get_ticks_msec() * 0.001
	if _cloth_sprite != null and _cloth_sprite.visible:
		_cloth_sprite.rotation = sin(t * 2.2) * 0.03
		_cloth_sprite.position.y = CLOTH_POS.y + sin(t * 3.1) * 0.6
	if _paper_sprite != null and _paper_sprite.visible:
		var pulse := 0.32 + 0.03 * sin(t * 5.0)
		_paper_sprite.scale = Vector2(pulse, pulse)
		_paper_sprite.position.y = PAPER_POS.y - 2.0 + sin(t * 4.0) * 1.5

	if player != null and not _modal_open:
		var has_dialogue := _dialogue_panel != null and _dialogue_panel.visible
		var near_sink := not _is_sink_fixed() and _is_near(SINK_INTERACT_POS)
		var near_fridge := _is_near(FRIDGE_NOTE_POS)
		var near_cloth := _can_use_cloth() and _is_near(CLOTH_INTERACT_POS)
		var near_paper := _is_revealed_paper_available() and _is_near(CLOTH_INTERACT_POS)
		if _sink_outline != null:
			_sink_outline.set_shader_parameter("outline_alpha", 1.0 if near_sink and not has_dialogue else 0.0)
		if _fridge_outline != null:
			_fridge_outline.set_shader_parameter("outline_alpha", 1.0 if near_fridge and not has_dialogue else 0.0)
		if _cloth_outline != null:
			_cloth_outline.set_shader_parameter("outline_alpha", 1.0 if near_cloth and not has_dialogue else 0.0)
		if _paper_sprite != null and _paper_sprite.material is ShaderMaterial:
			(_paper_sprite.material as ShaderMaterial).set_shader_parameter("outline_alpha", 1.0 if near_paper and not has_dialogue else 0.0)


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
	return gs != null and not bool(gs.cloth_pulled)


func _is_revealed_paper_available() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.cloth_pulled) and not bool(gs.code_paper_found)


func _is_near(local_pos: Vector2) -> bool:
	if player == null or room_world == null:
		return false
	return player.global_position.distance_to(room_world.to_global(local_pos)) <= INTERACT_RADIUS


func _get_room_interactable() -> Dictionary:
	if _modal_open or player == null:
		return {}
	if not _is_sink_fixed() and _is_near(SINK_INTERACT_POS):
		return {"type": "sink", "label": "E: inspect the leaking sink"}
	if _is_near(FRIDGE_NOTE_POS):
		return {"type": "fridge_note", "label": "E: read the H2O note"}
	if _is_revealed_paper_available() and _is_near(CLOTH_INTERACT_POS):
		return {"type": "code_paper", "label": "E: read the revealed paper"}
	if _can_use_cloth() and _is_near(CLOTH_INTERACT_POS):
		return {"type": "cloth", "label": "E: pull the cloth"}
	return {}


func _on_room_interact(data: Dictionary) -> void:
	match String(data.get("type", "")):
		"sink":
			_open_sink_panel()
		"fridge_note":
			_open_note_panel()
		"cloth":
			_open_cloth_panel()
		"code_paper":
			_open_revealed_paper()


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
	var note_rect := Rect2(FRIDGE_NOTE_POS - Vector2(18.0, 15.0), Vector2(36.0, 30.0))
	var cloth_rect := Rect2(CLOTH_POS - Vector2(20.0, 14.0), Vector2(40.0, 28.0))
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
	if _task_panel == null or _modal_open or _is_sink_fixed():
		return
	_play_sfx("ui", "interact")
	set_modal_open(true)
	_task_panel.open_sink()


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
	gs.set_objective("Look around the kitchen for anything else.")
	_sink_fixed_pending = true
	_puddle_dry_time = 0.0
	_stop_loop_sfx("world", "sink_drip")
	_stop_loop_sfx("world", "water_gush")
	_water_gush_playing = false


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
		_pending_dialogue = "That's better. The kitchen feels quieter."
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
