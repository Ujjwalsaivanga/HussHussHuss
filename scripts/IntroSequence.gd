class_name IntroSequence
extends Node2D

enum Beat {
	ESTABLISH,
	WAIT_PULL_BOX,
	PULL_AND_OPEN,
	WAIT_TILT_MINI,
	MINI_SELF_TILT,
	WORLD_TILT,
	FLOOR_SPLIT,
	FALLING,
	ATTIC_LANDING,
	ATTIC_REVEAL,
	DONE,
}

const SCREEN_SIZE := Vector2(640.0, 360.0)
const CENTER := Vector2(320.0, 180.0)
const SKIP_HOLD_SEC := 0.85

var _tex := {}
var _missing_assets: Array[String] = []
var _skip_to_room_on_finish: bool = true

var _beat: int = Beat.ESTABLISH
var _beat_t: float = 0.0
var _global_t: float = 0.0

# Stage roots
var _abyss_layer: Node2D
var _bedroom_pivot: Node2D
var _bedroom_world: Node2D
var _sunlight_layer: Node2D
var _bed_sprite: Sprite2D
var _table_sprite: Sprite2D
var _lamp_sprite: Sprite2D
var _dresser_sprite: Sprite2D
var _window_sprite: Sprite2D
var _door_sprite: Sprite2D
var _notice_sprite: Sprite2D
var _floor_crack_fx: Node2D
var _sliding_props_layer: Node2D
var _sliding_props: Array[Dictionary] = []

var _box_node: Node2D
var _box_sprite: Sprite2D
var _box_mat: ShaderMaterial
var _mini_node: Node2D
var _mini_sprite: Sprite2D
var _mini_mat: ShaderMaterial

var _girl_node: Node2D
var _girl_sprite: Sprite2D
var _cat_node: Node2D
var _cat_sprite: Sprite2D

# Act 4 Attic stage
var _attic_root: Node2D
var _attic_fx: Node2D
var _dust_puffs: Array[Dictionary] = []

# Lighting, Camera & UI
var _modulate: CanvasModulate
var _cam: Camera2D
var _hud: CanvasLayer
var _fade_rect: ColorRect
var _title_lbl: Label
var _sub_panel: PanelContainer
var _sub_speaker: Label
var _sub_text: Label
var _prompt_lbl: Label
var _skip_btn: Button
var _skip_ring: Control
var _skip_held: bool = false
var _skip_hold_t: float = 0.0
var _shake_t: float = 0.0
var _shake_amp: float = 0.0

var _cam_zoom_target: float = 1.0
var _cam_target_pos: Vector2 = CENTER
var _floor_gap: float = 0.0
var _fall_y: float = 0.0
var _fall_vy: float = 0.0
var _attic_reveal_flip: float = 0.0


func _ready() -> void:
	_load_assets()
	_build_abyss_background()
	_build_bedroom_stage()
	_build_attic_stage()
	_build_characters()
	_build_camera_and_lighting()
	_build_hud()

	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_game_start"):
		sa.on_game_start()

	_enter_beat(Beat.ESTABLISH)


func _load_assets() -> void:
	var paths := {
		"bed_room": "res://assets/bedroom/room_empty.png",
		"bed": "res://assets/bedroom/bed.png",
		"drawer": "res://assets/bedroom/drawer_unit.png",
		"lamp": "res://assets/bedroom/table_lamp.png",
		"dresser": "res://assets/bedroom/dresser.png",
		"showcase": "res://assets/bedroom/miniature_showcase.png",
		"window": "res://assets/bedroom/window.png",
		"door": "res://assets/bedroom/door.png",
		"notice": "res://assets/bedroom/notice_board.png",
		"girl": "res://assets/characters/girl.png",
		"cat": "res://assets/characters/cat.png",
		"cat_scared": "res://assets/characters/cat_big_eyes.png",
		"box": "res://assets/living/moms_box.png",
		"attic_wall": "res://assets/attic/wall.png",
		"attic_floor": "res://assets/attic/floor_wood.png",
		"cobweb_0": "res://assets/attic/cobweb_0.png",
		"cobweb_1": "res://assets/attic/cobweb_1.png",
		"cobweb_big": "res://assets/attic/cobweb_big.png",
		"box_stack": "res://assets/attic/box_stack.png",
		"suitcases": "res://assets/attic/suitcases.png",
	}
	for k in paths.keys():
		var t := Player._load_tex(String(paths[k]))
		if t == null:
			_missing_assets.append(String(paths[k]))
		_tex[k] = t


