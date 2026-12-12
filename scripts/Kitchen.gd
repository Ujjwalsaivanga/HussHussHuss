extends RoomBase

const LEFT_DOOR_POS := Vector2(68.0, 156.0)
const SINK_SPRITE_POS := Vector2(472.5, 124.0)
const SINK_INTERACT_POS := Vector2(472.0, 184.0)
const SINK_INTERACT_RADIUS := 54.0
const SINK_CLICK_RECT := Rect2(438.0, 98.0, 68.0, 62.0)

var _tex := {}
var _sink_sprite: Sprite2D
var _sink_mat: ShaderMaterial
var _sink_fx_layer: Node2D
var _sink_anim_time: float = 0.0
var _sink_sfx_timer: float = 0.35
var _sink_modal: MiniatureTaskModal
var _sink_won_pending: bool = false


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

	for key in ["top_trim", "wall", "baseboard", "floor", "clock", "shelves", "upper_cabinets", "knives", "utensils", "rug", "sink_active"]:
		var p: String = "res://assets/kitchen/" + String(key) + ".png"
		var t := Player._load_tex(p)
		if t == null:
			_missing_assets.append(p)
		_tex[key] = t

	_setup_room_common()
	if player != null:
		player.set_darkness_light_enabled(false)
	_setup_sink_leak_visuals()
	_sync_sink_state()
	if _backdrop != null:
		_backdrop.queue_redraw()


func _setup_sink_leak_visuals() -> void:
	if room_world == null:
		return
	_sink_mat = _make_outline_mat()
	_sink_mat.set_shader_parameter("outline_color", Color("#7be0ff"))

	_sink_sprite = Sprite2D.new()
	_sink_sprite.name = "SinkLeakSprite"
	_sink_sprite.texture = _tex.get("sink_active", null)
	_sink_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sink_sprite.position = SINK_SPRITE_POS
	_sink_sprite.z_as_relative = false
	_sink_sprite.z_index = 178
	_sink_sprite.material = _sink_mat
	room_world.add_child(_sink_sprite)

	_sink_fx_layer = Node2D.new()
	_sink_fx_layer.name = "SinkLeakFX"
	_sink_fx_layer.z_as_relative = false
	_sink_fx_layer.z_index = 2
	_sink_fx_layer.draw.connect(_draw_sink_fx)
	room_world.add_child(_sink_fx_layer)


func _is_sink_leaking() -> bool:
	var gs := _get_game_state()
	return gs != null and bool(gs.sink_leak_active) and not bool(gs.sink_puzzle_solved)


func _sync_sink_state() -> void:
	var leaking := _is_sink_leaking()
	if _sink_sprite != null:
		_sink_sprite.visible = leaking
	if _sink_fx_layer != null:
		_sink_fx_layer.visible = leaking
		if leaking:
			_sink_fx_layer.queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	var leaking := _is_sink_leaking()
	if _sink_sprite != null and _sink_sprite.visible != leaking:
		_sync_sink_state()

	if not leaking:
		if _sink_mat != null:
			_sink_mat.set_shader_parameter("outline_alpha", 0.0)
		return

	var dt := minf(delta, 0.05)
	_sink_anim_time += dt

	if _sink_sprite != null:
		_sink_sprite.position.y = SINK_SPRITE_POS.y + roundf(sin(_sink_anim_time * 16.0) * 0.5)

	if _sink_mat != null and player != null:
		var near := player.global_position.distance_to(room_world.to_global(SINK_INTERACT_POS)) <= SINK_INTERACT_RADIUS
		var alpha := 0.0 if _modal_open else (1.0 if near else (0.55 + 0.35 * sin(_sink_anim_time * 5.0)))
		_sink_mat.set_shader_parameter("outline_alpha", alpha)

	if _sink_fx_layer != null:
		_sink_fx_layer.queue_redraw()

	if not _modal_open:
		_sink_sfx_timer -= dt
		if _sink_sfx_timer <= 0.0:
			_sink_sfx_timer = 1.35
			_play_sfx("world", "sink_leak")