func _make_padded_tex(tex: Texture2D, pad: int = 3) -> Texture2D:
	if tex == null:
		return null
	var src := tex.get_image()
	if src == null or src.is_empty():
		return tex
	var padded := Image.create(src.get_width() + pad * 2, src.get_height() + pad * 2, false, Image.FORMAT_RGBA8)
	padded.blit_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(pad, pad))
	return ImageTexture.create_from_image(padded)


func _make_miniature_glass_tex() -> Texture2D:
	var full: Texture2D = _tex.get("showcase", null)
	if full == null:
		return Player._create_placeholder_tex(46, 44, Color("#8ec7e6"))
	var src := full.get_image()
	if src == null or src.is_empty():
		return full
	var crop := Image.create(52, 50, false, Image.FORMAT_RGBA8)
	crop.blit_rect(src, Rect2i(8, 18, 46, 44), Vector2i(3, 3))
	return ImageTexture.create_from_image(crop)


func _make_outline_mat(color := Color(1.0, 0.88, 0.38, 1.0)) -> ShaderMaterial:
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
	mat.set_shader_parameter("outline_color", color)
	return mat


func _build_abyss_background() -> void:
	_abyss_layer = Node2D.new()
	_abyss_layer.name = "AbyssLayer"
	_abyss_layer.z_index = -30
	_abyss_layer.draw.connect(_draw_abyss)
	add_child(_abyss_layer)


func _build_bedroom_stage() -> void:
	_bedroom_pivot = Node2D.new()
	_bedroom_pivot.name = "BedroomPivot"
	_bedroom_pivot.position = CENTER
	add_child(_bedroom_pivot)

	_bedroom_world = Node2D.new()
	_bedroom_world.name = "BedroomWorld"
	_bedroom_world.position = -CENTER
	_bedroom_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bedroom_pivot.add_child(_bedroom_world)

	var bg := Node2D.new()
	bg.z_index = -10
	bg.draw.connect(_draw_bedroom_bg.bind(bg))
	_bedroom_world.add_child(bg)

	_sunlight_layer = Node2D.new()
	_sunlight_layer.z_index = 25
	_sunlight_layer.draw.connect(_draw_sunbeams)
	_bedroom_world.add_child(_sunlight_layer)

	_floor_crack_fx = Node2D.new()
	_floor_crack_fx.z_index = -4
	_floor_crack_fx.draw.connect(_draw_floor_crack)
	_bedroom_world.add_child(_floor_crack_fx)

	# Furniture matching Bedroom.gd layout
	_door_sprite = _add_prop("Door", _tex.get("door"), Vector2(75.0, 90.0), -6)
	_notice_sprite = _add_prop("NoticeBoard", _tex.get("notice"), Vector2(429.0, 75.0), -6)
	_window_sprite = _add_prop("Window", _tex.get("window"), Vector2(565.0, 79.0), -6)
	_dresser_sprite = _add_prop("Dresser", _tex.get("dresser"), Vector2(548.0, 162.0), 4)
	_bed_sprite = _add_prop("Bed", _tex.get("bed"), Vector2(184.0, 178.0), 6)
	_table_sprite = _add_prop("WoodenTable", _tex.get("drawer"), Vector2(310.0, 160.0), 6)
	_lamp_sprite = _add_prop("TableLamp", _tex.get("lamp"), Vector2(316.0, 122.0), 7)

	# Dusty box tucked under right edge of bed (Frame 02 -> Frame 05)
	_box_node = Node2D.new()
	_box_node.name = "DustyBox"
	_box_node.position = Vector2(226.0, 224.0)
	_box_node.z_index = 5
	_box_mat = _make_outline_mat(Color("#ffe070"))
	_box_sprite = Sprite2D.new()
	_box_sprite.texture = _make_padded_tex(_tex.get("box"))
	_box_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box_sprite.material = _box_mat
	_box_sprite.scale = Vector2(0.88, 0.88)
	_box_node.add_child(_box_sprite)
	_bedroom_world.add_child(_box_node)

	# Glass miniature replica revealed in Act 2
	_mini_node = Node2D.new()
	_mini_node.name = "GlassMiniature"
	_mini_node.position = Vector2(304.0, 130.0)
	_mini_node.z_index = 14
	_mini_node.visible = false
	_mini_mat = _make_outline_mat(Color("#84e6ff"))
	_mini_sprite = Sprite2D.new()
	_mini_sprite.texture = _make_miniature_glass_tex()
	_mini_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mini_sprite.material = _mini_mat
	_mini_sprite.scale = Vector2(0.74, 0.74)
	_mini_node.add_child(_mini_sprite)
	_bedroom_world.add_child(_mini_node)

	# Loose sliding props (books & cushions that slide in Frame 12-13)
	_sliding_props_layer = Node2D.new()
	_sliding_props_layer.z_index = 12
	_sliding_props_layer.draw.connect(_draw_sliding_props)
	_bedroom_world.add_child(_sliding_props_layer)
	_sliding_props = [
		{"pos": Vector2(150.0, 250.0), "size": Vector2(18.0, 10.0), "col": Color("#e8dcc2"), "vx": 0.0, "rot": 0.0},
		{"pos": Vector2(402.0, 212.0), "size": Vector2(14.0, 8.0), "col": Color("#9c4f43"), "vx": 0.0, "rot": 0.1},
		{"pos": Vector2(436.0, 232.0), "size": Vector2(12.0, 7.0), "col": Color("#4a6b8c"), "vx": 0.0, "rot": -0.15},
		{"pos": Vector2(280.0, 268.0), "size": Vector2(16.0, 9.0), "col": Color("#6d8f5e"), "vx": 0.0, "rot": 0.05},
	]


func _add_prop(pname: String, tex: Texture2D, pos: Vector2, zi: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = pname
	s.texture = tex
	s.position = pos
	s.z_index = zi
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bedroom_world.add_child(s)
	return s


func _build_attic_stage() -> void:
	_attic_root = Node2D.new()
	_attic_root.name = "AtticRevealStage"
	_attic_root.visible = false
	_attic_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_attic_root.draw.connect(_draw_attic_backdrop)
	add_child(_attic_root)

	# Upside-down hanging furniture & cobwebs along rafters (Frame 18)
	for spec in [
		{"tex": "cobweb_big", "pos": Vector2(96.0, 76.0), "flip_v": false, "z": 2},
		{"tex": "cobweb_1", "pos": Vector2(560.0, 62.0), "flip_v": false, "z": 2},
		{"tex": "box_stack", "pos": Vector2(144.0, 64.0), "flip_v": true, "z": 3},
		{"tex": "suitcases", "pos": Vector2(360.0, 62.0), "flip_v": true, "z": 3},
		{"tex": "drawer", "pos": Vector2(470.0, 64.0), "flip_v": true, "z": 3},
		{"tex": "box_stack", "pos": Vector2(534.0, 70.0), "flip_v": true, "z": 3},
	]:
		var t: Texture2D = _tex.get(String(spec["tex"]), null)
		if t == null:
			continue
		var s := Sprite2D.new()
		s.texture = t
		s.position = spec["pos"]
		s.flip_v = bool(spec["flip_v"])
		s.z_index = int(spec["z"])
		s.modulate = Color(0.74, 0.78, 0.94, 0.95)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_attic_root.add_child(s)

	_attic_fx = Node2D.new()
	_attic_fx.z_index = 20
	_attic_fx.draw.connect(_draw_attic_dust_and_beams)
	_attic_root.add_child(_attic_fx)


func _build_characters() -> void:
	_girl_node = Node2D.new()
	_girl_node.name = "GirlActor"
	_girl_node.position = Vector2(248.0, 214.0)
	_girl_node.z_index = 16
	_girl_sprite = Sprite2D.new()
	_girl_sprite.texture = _tex.get("girl")
	_girl_sprite.position = Vector2(0.0, -36.0)
	_girl_sprite.flip_h = true
	_girl_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_girl_node.add_child(_girl_sprite)
	_bedroom_world.add_child(_girl_node)

	_cat_node = Node2D.new()
	_cat_node.name = "CatActor"
	_cat_node.position = Vector2(276.0, 224.0)
	_cat_node.z_index = 15
	_cat_sprite = Sprite2D.new()
	_cat_sprite.texture = _tex.get("cat")
	_cat_sprite.position = Vector2(0.0, -14.0)
	_cat_sprite.flip_h = true
	_cat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cat_node.add_child(_cat_sprite)
	_bedroom_world.add_child(_cat_node)


func _build_camera_and_lighting() -> void:
	_modulate = CanvasModulate.new()
	_modulate.color = Color.WHITE
	add_child(_modulate)

	_cam = Camera2D.new()
	_cam.position = CENTER
	_cam.enabled = true
	add_child(_cam)
	_cam.make_current()


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	_fade_rect = ColorRect.new()
	_fade_rect.position = Vector2.ZERO
	_fade_rect.size = SCREEN_SIZE
	_fade_rect.color = Color(0.03, 0.02, 0.05, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade_rect)

	_title_lbl = Label.new()
	_title_lbl.position = Vector2(80.0, 28.0)
	_title_lbl.size = Vector2(480.0, 24.0)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 14)
	_title_lbl.add_theme_color_override("font_color", Color("#ffe4a8"))
	_title_lbl.text = "THE BUTTERFLY EFFECT"
	_hud.add_child(_title_lbl)

	# Subtitle / Dialogue strip bottom-center
	_sub_panel = PanelContainer.new()
	_sub_panel.position = Vector2(72.0, 288.0)
	_sub_panel.size = Vector2(496.0, 48.0)
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.05, 0.10, 0.88)
	st.border_color = Color(0.70, 0.54, 0.36, 0.90)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	_sub_panel.add_theme_stylebox_override("panel", st)
	_hud.add_child(_sub_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	_sub_panel.add_child(sv)

	_sub_speaker = Label.new()
	_sub_speaker.add_theme_font_size_override("font_size", 8)
	_sub_speaker.add_theme_color_override("font_color", Color("#ffd67e"))
	sv.add_child(_sub_speaker)

	_sub_text = Label.new()
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_text.add_theme_font_size_override("font_size", 9)
	_sub_text.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	sv.add_child(_sub_text)

	_prompt_lbl = Label.new()
	_prompt_lbl.position = Vector2(100.0, 266.0)
	_prompt_lbl.size = Vector2(440.0, 18.0)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 10)
	_prompt_lbl.add_theme_color_override("font_color", Color("#ffe87d"))
	_prompt_lbl.visible = false
	_hud.add_child(_prompt_lbl)

	_skip_btn = Button.new()
	_skip_btn.position = Vector2(536.0, 8.0)
	_skip_btn.size = Vector2(94.0, 22.0)
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.text = "Skip [Esc]"
	_skip_btn.add_theme_font_size_override("font_size", 8)
	_skip_btn.pressed.connect(skip_intro)
	_hud.add_child(_skip_btn)

	_skip_ring = Control.new()
	_skip_ring.position = Vector2(514.0, 10.0)
	_skip_ring.size = Vector2(18.0, 18.0)
	_skip_ring.draw.connect(_draw_skip_ring)
	_hud.add_child(_skip_ring)