func _draw_sink_fx() -> void:
	if _sink_fx_layer == null or not _is_sink_leaking():
		return
	var c := _sink_fx_layer
	var base := Vector2(472.0, 184.0)
	var pulse := sin(_sink_anim_time * 4.5) * 2.0

	# Floor puddle beneath the leaking sink (kept beneath Player/Cat via z_index=2)
	var puddle_pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		puddle_pts.append(base + Vector2(cos(a) * (34.0 + pulse), sin(a) * (10.0 + pulse * 0.35)))
	c.draw_colored_polygon(puddle_pts, Color(0.28, 0.68, 0.92, 0.52))

	var inner_pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		inner_pts.append(base + Vector2(cos(a) * (22.0 - pulse * 0.6), sin(a) * (6.0 - pulse * 0.2)))
	c.draw_colored_polygon(inner_pts, Color(0.55, 0.88, 1.0, 0.45))

	# Overflow droplets spilling down the cabinet front into the puddle
	for i in range(4):
		var phase := fmod(_sink_anim_time * 2.2 + float(i) * 0.25, 1.0)
		var dx := 456.0 + float(i) * 10.0
		var dy := lerpf(138.0, 182.0, phase)
		c.draw_rect(Rect2(dx, dy, 2.0, 4.0), Color(0.60, 0.90, 1.0, 0.92 - phase * 0.6))


func _get_room_interactable() -> Dictionary:
	if player == null or room_world == null:
		return {}
	if player.global_position.distance_to(room_world.to_global(SINK_INTERACT_POS)) <= SINK_INTERACT_RADIUS:
		if _is_sink_leaking():
			return {"type": "fix_sink", "label": "E / Click - Fix Leaking Sink"}
		return {"type": "inspect_sink", "label": "E - Inspect Kitchen Sink"}
	return {}


func _on_room_interact(data: Dictionary) -> void:
	var t := String(data.get("type", ""))
	if t == "fix_sink":
		_open_sink_puzzle()
	elif t == "inspect_sink":
		_play_sfx("ui", "interact")
		var gs := _get_game_state()
		if gs != null:
			if bool(gs.sink_puzzle_solved):
				gs.say("Girl", "The kitchen sink pipe is sealed and dry now.")
			else:
				gs.say("Girl", "The kitchen sink looks dry right now.")


func _on_room_click_custom(room_local_pos: Vector2) -> bool:
	if not SINK_CLICK_RECT.has_point(room_local_pos):
		return false
	if _is_sink_leaking():
		if player != null and room_world != null and player.global_position.distance_to(room_world.to_global(SINK_INTERACT_POS)) <= SINK_INTERACT_RADIUS + 14.0:
			_open_sink_puzzle()
		else:
			_play_sfx("ui", "interact")
			var gs := _get_game_state()
			if gs != null:
				gs.say("Girl", "I need to walk up to the leaking sink to fix it.")
	else:
		_on_room_interact({"type": "inspect_sink"})
	return true


func _open_sink_puzzle() -> void:
	if not _is_sink_leaking() or _modal_open:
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
	var gs := _get_game_state()
	if gs != null:
		gs.sink_leak_active = false
		gs.sink_puzzle_solved = true
		if int(gs.story_step) < 6:
			gs.set_story_step(6)
		gs.set_objective("Kitchen sink leak sealed.")
		gs.say("Girl", "That stopped the pipe! The kitchen sink leak is sealed.")
	_sync_sink_state()
	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_sink_fixed"):
		sa.on_sink_fixed()
	else:
		_play_sfx("world", "sink_fixed")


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

	# Left door back to Living Room & Backdoor on right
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
		var wt: Texture2D = _tex.get(wp["tex"], null)
		if wt != null:
			canvas.draw_texture(wt, wp["pos"])

	var rtex: Texture2D = _tex.get("rug", null)
	if rtex != null:
		canvas.draw_texture(rtex, Vector2(350.0 - float(rtex.get_width()) * 0.5, 204.0))