func _set_subtitle(speaker: String, text: String) -> void:
	if text.is_empty():
		_sub_panel.visible = false
		return
	_sub_panel.visible = true
	_sub_speaker.text = speaker
	_sub_text.text = text


func _enter_beat(new_beat: int) -> void:
	_beat = new_beat
	_beat_t = 0.0
	_prompt_lbl.visible = false
	_box_mat.set_shader_parameter("outline_alpha", 0.0)
	_mini_mat.set_shader_parameter("outline_alpha", 0.0)

	match _beat:
		Beat.ESTABLISH:
			_cam_zoom_target = 1.06
			_cam_target_pos = Vector2(292.0, 178.0)
			_set_subtitle("Girl", "A quiet afternoon in my room... Wait, what's that box under the bed?")
			var fade_in := create_tween()
			fade_in.tween_property(_fade_rect, "color:a", 0.0, 0.85)
			var title_tw := create_tween()
			title_tw.tween_interval(1.4)
			title_tw.tween_property(_title_lbl, "modulate:a", 0.0, 0.9)

		Beat.WAIT_PULL_BOX:
			_cam_zoom_target = 1.18
			_cam_target_pos = Vector2(246.0, 198.0)
			_prompt_lbl.visible = true
			_prompt_lbl.text = "E / Click the dusty box under the bed to pull it out"

		Beat.PULL_AND_OPEN:
			_cam_zoom_target = 1.24
			_cam_target_pos = Vector2(290.0, 174.0)
			_set_subtitle("Girl", "Let's put this old cardboard box on the table and see what's inside...")
			_play_sfx("ui", "interact")
			_play_box_pull_sequence()

		Beat.WAIT_TILT_MINI:
			_cam_zoom_target = 1.38
			_cam_target_pos = Vector2(304.0, 152.0)
			_prompt_lbl.visible = true
			_prompt_lbl.text = "E / Click the glass miniature to gently tilt one corner"
			_set_subtitle("Girl", "It's a glass replica of this exact bedroom!")

		Beat.MINI_SELF_TILT:
			_prompt_lbl.visible = false
			if _sunlight_layer != null:
				_sunlight_layer.queue_redraw()
			_play_miniature_self_tilt_sequence()

		Beat.WORLD_TILT:
			_cam_zoom_target = 1.04
			_cam_target_pos = CENTER
			_set_subtitle("Girl", "The whole room is tilting! Hold on!")

		Beat.FLOOR_SPLIT:
			_set_subtitle("Girl", "The floorboards are splitting apart—!")
			var sa := get_node_or_null("/root/StoryAudio")
			if sa != null and sa.has_method("on_floor_gives_way"):
				sa.on_floor_gives_way()
			_shake_t = 0.65
			_shake_amp = 4.0

		Beat.FALLING:
			_cam_zoom_target = 1.05
			_cam_target_pos = CENTER
			_set_subtitle("Girl", "Aaah—!")
			_fall_vy = 24.0
			if _girl_node != null and _girl_node.get_parent() != self:
				_girl_node.reparent(self)
				_girl_node.z_index = 18
			if _cat_node != null and _cat_node.get_parent() != self:
				_cat_node.reparent(self)
				_cat_node.z_index = 17
			if _cat_scared_tex_available():
				_cat_sprite.texture = _tex.get("cat_scared")

		Beat.ATTIC_LANDING:
			_switch_to_attic_visuals()
			var sa := get_node_or_null("/root/StoryAudio")
			if sa != null and sa.has_method("on_landing_thud"):
				sa.on_landing_thud()
			_shake_t = 0.45
			_shake_amp = 5.0
			_spawn_landing_dust()
			_cam_zoom_target = 1.28
			_cam_target_pos = Vector2(400.0, 186.0)
			_set_subtitle("Girl", "Oof... Where did we fall? This feels like an abandoned attic...")

		Beat.ATTIC_REVEAL:
			_cam_zoom_target = 1.0
			_cam_target_pos = CENTER
			_set_subtitle("Girl", "Wait... why is all the furniture hanging upside down from the rafters?!")

		Beat.DONE:
			_finish_to_attic()


func _cat_scared_tex_available() -> bool:
	return _tex.get("cat_scared", null) != null


func _play_box_pull_sequence() -> void:
	var girl_tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	girl_tw.tween_property(_girl_node, "position", Vector2(246.0, 224.0), 0.35)
	girl_tw.tween_property(_girl_node, "position", Vector2(286.0, 198.0), 0.70)

	var cat_tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cat_tw.tween_interval(0.35)
	cat_tw.tween_property(_cat_node, "position", Vector2(256.0, 206.0), 0.65)

	var box_tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	box_tw.tween_property(_box_node, "position", Vector2(246.0, 228.0), 0.40)
	box_tw.tween_property(_box_node, "position", Vector2(296.0, 134.0), 0.65)
	box_tw.tween_callback(func() -> void:
		var sa := get_node_or_null("/root/StoryAudio")
		if sa != null and sa.has_method("on_box_open"):
			sa.on_box_open()
		if sa != null and sa.has_method("on_chit_revealed"):
			sa.on_chit_revealed()
		_mini_node.visible = true
		_mini_node.position = Vector2(304.0, 134.0)
		_mini_sprite.scale = Vector2(0.35, 0.35)
		var pop := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(_mini_node, "position", Vector2(304.0, 118.0), 0.55)
		pop.tween_property(_mini_sprite, "scale", Vector2(0.76, 0.76), 0.55)
		pop.chain().tween_callback(func() -> void:
			if _beat == Beat.PULL_AND_OPEN:
				_enter_beat(Beat.WAIT_TILT_MINI)
		)
	)


func _play_miniature_self_tilt_sequence() -> void:
	_play_sfx("story", "chit_shimmer")
	_set_subtitle("Girl", "Just a tiny touch on the corner...")
	var tw := create_tween()
	tw.tween_property(_mini_node, "rotation_degrees", 7.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.38)
	tw.tween_callback(func() -> void:
		var sa := get_node_or_null("/root/StoryAudio")
		if sa != null and sa.has_method("on_miniature_tilt"):
			sa.on_miniature_tilt()
		_set_subtitle("Girl", "Wait—I let go! Why did it tilt further by itself?!")
		_shake_t = 0.35
		_shake_amp = 3.0
		var chill := create_tween().set_parallel(true)
		chill.tween_property(_mini_node, "rotation_degrees", -22.0, 0.45).set_trans(Tween.TRANS_BACK)
		chill.tween_property(_modulate, "color", Color(0.62, 0.64, 0.88, 1.0), 1.1)
	)
	tw.tween_interval(1.55)
	tw.tween_callback(func() -> void:
		if _beat == Beat.MINI_SELF_TILT:
			_enter_beat(Beat.WORLD_TILT)
	)


func _switch_to_attic_visuals() -> void:
	_bedroom_pivot.visible = false
	_attic_root.visible = true
	_modulate.color = Color(0.70, 0.74, 0.94, 1.0)
	if _girl_node.get_parent() != _attic_root:
		_girl_node.reparent(_attic_root)
	if _cat_node.get_parent() != _attic_root:
		_cat_node.reparent(_attic_root)
	_girl_node.rotation_degrees = 0.0
	_cat_node.rotation_degrees = 0.0
	_girl_node.scale = Vector2.ONE
	_cat_node.scale = Vector2.ONE
	_girl_node.modulate = Color.WHITE
	_cat_node.modulate = Color.WHITE
	_girl_node.position = Vector2(438.0, 128.0)
	_cat_node.position = Vector2(472.0, 146.0)
	_girl_node.z_index = 18
	_cat_node.z_index = 17
	if _tex.get("cat") != null:
		_cat_sprite.texture = _tex.get("cat")
	var drop := create_tween().set_parallel(true).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	drop.tween_property(_girl_node, "position:y", 198.0, 0.45)
	drop.tween_property(_cat_node, "position:y", 204.0, 0.50)


func _spawn_landing_dust() -> void:
	_dust_puffs.clear()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		_dust_puffs.append({
			"pos": Vector2(444.0 + cos(a) * 14.0, 198.0 + sin(a) * 5.0),
			"vel": Vector2(cos(a) * randf_range(18.0, 44.0), sin(a) * randf_range(4.0, 12.0) - 8.0),
			"life": 1.0,
		})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_beat_t += dt
	_global_t += dt

	if _skip_held:
		_skip_hold_t = minf(_skip_hold_t + dt, SKIP_HOLD_SEC)
		_skip_ring.queue_redraw()
		if _skip_hold_t >= SKIP_HOLD_SEC:
			skip_intro()
			return

	# Subtle idle breathing for characters
	if _beat <= Beat.WAIT_TILT_MINI or _beat >= Beat.ATTIC_LANDING:
		var bob := -1.0 if sin(_global_t * 2.6) > 0.25 else 0.0
		_girl_sprite.position.y = -36.0 + bob
		_cat_sprite.position.y = -14.0 + (0.0 if sin(_global_t * 3.1) > 0.0 else -1.0)

	# Camera lerp + shake
	var k := 1.0 - exp(-5.0 * dt)
	_cam.zoom = _cam.zoom.lerp(Vector2(_cam_zoom_target, _cam_zoom_target), k)
	var shake_off := Vector2.ZERO
	if _shake_t > 0.0:
		_shake_t = maxf(_shake_t - dt, 0.0)
		shake_off = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
	_cam.position = _cam.position.lerp(_cam_target_pos, k) + shake_off

	match _beat:
		Beat.ESTABLISH:
			var pulse := 0.25 + 0.20 * sin(_beat_t * 4.0)
			_box_mat.set_shader_parameter("outline_alpha", pulse)
			if _beat_t >= 2.6:
				_enter_beat(Beat.WAIT_PULL_BOX)
		Beat.WAIT_PULL_BOX:
			_box_mat.set_shader_parameter("outline_alpha", 0.65 + 0.35 * sin(_global_t * 6.0))
			_sunlight_layer.queue_redraw()
		Beat.WAIT_TILT_MINI:
			_mini_mat.set_shader_parameter("outline_alpha", 0.65 + 0.35 * sin(_global_t * 6.0))
		Beat.WORLD_TILT:
			var tilt_deg := sin(_beat_t * 3.1) * 8.0 - _beat_t * 3.8
			_bedroom_pivot.rotation_degrees = clampf(tilt_deg, -15.0, 12.0)
			_step_sliding_props(dt, deg_to_rad(_bedroom_pivot.rotation_degrees))
			if _beat_t >= 2.2:
				_enter_beat(Beat.FLOOR_SPLIT)
		Beat.FLOOR_SPLIT:
			_bedroom_pivot.rotation_degrees = lerpf(_bedroom_pivot.rotation_degrees, -11.0, k)
			_floor_gap = lerpf(_floor_gap, 136.0, 1.0 - exp(-2.8 * dt))
			_floor_crack_fx.queue_redraw()
			_step_sliding_props(dt, deg_to_rad(_bedroom_pivot.rotation_degrees))
			if _beat_t >= 1.45:
				_enter_beat(Beat.FALLING)
		Beat.FALLING:
			_fall_vy += 320.0 * dt
			_fall_y += _fall_vy * dt
			_girl_node.position.y += _fall_vy * dt
			_cat_node.position.y += (_fall_vy * 0.92) * dt
			_girl_node.rotation_degrees += 110.0 * dt
			_cat_node.rotation_degrees -= 140.0 * dt
			_bedroom_pivot.position.y -= _fall_vy * 0.45 * dt
			_bedroom_pivot.scale = _bedroom_pivot.scale.lerp(Vector2(0.55, 0.55), 1.5 * dt)
			_abyss_layer.queue_redraw()
			if _beat_t >= 1.15:
				_fade_rect.color.a = clampf((_beat_t - 1.15) / 0.45, 0.0, 1.0)
			if _beat_t >= 1.65:
				_enter_beat(Beat.ATTIC_LANDING)
		Beat.ATTIC_LANDING:
			_fade_rect.color.a = maxf(0.0, _fade_rect.color.a - dt * 2.8)
			_step_dust(dt)
			if _beat_t >= 1.85:
				_enter_beat(Beat.ATTIC_REVEAL)
		Beat.ATTIC_REVEAL:
			_attic_reveal_flip = minf(_beat_t / 1.4, 1.0)
			_attic_fx.queue_redraw()
			if _beat_t >= 2.1:
				_fade_rect.color.a = clampf((_beat_t - 2.1) / 0.55, 0.0, 1.0)
			if _beat_t >= 2.75:
				_enter_beat(Beat.DONE)


func _step_sliding_props(dt: float, rad: float) -> void:
	for p in _sliding_props:
		p["vx"] = float(p["vx"]) + sin(rad) * 180.0 * dt
		p["pos"] = Vector2(p["pos"]) + Vector2(float(p["vx"]) * dt, absf(sin(rad)) * 18.0 * dt)
	_sliding_props_layer.queue_redraw()


func _step_dust(dt: float) -> void:
	for d in _dust_puffs:
		d["life"] = maxf(float(d["life"]) - dt * 0.85, 0.0)
		d["pos"] = Vector2(d["pos"]) + Vector2(d["vel"]) * dt
	_attic_fx.queue_redraw()


func _input(event: InputEvent) -> void:
	if _beat == Beat.DONE:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_SPACE:
			_skip_held = ke.pressed
			if not _skip_held:
				_skip_hold_t = 0.0
				_skip_ring.queue_redraw()
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				skip_intro()
				return
			if ke.keycode == KEY_E:
				get_viewport().set_input_as_handled()
				if _beat == Beat.WAIT_PULL_BOX:
					trigger_pull_box()
				elif _beat == Beat.WAIT_TILT_MINI:
					trigger_tilt_miniature()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.position.x >= 520.0 and mb.position.y <= 36.0:
			return
		if _beat == Beat.WAIT_PULL_BOX:
			get_viewport().set_input_as_handled()
			trigger_pull_box()
		elif _beat == Beat.WAIT_TILT_MINI:
			get_viewport().set_input_as_handled()
			trigger_tilt_miniature()


func trigger_pull_box() -> bool:
	if _beat != Beat.WAIT_PULL_BOX:
		return false
	_enter_beat(Beat.PULL_AND_OPEN)
	return true


func trigger_tilt_miniature() -> bool:
	if _beat != Beat.WAIT_TILT_MINI:
		return false
	_enter_beat(Beat.MINI_SELF_TILT)
	return true


func skip_intro() -> void:
	if _beat == Beat.DONE:
		return
	_play_sfx("ui", "interact")
	_enter_beat(Beat.DONE)


func _finish_to_attic() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.story_step = 0
		gs.current_room = "attic"
		gs.spawn_tag = ""
		gs.set_objective("Explore the attic.")
	if _skip_to_room_on_finish and get_tree() != null:
		get_tree().change_scene_to_file("res://scenes/Attic.tscn")


func _play_sfx(category: String, clip: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlaySFX"):
		am.PlaySFX(category, clip)


func _draw_abyss() -> void:
	_abyss_layer.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color("#0b0918"))
	if _beat == Beat.FALLING:
		for i in range(18):
			var sx := fmod(float(i * 73 + 29), 640.0)
			var sy := fmod(float(i * 47) - _fall_y * 1.4, 360.0)
			if sy < 0.0:
				sy += 360.0
			_abyss_layer.draw_rect(Rect2(sx, sy, 2.0, 22.0), Color(0.45, 0.50, 0.84, 0.35))


func _draw_bedroom_bg(c: Node2D) -> void:
	var bg: Texture2D = _tex.get("bed_room", null)
	if bg != null:
		c.draw_texture_rect(bg, Rect2(Vector2.ZERO, SCREEN_SIZE), false)
	else:
		c.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color("#d8c2a4"))


func _draw_sunbeams() -> void:
	if _beat >= Beat.MINI_SELF_TILT:
		return
	var alpha := 0.16 if _beat < Beat.WAIT_TILT_MINI else 0.11
	_sunlight_layer.draw_colored_polygon(
		PackedVector2Array([
			Vector2(540.0, 50.0),
			Vector2(592.0, 50.0),
			Vector2(380.0, 310.0),
			Vector2(250.0, 310.0),
		]),
		Color(1.0, 0.92, 0.64, alpha)
	)


func _draw_floor_crack() -> void:
	if _floor_gap <= 0.5:
		return
	var cx := 268.0
	var hw := _floor_gap * 0.5
	_floor_crack_fx.draw_colored_polygon(
		PackedVector2Array([
			Vector2(cx - hw, 146.0),
			Vector2(cx + hw, 146.0),
			Vector2(cx + hw * 1.25, 340.0),
			Vector2(cx - hw * 1.25, 340.0),
		]),
		Color("#0b0918")
	)
	_floor_crack_fx.draw_rect(Rect2(cx - hw - 3.0, 146.0, 4.0, 194.0), Color("#382316"))
	_floor_crack_fx.draw_rect(Rect2(cx + hw - 1.0, 146.0, 4.0, 194.0), Color("#382316"))


func _draw_sliding_props() -> void:
	for p in _sliding_props:
		var pos: Vector2 = p["pos"]
		var sz: Vector2 = p["size"]
		_sliding_props_layer.draw_rect(Rect2(pos - sz * 0.5, sz), Color(p["col"]))
		_sliding_props_layer.draw_rect(Rect2(pos - sz * 0.5, sz), Color("#2b1c14"), false, 1.5)


func _draw_attic_backdrop() -> void:
	_attic_root.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color("#0f0c14"))
	var wt: Texture2D = _tex.get("attic_wall", null)
	if wt != null:
		var x := 20.0
		while x < 620.0:
			var dw := minf(float(wt.get_width()) * 2.0, 620.0 - x)
			_attic_root.draw_texture_rect(wt, Rect2(x, 24.0, dw, 112.0), false, Color(0.84, 0.86, 0.96))
			x += float(wt.get_width()) * 2.0
	var ft: Texture2D = _tex.get("attic_floor", null)
	if ft != null:
		var y := 142.0
		while y < 340.0:
			var x := 20.0
			while x < 620.0:
				var dw := minf(float(ft.get_width()), 620.0 - x)
				var dh := minf(float(ft.get_height()), 340.0 - y)
				_attic_root.draw_texture_rect_region(ft, Rect2(x, y, dw, dh), Rect2(0, 0, dw, dh), Color(0.88, 0.90, 1.02))
				x += float(ft.get_width())
			y += float(ft.get_height())
	# Cold moonlight window beams & dark rafter frame
	_attic_root.draw_rect(Rect2(20.0, 24.0, 600.0, 10.0), Color("#241b2c"))
	_attic_root.draw_rect(Rect2(20.0, 136.0, 600.0, 6.0), Color("#14101a"))


func _draw_attic_dust_and_beams() -> void:
	for d in _dust_puffs:
		var life := float(d["life"])
		if life > 0.0:
			_attic_fx.draw_circle(Vector2(d["pos"]), 5.0 * life + 2.0, Color(0.82, 0.80, 0.78, life * 0.45))
	if _attic_reveal_flip > 0.05:
		_attic_fx.draw_colored_polygon(
			PackedVector2Array([
				Vector2(180.0, 24.0),
				Vector2(280.0, 24.0),
				Vector2(480.0, 320.0),
				Vector2(300.0, 320.0),
			]),
			Color(0.58, 0.66, 0.98, 0.10 * _attic_reveal_flip)
		)


func _draw_skip_ring() -> void:
	var c := Vector2(9.0, 9.0)
	_skip_ring.draw_arc(c, 6.5, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.30), 1.2)
	if _skip_hold_t > 0.0:
		_skip_ring.draw_arc(c, 6.5, -PI * 0.5, -PI * 0.5 + TAU * (_skip_hold_t / SKIP_HOLD_SEC), 24, Color("#ffe28a"), 1.6)
