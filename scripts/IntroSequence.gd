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

# Beat durations (paced for comfortable reading)
const T_ESTABLISH := 4.60
const T_PULL_AND_OPEN := 5.60
const T_MINI_SELF_TILT := 4.20
const T_WORLD_TILT := 3.40
const T_FLOOR_SPLIT := 2.60
const T_FALLING := 1.90
const T_ATTIC_LANDING := 3.20
const T_ATTIC_REVEAL := 4.40
const DLG_CHARS_PER_SEC := 24.0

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
var _bedroom_ysort: Node2D
var _bedroom_sort_entities: Array[Node2D] = []
var _sunlight_layer: Node2D
var _floor_crack_fx: Node2D
var _sliding_props_layer: Node2D
var _sliding_props: Array[Dictionary] = []

var _bed_node: Node2D
var _table_node: Node2D
var _pedestal_node: Node2D
var _dresser_node: Node2D
var _open_box_prop: Node2D

var _box_node: Node2D
var _box_sprite: Sprite2D
var _box_shadow: Sprite2D
var _box_mat: ShaderMaterial
var _mini_node: Node2D
var _mini_sprite: Sprite2D
var _mini_mat: ShaderMaterial

var _girl_node: Node2D
var _girl_sprite: Sprite2D
var _cat_node: Node2D
var _cat_sprite: Sprite2D

# Overworld Pokemon-style pixel emote bubbles ("!", "?", "!!", "...")
var _girl_emote_node: Node2D
var _cat_emote_node: Node2D
var _girl_emote: String = ""
var _girl_emote_t: float = 0.0
var _cat_emote: String = ""
var _cat_emote_t: float = 0.0
var _establish_spotted: bool = false
var _girl_walking: bool = false
var _cat_walking: bool = false
var _walk_dust_puffs: Array[Dictionary] = []
var _walk_dust_fx: Node2D

# Act 4 Attic stage (mirrors Attic.gd + AtticClutter.gd + RoomBase upside-down flip)
var _attic_pivot: Node2D
var _attic_world: Node2D
var _attic_backdrop: Node2D
var _attic_wall_decor: Node2D
var _attic_ysort: Node2D
var _attic_sort_entities: Array[Node2D] = []
var _attic_fx: Node2D
var _dust_puffs: Array[Dictionary] = []

# Old-Pokemon Key-Item / Inspect Modal Card (pure pixel sprites at crisp integer scale)
var _card_layer: CanvasLayer
var _card_dimmer: ColorRect
var _card_panel: PanelContainer
var _card_style: StyleBoxFlat
var _card_title: Label
var _card_canvas: Control
var _card_active: bool = false
var _card_mode: String = "" # "unbox" | "tilt"
var _card_t: float = 0.0
var _card_flash: float = 0.0
var _card_box_open_sfx_done: bool = false
var _card_mini_lift_sfx_done: bool = false
var _card_tilt_sfx_done: bool = false

# Lighting, Camera & Classic RPG HUD
var _modulate: CanvasModulate
var _cam: Camera2D
var _hud: CanvasLayer
var _wipe_fx: Control
var _wipe_open_p: float = 0.0
var _shutter_close_p: float = 0.0
var _fade_alpha: float = 1.0
var _title_lbl: Label

var _dlg_panel: PanelContainer
var _dlg_portrait: TextureRect
var _dlg_speaker_bg: ColorRect
var _dlg_speaker_lbl: Label
var _dlg_text_lbl: Label
var _dlg_cursor: Label
var _dlg_full_text: String = ""
var _dlg_chars_shown: float = 0.0

var _prompt_pill: PanelContainer
var _prompt_lbl: Label
var _event_panel: PanelContainer
var _event_lbl: Label
var _event_hide_t: float = 0.0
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
var _attic_flip_progress: float = 0.0
var _attic_flip_rumble_done: bool = false
var _attic_slam_done: bool = false


func _ready() -> void:
	_load_assets()
	_build_abyss_background()
	_build_bedroom_stage()
	_build_attic_stage()
	_build_characters()
	_build_pokemon_item_card()
	_build_camera_and_lighting()
	_build_hud()

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlayMusic"):
		am.PlayMusic("intro_calm")
	else:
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
		"attic_wall": "res://assets/attic/wall.png",
		"attic_floor": "res://assets/attic/floor_wood.png",
		"cobweb_0": "res://assets/attic/cobweb_0.png",
		"cobweb_1": "res://assets/attic/cobweb_1.png",
		"holder": "res://assets/attic/holder.png",
		"broom": "res://assets/attic/broom_0.png",
		"dust_pile": "res://assets/attic/dust_pile.png",
		"box_open": "res://assets/attic/box_open.png",
		"box_stack": "res://assets/attic/box_stack.png",
	}
	for k in paths.keys():
		var t := Player._load_tex(String(paths[k]))
		if t == null:
			_missing_assets.append(String(paths[k]))
		_tex[k] = t

	_tex["pedestal"] = _make_pedestal_tex()
	_tex["box_closed"] = _extract_top_cardboard_box()
	_tex["box_open_padded"] = _make_padded_tex(_tex.get("box_open"), 3)
	_tex["mini_glass_cube"] = _make_miniature_glass_tex()
	_tex["girl_portrait"] = _crop_portrait(_tex.get("girl"), Rect2i(1, 1, 29, 29))


func _make_padded_tex(tex: Texture2D, pad: int = 3) -> Texture2D:
	if tex == null:
		return null
	var src := tex.get_image()
	if src == null or src.is_empty():
		return tex
	var padded := Image.create(src.get_width() + pad * 2, src.get_height() + pad * 2, false, Image.FORMAT_RGBA8)
	padded.blit_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(pad, pad))
	return ImageTexture.create_from_image(padded)


func _crop_portrait(tex: Texture2D, region: Rect2i) -> Texture2D:
	if tex == null:
		return null
	var src := tex.get_image()
	if src == null or src.is_empty():
		return tex
	var w := mini(region.size.x, src.get_width() - region.position.x)
	var h := mini(region.size.y, src.get_height() - region.position.y)
	if w <= 0 or h <= 0:
		return tex
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.blit_rect(src, Rect2i(region.position, Vector2i(w, h)), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)


func _extract_top_cardboard_box() -> Texture2D:
	# Cleanly extracts the top hand-drawn taped cardboard box from assets/attic/box_stack.png
	var stack_tex: Texture2D = _tex.get("box_stack", null)
	if stack_tex == null:
		return _make_padded_tex(_tex.get("box_open"), 3)
	var src := stack_tex.get_image()
	if src == null or src.is_empty() or src.get_width() < 42 or src.get_height() < 28:
		return _make_padded_tex(stack_tex, 2)
	var out := Image.create(32, 28, false, Image.FORMAT_RGBA8)
	var border := Color("#2e1b0f")
	for x in range(9, 40):
		var max_y: int
		if x <= 22:
			max_y = int(roundf(19.6 + 0.54 * float(x - 9)))
		else:
			max_y = int(roundf(26.6 - 0.53 * float(x - 22)))
		for y in range(0, mini(max_y + 1, 28)):
			var px := src.get_pixel(x, y)
			if px.a > 0.1:
				out.set_pixel(x - 8, y, border if y == max_y else px)
	return _make_padded_tex(ImageTexture.create_from_image(out), 2)


func _make_pedestal_tex() -> Texture2D:
	# Lower wooden double-door base of miniature_showcase.png (y = 62..96)
	var full: Texture2D = _tex.get("showcase", null)
	if full == null:
		return Player._create_placeholder_tex(62, 34, Color("#b9844e"))
	var src := full.get_image()
	if src == null or src.is_empty() or src.get_height() < 96:
		return full
	var crop := Image.create(src.get_width(), 34, false, Image.FORMAT_RGBA8)
	crop.blit_rect(src, Rect2i(0, 62, src.get_width(), 34), Vector2i.ZERO)
	return ImageTexture.create_from_image(crop)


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
	bg.name = "BedroomBackdrop"
	bg.z_index = -10
	bg.draw.connect(_draw_bedroom_bg.bind(bg))
	_bedroom_world.add_child(bg)

	_floor_crack_fx = Node2D.new()
	_floor_crack_fx.z_index = -5
	_floor_crack_fx.draw.connect(_draw_floor_crack)
	_bedroom_world.add_child(_floor_crack_fx)

	_walk_dust_fx = Node2D.new()
	_walk_dust_fx.z_index = 270
	_walk_dust_fx.draw.connect(_draw_walk_dust)
	_bedroom_world.add_child(_walk_dust_fx)

	_bedroom_ysort = Node2D.new()
	_bedroom_ysort.name = "YSortLayer"
	_bedroom_ysort.z_index = 0
	_bedroom_world.add_child(_bedroom_ysort)

	_sunlight_layer = Node2D.new()
	_sunlight_layer.z_index = 395
	_sunlight_layer.draw.connect(_draw_sunbeams)
	_bedroom_world.add_child(_sunlight_layer)

	# Exact floor furniture matching Bedroom.gd & RoomBase.gd ROOM_FURNITURE_DB:
	_bed_node = _make_room_prop("Bed", _tex.get("bed"), Vector2(192.0, 216.0), Vector2(103.0, 128.0))
	_table_node = _make_room_prop("Nightstand", _tex.get("drawer"), Vector2(276.0, 166.0), Vector2(43.0, 50.0))
	var lamp_spr := Sprite2D.new()
	lamp_spr.name = "TableLamp"
	lamp_spr.texture = _tex.get("lamp")
	lamp_spr.position = Vector2(0.0, -48.0)
	lamp_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_table_node.add_child(lamp_spr)

	_pedestal_node = _make_room_prop("WoodenTable", _tex.get("pedestal"), Vector2(346.0, 188.0), Vector2(62.0, 34.0))
	_dresser_node = _make_room_prop("Dresser", _tex.get("dresser"), Vector2(562.0, 176.0), Vector2(119.0, 70.0))

	# Hand-drawn dusty cardboard box peeking from under the right edge of bed
	_box_node = Node2D.new()
	_box_node.name = "DustyBox"
	_box_node.position = Vector2(236.0, 220.0)
	_box_shadow = Sprite2D.new()
	_box_shadow.texture = Player._create_oval_shadow_tex(28, 8, 0.28)
	_box_node.add_child(_box_shadow)
	_box_mat = _make_outline_mat(Color("#ffe070"))
	_box_sprite = Sprite2D.new()
	_box_sprite.texture = _tex.get("box_closed")
	_box_sprite.position = Vector2(0.0, -10.0)
	_box_sprite.scale = Vector2(0.86, 0.86)
	_box_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box_sprite.material = _box_mat
	_box_node.add_child(_box_sprite)
	_bedroom_ysort.add_child(_box_node)
	_bedroom_sort_entities.append(_box_node)

	# Opened cardboard box resting beside the wooden pedestal once opened
	_open_box_prop = Node2D.new()
	_open_box_prop.name = "OpenedBoxBesideTable"
	_open_box_prop.position = Vector2(386.0, 194.0)
	_open_box_prop.visible = false
	var ob_shad := Sprite2D.new()
	ob_shad.texture = Player._create_oval_shadow_tex(28, 8, 0.24)
	_open_box_prop.add_child(ob_shad)
	var ob_spr := Sprite2D.new()
	ob_spr.texture = _tex.get("box_open_padded")
	ob_spr.position = Vector2(0.0, -12.0)
	ob_spr.scale = Vector2(0.68, 0.68)
	ob_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_open_box_prop.add_child(ob_spr)
	_bedroom_ysort.add_child(_open_box_prop)
	_bedroom_sort_entities.append(_open_box_prop)

	# Glass miniature seated cleanly atop the (346, 188) wooden pedestal (matches miniature_showcase.png)
	_mini_node = Node2D.new()
	_mini_node.name = "GlassMiniature"
	_mini_node.position = Vector2(346.0, 189.0)
	_mini_node.visible = false
	_mini_mat = _make_outline_mat(Color("#84e6ff"))
	_mini_sprite = Sprite2D.new()
	_mini_sprite.texture = _tex.get("mini_glass_cube")
	_mini_sprite.position = Vector2(0.0, -52.0)
	_mini_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mini_sprite.material = _mini_mat
	_mini_node.add_child(_mini_sprite)
	_bedroom_ysort.add_child(_mini_node)
	_bedroom_sort_entities.append(_mini_node)

	_sliding_props_layer = Node2D.new()
	_sliding_props_layer.z_index = 260
	_sliding_props_layer.draw.connect(_draw_sliding_props)
	_bedroom_world.add_child(_sliding_props_layer)
	_sliding_props = [
		{"pos": Vector2(142.0, 246.0), "size": Vector2(16.0, 9.0), "col": Color("#e8dcc2"), "vx": 0.0},
		{"pos": Vector2(418.0, 212.0), "size": Vector2(13.0, 7.0), "col": Color("#9c4f43"), "vx": 0.0},
		{"pos": Vector2(446.0, 230.0), "size": Vector2(11.0, 7.0), "col": Color("#4a6b8c"), "vx": 0.0},
		{"pos": Vector2(286.0, 268.0), "size": Vector2(15.0, 8.0), "col": Color("#6d8f5e"), "vx": 0.0},
	]


func _make_room_prop(pname: String, tex: Texture2D, bottom_pos: Vector2, fallback_sz: Vector2) -> Node2D:
	var n := Node2D.new()
	n.name = pname
	n.position = bottom_pos
	var sz := tex.get_size() if tex != null else fallback_sz
	var shad := Sprite2D.new()
	shad.texture = Player._create_oval_shadow_tex(maxi(8, int(roundf(sz.x * 0.86))), 10, 0.25)
	n.add_child(shad)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.position = Vector2(0.0, -sz.y * 0.5)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.add_child(spr)
	_bedroom_ysort.add_child(n)
	_bedroom_sort_entities.append(n)
	return n


func _build_attic_stage() -> void:
	# Exact Attic.gd + AtticClutter.gd layout + Distortion-World flip into Attic.tscn
	_attic_pivot = Node2D.new()
	_attic_pivot.name = "AtticRevealStage"
	_attic_pivot.position = CENTER
	_attic_pivot.visible = false
	add_child(_attic_pivot)

	_attic_world = Node2D.new()
	_attic_world.name = "AtticWorld"
	_attic_world.position = -CENTER
	_attic_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_attic_pivot.add_child(_attic_world)

	_attic_backdrop = Node2D.new()
	_attic_backdrop.name = "AtticBackdrop"
	_attic_backdrop.z_index = -10
	_attic_backdrop.draw.connect(_draw_attic_backdrop)
	_attic_world.add_child(_attic_backdrop)

	_attic_wall_decor = Node2D.new()
	_attic_wall_decor.name = "WallDecorLayer"
	_attic_wall_decor.z_index = -5
	_attic_world.add_child(_attic_wall_decor)

	var holder := Sprite2D.new()
	holder.name = "WallHolderSprite"
	holder.texture = _tex.get("holder")
	holder.position = Vector2(64.0, 96.0)
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_attic_wall_decor.add_child(holder)

	for web_spec in [
		{"tex": "cobweb_0", "pos": Vector2(22.0, 24.0), "flip_x": false},
		{"tex": "cobweb_1", "pos": Vector2(566.0, 24.0), "flip_x": true},
		{"tex": "cobweb_1", "pos": Vector2(22.0, 294.0), "flip_x": false},
		{"tex": "cobweb_0", "pos": Vector2(564.0, 294.0), "flip_x": true},
	]:
		var wt: Texture2D = _tex.get(String(web_spec["tex"]), null)
		if wt == null:
			continue
		var ws := Sprite2D.new()
		ws.texture = wt
		ws.centered = false
		ws.position = web_spec["pos"]
		ws.flip_h = bool(web_spec["flip_x"])
		ws.modulate = Color(1.0, 1.0, 1.0, 0.72)
		ws.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_attic_wall_decor.add_child(ws)

	_attic_ysort = Node2D.new()
	_attic_ysort.name = "YSortLayer"
	_attic_ysort.z_index = 0
	_attic_world.add_child(_attic_ysort)

	var broom_node := Node2D.new()
	broom_node.name = "WorldBroom"
	broom_node.position = Vector2(566.0, 212.0)
	var bsh := Sprite2D.new()
	bsh.texture = Player._create_oval_shadow_tex(22, 8, 0.25)
	broom_node.add_child(bsh)
	var bsp := Sprite2D.new()
	bsp.texture = _tex.get("broom")
	bsp.position = Vector2(0.0, -22.0)
	bsp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	broom_node.add_child(bsp)
	_attic_ysort.add_child(broom_node)
	_attic_sort_entities.append(broom_node)

	var dust_node := Node2D.new()
	dust_node.name = "DustHeap"
	dust_node.position = Vector2(246.0, 212.0)
	var dt_tex: Texture2D = _tex.get("dust_pile")
	var d_shad := Sprite2D.new()
	d_shad.texture = Player._create_oval_shadow_tex(54, 10, 0.22)
	dust_node.add_child(d_shad)
	var d_spr := Sprite2D.new()
	d_spr.texture = dt_tex
	if dt_tex != null and dt_tex.get_width() > 0:
		var ds := 64.0 / float(dt_tex.get_width())
		d_spr.scale = Vector2(ds, ds)
		d_spr.position = Vector2(0.0, -float(dt_tex.get_height()) * ds * 0.5)
	d_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dust_node.add_child(d_spr)
	_attic_ysort.add_child(dust_node)
	_attic_sort_entities.append(dust_node)

	var clutter := AtticClutter.new()
	var reserved: Array[Vector2] = [Vector2(566.0, 212.0), Vector2(64.0, 152.0), Vector2(246.0, 212.0)]
	clutter.generate(_attic_ysort, _attic_wall_decor, Vector2(438.0, 198.0), Vector2(500.0, 176.0), reserved)
	for cn in clutter.get_sortable_nodes():
		_attic_sort_entities.append(cn)
	clutter.free()

	_attic_fx = Node2D.new()
	_attic_fx.z_index = 395
	_attic_fx.draw.connect(_draw_attic_dust_and_beams)
	_attic_world.add_child(_attic_fx)


func _build_characters() -> void:
	_girl_node = Node2D.new()
	_girl_node.name = "GirlActor"
	_girl_node.position = Vector2(332.0, 216.0)
	var gshad := Sprite2D.new()
	gshad.texture = Player._create_oval_shadow_tex(22, 9, 0.34)
	_girl_node.add_child(gshad)
	_girl_sprite = Sprite2D.new()
	_girl_sprite.texture = _tex.get("girl")
	_girl_sprite.position = Vector2(0.0, -38.0)
	_girl_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_girl_node.add_child(_girl_sprite)

	_girl_emote_node = Node2D.new()
	_girl_emote_node.position = Vector2(0.0, -88.0)
	_girl_emote_node.z_index = 400
	_girl_emote_node.visible = false
	_girl_emote_node.draw.connect(_draw_emote_bubble.bind(_girl_emote_node, true))
	_girl_node.add_child(_girl_emote_node)

	_bedroom_ysort.add_child(_girl_node)
	_bedroom_sort_entities.append(_girl_node)

	_cat_node = Node2D.new()
	_cat_node.name = "CatActor"
	_cat_node.position = Vector2(364.0, 222.0)
	var cshad := Sprite2D.new()
	cshad.texture = Player._create_oval_shadow_tex(20, 7, 0.28)
	_cat_node.add_child(cshad)
	_cat_sprite = Sprite2D.new()
	_cat_sprite.texture = _tex.get("cat")
	_cat_sprite.position = Vector2(0.0, -15.0)
	_cat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cat_node.add_child(_cat_sprite)

	_cat_emote_node = Node2D.new()
	_cat_emote_node.position = Vector2(0.0, -40.0)
	_cat_emote_node.z_index = 400
	_cat_emote_node.visible = false
	_cat_emote_node.draw.connect(_draw_emote_bubble.bind(_cat_emote_node, false))
	_cat_node.add_child(_cat_emote_node)

	_bedroom_ysort.add_child(_cat_node)
	_bedroom_sort_entities.append(_cat_node)


func _build_pokemon_item_card() -> void:
	# Classic FireRed/Emerald Key-Item showcase window using ONLY real game pixel sprites
	_card_layer = CanvasLayer.new()
	_card_layer.name = "PokemonItemCardLayer"
	_card_layer.layer = 12
	add_child(_card_layer)

	_card_dimmer = ColorRect.new()
	_card_dimmer.position = Vector2.ZERO
	_card_dimmer.size = SCREEN_SIZE
	_card_dimmer.color = Color(0.04, 0.03, 0.08, 0.0)
	_card_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_dimmer.visible = false
	_card_layer.add_child(_card_dimmer)

	_card_panel = PanelContainer.new()
	_card_panel.size = Vector2(246.0, 144.0)
	_card_panel.position = Vector2((640.0 - 246.0) * 0.5, 92.0)
	_card_panel.pivot_offset = Vector2(123.0, 72.0)
	_card_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_card_panel.visible = false

	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color("#faf6eb")
	_card_style.border_color = Color("#2b2d38")
	_card_style.set_border_width_all(3)
	_card_style.set_corner_radius_all(6)
	_card_panel.add_theme_stylebox_override("panel", _card_style)
	_card_layer.add_child(_card_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_card_panel.add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	margin.add_child(v)

	_card_title = Label.new()
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title.add_theme_font_size_override("font_size", 9)
	_card_title.add_theme_color_override("font_color", Color("#3a2b1d"))
	v.add_child(_card_title)

	_card_canvas = Control.new()
	_card_canvas.custom_minimum_size = Vector2(224.0, 108.0)
	_card_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_card_canvas.draw.connect(_draw_item_card)
	v.add_child(_card_canvas)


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

	_wipe_fx = Control.new()
	_wipe_fx.position = Vector2.ZERO
	_wipe_fx.size = SCREEN_SIZE
	_wipe_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe_fx.draw.connect(_draw_screen_wipes)
	_hud.add_child(_wipe_fx)

	_title_lbl = Label.new()
	_title_lbl.position = Vector2(80.0, 22.0)
	_title_lbl.size = Vector2(480.0, 22.0)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 13)
	_title_lbl.add_theme_color_override("font_color", Color("#ffe4a8"))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.08, 0.9))
	_title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_title_lbl.text = "THE BUTTERFLY EFFECT"
	_hud.add_child(_title_lbl)

	# Bold top-center event callout announcing dramatic changes as they happen
	_event_panel = PanelContainer.new()
	_event_panel.position = Vector2(56.0, 26.0)
	_event_panel.size = Vector2(528.0, 32.0)
	_event_panel.pivot_offset = Vector2(264.0, 16.0)
	_event_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_panel.visible = false
	var es := StyleBoxFlat.new()
	es.bg_color = Color(0.06, 0.04, 0.11, 0.88)
	es.border_color = Color("#ffcf66")
	es.set_border_width_all(2)
	es.set_corner_radius_all(5)
	_event_panel.add_theme_stylebox_override("panel", es)
	_hud.add_child(_event_panel)

	var bold_font := SystemFont.new()
	bold_font.font_names = PackedStringArray(["Arial Black", "Helvetica Neue", "DejaVu Sans"])
	bold_font.font_weight = 900

	_event_lbl = Label.new()
	_event_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_lbl.add_theme_font_override("font", bold_font)
	_event_lbl.add_theme_font_size_override("font_size", 13)
	_event_lbl.add_theme_color_override("font_color", Color("#ffe680"))
	_event_lbl.add_theme_color_override("font_outline_color", Color("#080510"))
	_event_lbl.add_theme_constant_override("outline_size", 4)
	_event_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_event_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_event_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_event_panel.add_child(_event_lbl)

	# Prompt pill cleanly above the Pokemon dialogue window
	_prompt_pill = PanelContainer.new()
	_prompt_pill.position = Vector2(132.0, 248.0)
	_prompt_pill.size = Vector2(376.0, 22.0)
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.visible = false
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.11, 0.13, 0.20, 0.94)
	ps.border_color = Color("#ffd966")
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(4)
	_prompt_pill.add_theme_stylebox_override("panel", ps)
	_hud.add_child(_prompt_pill)

	_prompt_lbl = Label.new()
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 9)
	_prompt_lbl.add_theme_color_override("font_color", Color("#ffe87d"))
	_prompt_pill.add_child(_prompt_lbl)

	# Classic Pokemon GBA/DS bottom RPG Dialogue Box with Girl/Cat pixel portrait
	_dlg_panel = PanelContainer.new()
	_dlg_panel.position = Vector2(28.0, 276.0)
	_dlg_panel.size = Vector2(584.0, 68.0)
	_dlg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color("#faf6eb")
	ds.border_color = Color("#2c2838")
	ds.set_border_width_all(3)
	ds.set_corner_radius_all(6)
	ds.content_margin_left = 10
	ds.content_margin_right = 10
	ds.content_margin_top = 6
	ds.content_margin_bottom = 6
	_dlg_panel.add_theme_stylebox_override("panel", ds)
	_hud.add_child(_dlg_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	_dlg_panel.add_child(hbox)

	var port_frame := PanelContainer.new()
	port_frame.custom_minimum_size = Vector2(50.0, 50.0)
	var pfs := StyleBoxFlat.new()
	pfs.bg_color = Color("#ebe2cd")
	pfs.border_color = Color("#4a6482")
	pfs.set_border_width_all(2)
	pfs.set_corner_radius_all(4)
	port_frame.add_theme_stylebox_override("panel", pfs)
	hbox.add_child(port_frame)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.texture = _tex.get("girl_portrait")
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	port_frame.add_child(_dlg_portrait)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 3)
	hbox.add_child(text_col)

	var header := HBoxContainer.new()
	text_col.add_child(header)

	_dlg_speaker_bg = ColorRect.new()
	_dlg_speaker_bg.custom_minimum_size = Vector2(54.0, 14.0)
	_dlg_speaker_bg.color = Color("#c84d3b")
	header.add_child(_dlg_speaker_bg)

	_dlg_speaker_lbl = Label.new()
	_dlg_speaker_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dlg_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_speaker_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dlg_speaker_lbl.add_theme_font_size_override("font_size", 8)
	_dlg_speaker_lbl.add_theme_color_override("font_color", Color.WHITE)
	_dlg_speaker_bg.add_child(_dlg_speaker_lbl)

	var bottom_row := HBoxContainer.new()
	bottom_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_col.add_child(bottom_row)

	_dlg_text_lbl = Label.new()
	_dlg_text_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text_lbl.add_theme_font_size_override("font_size", 10)
	_dlg_text_lbl.add_theme_color_override("font_color", Color("#282430"))
	bottom_row.add_child(_dlg_text_lbl)

	_dlg_cursor = Label.new()
	_dlg_cursor.text = "v"
	_dlg_cursor.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_dlg_cursor.add_theme_font_size_override("font_size", 9)
	_dlg_cursor.add_theme_color_override("font_color", Color("#d64538"))
	bottom_row.add_child(_dlg_cursor)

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


func _say(speaker: String, text: String) -> void:
	if text.is_empty():
		_dlg_panel.visible = false
		return
	_dlg_panel.visible = true
	_dlg_speaker_lbl.text = speaker.to_upper()
	_dlg_speaker_bg.color = Color("#c84d3b") if speaker == "Girl" else Color("#3c648e")
	if speaker == "Cat":
		_dlg_portrait.texture = _tex.get("cat")
	else:
		_dlg_portrait.texture = _tex.get("girl_portrait")
	_dlg_full_text = text
	_dlg_chars_shown = 0.0
	_dlg_text_lbl.text = ""


func _set_event_banner(text: String, accent: Color = Color("#ffe680"), hold_sec: float = 2.6) -> void:
	if text.is_empty():
		_event_panel.visible = false
		_event_hide_t = 0.0
		return
	var sb := _event_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = accent
	_event_lbl.add_theme_color_override("font_color", accent)
	_event_lbl.text = text.to_upper()
	_event_hide_t = hold_sec
	_event_panel.visible = true
	_event_panel.modulate.a = 1.0
	_event_panel.scale = Vector2(1.14, 1.14)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_event_panel, "scale", Vector2.ONE, 0.22)


func _show_emote(target: String, sym: String, duration: float = 0.9) -> void:
	if target == "girl":
		_girl_emote = sym
		_girl_emote_t = duration
		_girl_emote_node.visible = true
		_girl_emote_node.scale = Vector2(0.4, 0.4)
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_girl_emote_node, "scale", Vector2.ONE, 0.20)
		_girl_emote_node.queue_redraw()
	else:
		_cat_emote = sym
		_cat_emote_t = duration
		_cat_emote_node.visible = true
		_cat_emote_node.scale = Vector2(0.4, 0.4)
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_cat_emote_node, "scale", Vector2.ONE, 0.20)
		_cat_emote_node.queue_redraw()


func _open_item_card(mode: String, title: String) -> void:
	_card_active = true
	_card_mode = mode
	_card_t = 0.0
	_card_flash = 0.0
	_card_title.text = title
	if mode == "unbox":
		_card_style.bg_color = Color("#faf6eb")
		_card_style.border_color = Color("#2b2d38")
		_card_title.add_theme_color_override("font_color", Color("#3a2b1d"))
	else:
		_card_style.bg_color = Color("#f6f2e8")
		_card_style.border_color = Color("#34506b")
		_card_title.add_theme_color_override("font_color", Color("#1e2d42"))
	_card_dimmer.visible = true
	_card_dimmer.color.a = 0.52
	_card_panel.visible = true
	_card_panel.scale = Vector2(0.75, 0.75)
	_card_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_panel, "scale", Vector2.ONE, 0.24)
	tw.tween_property(_card_panel, "modulate:a", 1.0, 0.18)
	_card_canvas.queue_redraw()


func _close_item_card() -> void:
	_card_active = false
	_card_mode = ""
	_card_dimmer.visible = false
	_card_panel.visible = false


func _enter_beat(new_beat: int) -> void:
	_beat = new_beat
	_beat_t = 0.0
	_prompt_pill.visible = false
	_box_mat.set_shader_parameter("outline_alpha", 0.0)
	_mini_mat.set_shader_parameter("outline_alpha", 0.0)

	match _beat:
		Beat.ESTABLISH:
			_close_item_card()
			_set_event_banner("")
			_establish_spotted = false
			_cam_zoom_target = 1.02
			_cam_target_pos = Vector2(316.0, 180.0)
			_say("Girl", "A quiet afternoon in my room... Wait, what's that box peeking under the bed?")
			var open_tw := create_tween()
			open_tw.tween_method(func(v: float) -> void:
				_wipe_open_p = v
				_fade_alpha = 1.0 - v
				_wipe_fx.queue_redraw()
			, 0.0, 1.0, 0.72)
			var title_tw := create_tween()
			title_tw.tween_interval(1.3)
			title_tw.tween_property(_title_lbl, "modulate:a", 0.0, 0.8)

		Beat.WAIT_PULL_BOX:
			_close_item_card()
			_girl_walking = false
			_cat_walking = false
			_cam_zoom_target = 1.24
			_cam_target_pos = Vector2(248.0, 198.0)
			_prompt_pill.visible = true
			_prompt_lbl.text = "[E] or Click to pull out the dusty box"

		Beat.PULL_AND_OPEN:
			_play_sfx("ui", "interact")
			_card_box_open_sfx_done = false
			_card_mini_lift_sfx_done = false
			_say("Girl", "Let me pull this old box out and set it on the table...")
			_run_overworld_box_carry()

		Beat.WAIT_TILT_MINI:
			_close_item_card()
			_girl_walking = false
			_cat_walking = false
			_box_node.visible = false
			_open_box_prop.visible = true
			_mini_node.visible = true
			_girl_node.position = Vector2(316.0, 198.0)
			_cat_node.position = Vector2(374.0, 204.0)
			_cat_sprite.flip_h = false
			_show_emote("cat", "?", 1.1)
			_cam_zoom_target = 1.40
			_cam_target_pos = Vector2(344.0, 162.0)
			_prompt_pill.visible = true
			_prompt_lbl.text = "[E] or Click to examine & gently tilt the miniature"
			_say("Girl", "Inside was a glass replica of my room! Look how detailed it is...")

		Beat.MINI_SELF_TILT:
			_card_tilt_sfx_done = false
			_play_sfx("story", "chit_shimmer")
			_open_item_card("tilt", "GLASS MINIATURE")
			_say("Girl", "Let's nudge one tiny corner...")

		Beat.WORLD_TILT:
			_close_item_card()
			_sunlight_layer.queue_redraw()
			_modulate.color = Color(0.62, 0.65, 0.88, 1.0)
			_cam_zoom_target = 1.02
			_cam_target_pos = CENTER
			_show_emote("girl", "!!", 1.2)
			_show_emote("cat", "!!", 1.2)
			if _tex.get("cat_scared") != null:
				_cat_sprite.texture = _tex.get("cat_scared")
			_set_event_banner("THE ENTIRE ROOM IS TILTING!", Color("#ffae6e"), 2.2)
			_say("Girl", "Wait—everything in the bedroom is tilting with it! Hold on!")

		Beat.FLOOR_SPLIT:
			_set_event_banner("THE FLOORBOARDS ARE SPLITTING OPEN!", Color("#ff7272"), 1.6)
			_say("Girl", "The floorboards are tearing apart beneath our feet—!")
			var sa := get_node_or_null("/root/StoryAudio")
			if sa != null and sa.has_method("on_floor_gives_way"):
				sa.on_floor_gives_way()
			_shake_t = 0.65
			_shake_amp = 4.0

		Beat.FALLING:
			_close_item_card()
			_set_event_banner("FALLING INTO THE DARKNESS!", Color("#b5a8ff"), 1.7)
			_cam_zoom_target = 1.04
			_cam_target_pos = CENTER
			_say("Girl", "Aaah—!")
			_fall_vy = 28.0
			_bedroom_sort_entities.erase(_girl_node)
			_bedroom_sort_entities.erase(_cat_node)
			_girl_node.reparent(self)
			_girl_node.z_index = 18
			_cat_node.reparent(self)
			_cat_node.z_index = 17

		Beat.ATTIC_LANDING:
			_switch_to_attic_visuals()
			_play_sfx("world", "knock")
			var sa := get_node_or_null("/root/StoryAudio")
			if sa != null and sa.has_method("on_floor_gives_way"):
				sa.on_floor_gives_way()
			_shake_t = 0.45
			_shake_amp = 4.2
			_spawn_landing_dust()
			_show_emote("girl", "...", 0.9)
			_show_emote("cat", "?", 1.1)
			_cam_zoom_target = 1.32
			_cam_target_pos = Vector2(444.0, 186.0)
			_set_event_banner("LANDED IN THE ABANDONED ATTIC!", Color("#ffe08a"), 2.1)
			_say("Girl", "Oof... Did we fall into the abandoned attic?")

		Beat.ATTIC_REVEAL:
			_cam_zoom_target = 1.0
			_cam_target_pos = CENTER
			_attic_flip_rumble_done = false
			_attic_slam_done = false
			_show_emote("girl", "!!", 1.2)
			_set_event_banner("GRAVITY JUST FLIPPED UPSIDE DOWN!", Color("#7ee8ff"), 3.2)
			_say("Girl", "Wait... gravity just flipped—the whole attic is upside down!")

		Beat.DONE:
			_close_item_card()
			_finish_to_attic()


func _run_overworld_box_carry() -> void:
	# Pure sprite choreography synced frame-for-frame: step to box -> pull out -> carry to table -> open item card!
	_girl_walking = true
	_cat_walking = true
	var gtw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	gtw.tween_property(_girl_node, "position", Vector2(246.0, 224.0), 0.34)
	gtw.tween_interval(0.16)
	gtw.tween_callback(func() -> void: _girl_sprite.flip_h = true)
	gtw.tween_property(_girl_node, "position", Vector2(320.0, 198.0), 0.74)
	gtw.tween_callback(func() -> void:
		_girl_walking = false
		_cat_walking = false
		_cat_sprite.flip_h = false
	)

	var ctw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ctw.tween_interval(0.42)
	ctw.tween_callback(func() -> void: _cat_sprite.flip_h = true)
	ctw.tween_property(_cat_node, "position", Vector2(374.0, 204.0), 0.82)
	ctw.tween_callback(func() -> void: _cat_sprite.flip_h = false)

	var btw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	btw.tween_property(_box_node, "position", Vector2(246.0, 224.0), 0.34)
	btw.tween_callback(func() -> void:
		_spawn_walk_dust(Vector2(242.0, 224.0), 6)
		if _box_shadow != null:
			_box_shadow.visible = false
	)
	btw.tween_property(_box_sprite, "position", Vector2(0.0, -56.0), 0.16)
	btw.tween_property(_box_node, "position", Vector2(320.0, 198.0), 0.74)
	btw.tween_callback(func() -> void:
		_box_sprite.position = Vector2(0.0, -36.0)
	)
	btw.tween_property(_box_node, "position", Vector2(346.0, 189.0), 0.22)
	btw.tween_callback(func() -> void:
		if _beat == Beat.PULL_AND_OPEN:
			_say("Girl", "Okay, let's see what was hidden inside...")
			_open_item_card("unbox", "OLD DUSTY BOX")
	)


func _switch_to_attic_visuals() -> void:
	_bedroom_pivot.visible = false
	_attic_pivot.visible = true
	_attic_pivot.scale = Vector2(1.0, 1.0)
	_attic_pivot.rotation_degrees = 0.0
	_attic_flip_progress = 0.0
	_shutter_close_p = 0.0
	_wipe_fx.queue_redraw()
	_modulate.color = Color(0.78, 0.82, 0.96, 1.0)

	_girl_node.reparent(_attic_ysort)
	_cat_node.reparent(_attic_ysort)
	if not _attic_sort_entities.has(_girl_node):
		_attic_sort_entities.append(_girl_node)
	if not _attic_sort_entities.has(_cat_node):
		_attic_sort_entities.append(_cat_node)

	_girl_node.rotation_degrees = 0.0
	_cat_node.rotation_degrees = 0.0
	_girl_node.scale = Vector2.ONE
	_cat_node.scale = Vector2.ONE
	_girl_node.modulate = Color.WHITE
	_cat_node.modulate = Color.WHITE
	_girl_node.position = Vector2(438.0, 118.0)
	_cat_node.position = Vector2(472.0, 134.0)
	if _tex.get("cat") != null:
		_cat_sprite.texture = _tex.get("cat")

	var drop := create_tween().set_parallel(true).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	drop.tween_property(_girl_node, "position:y", 198.0, 0.45)
	drop.tween_property(_cat_node, "position:y", 204.0, 0.50)


func _spawn_landing_dust() -> void:
	_dust_puffs.clear()
	for i in range(18):
		var a := TAU * float(i) / 18.0
		_dust_puffs.append({
			"pos": Vector2(444.0 + cos(a) * 14.0, 198.0 + sin(a) * 5.0),
			"vel": Vector2(cos(a) * randf_range(20.0, 48.0), sin(a) * randf_range(5.0, 14.0) - 8.0),
			"life": 1.0,
		})


func _spawn_walk_dust(origin: Vector2, count: int) -> void:
	for i in range(count):
		_walk_dust_puffs.append({
			"pos": origin + Vector2(randf_range(-8.0, 8.0), randf_range(-4.0, 2.0)),
			"vel": Vector2(randf_range(-16.0, 16.0), randf_range(-18.0, -6.0)),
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

	if _event_hide_t > 0.0:
		_event_hide_t -= dt
		if _event_hide_t <= 0.0:
			_event_panel.visible = false
		elif _event_hide_t < 0.35:
			_event_panel.modulate.a = clampf(_event_hide_t / 0.35, 0.0, 1.0)

	# Typewriter text progression + bouncing cursor
	if _dlg_chars_shown < float(_dlg_full_text.length()):
		_dlg_chars_shown = minf(_dlg_chars_shown + dt * DLG_CHARS_PER_SEC, float(_dlg_full_text.length()))
		_dlg_text_lbl.text = _dlg_full_text.substr(0, int(_dlg_chars_shown))
		_dlg_cursor.modulate.a = 0.25
	else:
		_dlg_cursor.modulate.a = 1.0 if fmod(_global_t * 3.0, 1.0) < 0.65 else 0.15

	# Overworld emote countdown
	if _girl_emote_t > 0.0:
		_girl_emote_t -= dt
		if _girl_emote_t <= 0.0:
			_girl_emote_node.visible = false
	if _cat_emote_t > 0.0:
		_cat_emote_t -= dt
		if _cat_emote_t <= 0.0:
			_cat_emote_node.visible = false

	# Sprite idle/walk bounce matching Player.gd & Cat.gd
	if _beat <= Beat.WAIT_TILT_MINI or _beat >= Beat.ATTIC_LANDING:
		var g_bob := -roundf(absf(sin(_global_t * 14.0)) * 2.5) if _girl_walking else (-1.0 if sin(_global_t * 2.6) > 0.25 else 0.0)
		var c_bob := -roundf(absf(sin(_global_t * 14.0)) * 2.5) if _cat_walking else (0.0 if sin(_global_t * 3.1) > 0.0 else -1.0)
		_girl_sprite.position.y = -38.0 + g_bob
		_cat_sprite.position.y = -15.0 + c_bob

	# Y-sort entities inside active room
	if _bedroom_pivot.visible:
		_sort_entities(_bedroom_sort_entities)
	if _attic_pivot.visible:
		_sort_entities(_attic_sort_entities)

	if not _walk_dust_puffs.is_empty():
		for d in _walk_dust_puffs:
			d["life"] = maxf(float(d["life"]) - dt * 1.8, 0.0)
			d["pos"] = Vector2(d["pos"]) + Vector2(d["vel"]) * dt
		_walk_dust_puffs = _walk_dust_puffs.filter(func(x: Dictionary) -> bool: return float(x["life"]) > 0.0)
		_walk_dust_fx.queue_redraw()

	# Smooth camera lerp + shake
	var k := 1.0 - exp(-5.2 * dt)
	_cam.zoom = _cam.zoom.lerp(Vector2(_cam_zoom_target, _cam_zoom_target), k)
	var shake_off := Vector2.ZERO
	if _shake_t > 0.0:
		_shake_t = maxf(_shake_t - dt, 0.0)
		var decay := clampf(_shake_t / 0.35, 0.35, 1.0)
		var cur_amp := _shake_amp * decay
		shake_off = Vector2(randf_range(-cur_amp, cur_amp), randf_range(-cur_amp, cur_amp))
	_cam.position = _cam.position.lerp(_cam_target_pos, k) + shake_off
	if _dlg_panel != null:
		_dlg_panel.position = Vector2(28.0, 276.0) + shake_off * 0.45

	if _card_active:
		_card_t += dt
		_card_flash = maxf(_card_flash - dt * 3.0, 0.0)
		_card_canvas.queue_redraw()

	match _beat:
		Beat.ESTABLISH:
			_box_mat.set_shader_parameter("outline_alpha", 0.25 + 0.22 * sin(_beat_t * 4.0))
			if not _establish_spotted and _beat_t >= 0.85:
				_establish_spotted = true
				_show_emote("girl", "!", 0.95)
				_play_sfx("ui", "interact")
				_girl_walking = true
				_cat_walking = true
				var step_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
				step_tw.tween_property(_girl_node, "position", Vector2(266.0, 224.0), 0.85)
				step_tw.tween_property(_cat_node, "position", Vector2(298.0, 228.0), 0.90)
				step_tw.chain().tween_callback(func() -> void:
					_girl_walking = false
					_cat_walking = false
				)
			if _beat_t >= T_ESTABLISH:
				_enter_beat(Beat.WAIT_PULL_BOX)

		Beat.WAIT_PULL_BOX:
			_box_mat.set_shader_parameter("outline_alpha", 0.65 + 0.35 * sin(_global_t * 6.0))
			_sunlight_layer.queue_redraw()

		Beat.PULL_AND_OPEN:
			if _card_active and _card_mode == "unbox":
				var sa := get_node_or_null("/root/StoryAudio")
				if not _card_box_open_sfx_done and _card_t >= 0.70:
					_card_box_open_sfx_done = true
					_card_flash = 0.85
					if sa != null and sa.has_method("on_box_open"):
						sa.on_box_open()
					_card_title.text = "FOUND SOMETHING INSIDE!"
					_say("Girl", "Wait... inside this old box...")
				if not _card_mini_lift_sfx_done and _card_t >= 2.20:
					_card_mini_lift_sfx_done = true
					if sa != null and sa.has_method("on_chit_revealed"):
						sa.on_chit_revealed()
					_show_emote("cat", "?", 0.9)
					_set_event_banner("GLASS MINIATURE REVEALED!", Color("#ffe680"), 2.2)
					_say("Girl", "It's a glass miniature of my exact bedroom!")
			if _beat_t >= T_PULL_AND_OPEN:
				_enter_beat(Beat.WAIT_TILT_MINI)

		Beat.WAIT_TILT_MINI:
			_mini_mat.set_shader_parameter("outline_alpha", 0.65 + 0.35 * sin(_global_t * 6.0))

		Beat.MINI_SELF_TILT:
			if _card_t >= 0.85 and not _card_tilt_sfx_done:
				_say("Girl", "I let go already—!")
			if _card_t >= 2.15 and not _card_tilt_sfx_done:
				_card_tilt_sfx_done = true
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("PlayMusic"):
					am.PlayMusic("dramatic")
				var sa := get_node_or_null("/root/StoryAudio")
				if sa != null and sa.has_method("on_miniature_tilt"):
					sa.on_miniature_tilt()
				_play_sfx("story", "chit_shimmer")
				_card_style.bg_color = Color("#202542")
				_card_style.border_color = Color("#84d6ff")
				_card_title.add_theme_color_override("font_color", Color("#cdeeff"))
				_card_title.text = "IT MOVED ON ITS OWN?!"
				_shake_t = 0.55
				_shake_amp = 4.5
				_set_event_banner("THE MINIATURE MOVED ON ITS OWN!", Color("#7ee8ff"), 2.4)
				_say("Girl", "Why did it tilt completely on its own?!")
			if _beat_t >= T_MINI_SELF_TILT:
				_enter_beat(Beat.WORLD_TILT)

		Beat.WORLD_TILT:
			var tilt_deg := sin(_beat_t * 3.1) * 7.5 - _beat_t * 4.2
			_bedroom_pivot.rotation_degrees = clampf(tilt_deg, -15.0, 10.0)
			_step_sliding_props(dt, deg_to_rad(_bedroom_pivot.rotation_degrees))
			if _beat_t >= T_WORLD_TILT:
				_enter_beat(Beat.FLOOR_SPLIT)

		Beat.FLOOR_SPLIT:
			_bedroom_pivot.rotation_degrees = lerpf(_bedroom_pivot.rotation_degrees, -11.0, k)
			_floor_gap = lerpf(_floor_gap, 136.0, 1.0 - exp(-2.8 * dt))
			_floor_crack_fx.queue_redraw()
			_step_sliding_props(dt, deg_to_rad(_bedroom_pivot.rotation_degrees))
			if _beat_t >= T_FLOOR_SPLIT:
				_enter_beat(Beat.FALLING)

		Beat.FALLING:
			_fall_vy += 320.0 * dt
			_fall_y += _fall_vy * dt
			_girl_node.position.y += _fall_vy * dt
			_cat_node.position.y += (_fall_vy * 0.92) * dt
			_girl_node.rotation_degrees += 180.0 * dt
			_cat_node.rotation_degrees -= 220.0 * dt
			_bedroom_pivot.position.y -= _fall_vy * 0.45 * dt
			_bedroom_pivot.scale = _bedroom_pivot.scale.lerp(Vector2(0.55, 0.55), 1.5 * dt)
			_abyss_layer.queue_redraw()
			if _beat_t >= 1.05:
				_shutter_close_p = clampf((_beat_t - 1.05) / 0.50, 0.0, 1.0)
				_wipe_fx.queue_redraw()
			if _beat_t >= T_FALLING:
				_enter_beat(Beat.ATTIC_LANDING)

		Beat.ATTIC_LANDING:
			_shutter_close_p = maxf(0.0, 1.0 - _beat_t / 0.45)
			_fade_alpha = 0.0
			_wipe_fx.queue_redraw()
			_step_dust(dt)
			if _beat_t >= T_ATTIC_LANDING:
				_enter_beat(Beat.ATTIC_REVEAL)

		Beat.ATTIC_REVEAL:
			if not _attic_flip_rumble_done and _beat_t >= 0.80:
				_attic_flip_rumble_done = true
				var sa := get_node_or_null("/root/StoryAudio")
				if sa != null and sa.has_method("on_floor_gives_way"):
					sa.on_floor_gives_way()
				_shake_t = 1.30
				_shake_amp = 4.0

			var flip_p := clampf((_beat_t - 0.95) / 1.15, 0.0, 1.0)
			var smooth_p := flip_p * flip_p * (3.0 - 2.0 * flip_p)
			_attic_flip_progress = smooth_p
			if flip_p > 0.0 and flip_p < 1.0:
				_shake_amp = lerpf(3.5, 6.5, flip_p)

			if not _attic_slam_done and _beat_t >= 2.10:
				_attic_slam_done = true
				var sa := get_node_or_null("/root/StoryAudio")
				if sa != null and sa.has_method("on_gravity_restored"):
					sa.on_gravity_restored()
				_shake_t = 0.72
				_shake_amp = 7.5
				_spawn_landing_dust()

			var sy := cos(smooth_p * PI)
			if absf(sy) < 0.04:
				sy = -0.04 if smooth_p >= 0.5 else 0.04
			_attic_pivot.scale = Vector2(1.0, sy)
			_attic_pivot.rotation_degrees = sin(smooth_p * PI) * 5.0
			_step_dust(dt)
			if _beat_t >= 3.60:
				_fade_alpha = clampf((_beat_t - 3.60) / 0.55, 0.0, 1.0)
				_wipe_fx.queue_redraw()
			if _beat_t >= T_ATTIC_REVEAL:
				_enter_beat(Beat.DONE)


func _sort_entities(list: Array[Node2D]) -> void:
	for n in list:
		if is_instance_valid(n):
			n.z_index = clampi(int(roundf(n.position.y)), 1, 390)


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
			if ke.keycode == KEY_E or ke.keycode == KEY_Z or ke.keycode == KEY_ENTER:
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
		gs.set_objective("Find a way to light up the dark attic.")
	var sa := get_node_or_null("/root/StoryAudio")
	if sa != null and sa.has_method("on_game_start"):
		sa.on_game_start()
	else:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("PlayMusic"):
			am.PlayMusic("calm")
	if _skip_to_room_on_finish and get_tree() != null:
		get_tree().change_scene_to_file("res://scenes/Attic.tscn")


func _play_sfx(category: String, clip: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlaySFX"):
		am.PlaySFX(category, clip)


# ── Backdrop, Emotes, Pokemon Key-Item Card & Wipes ──────────────────────────

func _draw_emote_bubble(node: Node2D, is_girl: bool) -> void:
	var sym := _girl_emote if is_girl else _cat_emote
	if sym.is_empty():
		return
	var r := Rect2(-10.0, -16.0, 20.0, 15.0)
	node.draw_rect(r, Color("#faf6eb"))
	node.draw_rect(r, Color("#2b2636"), false, 1.5)
	node.draw_rect(Rect2(-2.0, -1.0, 4.0, 3.0), Color("#faf6eb"))
	var col := Color("#d43a2e") if sym.begins_with("!") else (Color("#3b649c") if sym == "?" else Color("#4a4258"))
	if sym == "!":
		node.draw_rect(Rect2(-1.5, -13.0, 3.0, 6.0), col)
		node.draw_rect(Rect2(-1.5, -5.0, 3.0, 2.5), col)
	elif sym == "!!":
		node.draw_rect(Rect2(-4.5, -13.0, 3.0, 6.0), col)
		node.draw_rect(Rect2(-4.5, -5.0, 3.0, 2.5), col)
		node.draw_rect(Rect2(1.5, -13.0, 3.0, 6.0), col)
		node.draw_rect(Rect2(1.5, -5.0, 3.0, 2.5), col)
	elif sym == "?":
		node.draw_rect(Rect2(-3.0, -13.5, 6.0, 2.0), col)
		node.draw_rect(Rect2(1.0, -11.5, 2.0, 3.0), col)
		node.draw_rect(Rect2(-1.0, -9.0, 2.0, 2.5), col)
		node.draw_rect(Rect2(-1.0, -5.0, 2.0, 2.0), col)
	else:
		for dx in [-4.5, 0.0, 4.5]:
			node.draw_rect(Rect2(dx - 1.0, -9.5, 2.0, 2.0), col)


func _draw_item_card() -> void:
	var c := _card_canvas
	var sz := c.size
	var mid := sz * 0.5
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color("#f0e9d4") if _card_mode == "unbox" else (Color("#1d233d") if _card_t >= 1.18 else Color("#eef3fa")))
	c.draw_rect(Rect2(Vector2(2.0, 2.0), sz - Vector2(4.0, 4.0)), Color("#60728a"), false, 1.5)

	if _card_mode == "unbox":
		var t := _card_t
		if t < 0.55:
			# Closed box rattling gently before popping open
			var jx := sin(t * 48.0) * (1.8 if t > 0.25 else 0.3)
			var box_tex: Texture2D = _tex.get("box_closed")
			if box_tex != null:
				var bs := box_tex.get_size() * 2.0
				c.draw_texture_rect(box_tex, Rect2(mid - bs * 0.5 + Vector2(jx, 4.0), bs), false)
		else:
			# Opened artist-drawn box below + rising Glass Miniature at integer 2x pixel scale!
			var lift := clampf((t - 0.85) / 0.55, 0.0, 1.0)
			lift = 1.0 - pow(1.0 - lift, 3.0)
			c.draw_circle(mid + Vector2(0.0, -6.0), 34.0 + lift * 16.0, Color(1.0, 0.88, 0.48, 0.22 * lift))

			var open_tex: Texture2D = _tex.get("box_open_padded")
			if open_tex != null:
				var os := open_tex.get_size() * 1.5
				var oy := lerpf(mid.y + 4.0, mid.y + 18.0, lift)
				c.draw_texture_rect(open_tex, Rect2(mid.x - os.x * 0.5, oy - os.y * 0.5, os.x, os.y), false)

			var mini_tex: Texture2D = _tex.get("mini_glass_cube")
			if mini_tex != null:
				var m_sc := 1.0 + lift
				var ms := mini_tex.get_size() * m_sc
				var my := lerpf(mid.y + 8.0, mid.y - 10.0, lift) + sin(t * 4.5) * 1.5
				c.draw_texture_rect(mini_tex, Rect2(mid.x - ms.x * 0.5, my - ms.y * 0.5, ms.x, ms.y), false)

			if lift > 0.2:
				for i in range(6):
					var a := t * 2.4 + float(i) * (TAU / 6.0)
					var sp := mid + Vector2(cos(a) * 44.0, sin(a) * 26.0 - 8.0)
					c.draw_rect(Rect2(sp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color("#ffe278", 0.85 * lift))

		if _card_flash > 0.01:
			c.draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.98, 0.92, _card_flash * 0.8))

	elif _card_mode == "tilt":
		var t := _card_t
		var nudge_p := clampf(t / 0.45, 0.0, 1.0)
		var self_p := clampf((t - 1.18) / 0.55, 0.0, 1.0)
		self_p = 1.0 - pow(1.0 - self_p, 2.4)
		var tilt_deg := 6.0 * nudge_p - 28.0 * self_p
		var jx := sin(t * 44.0) * (1.8 * (1.0 - self_p)) if self_p > 0.01 else 0.0

		if self_p > 0.05:
			c.draw_circle(mid, 46.0 + 6.0 * sin(t * 8.0), Color(0.42, 0.72, 1.0, 0.24))

		var mini_tex: Texture2D = _tex.get("mini_glass_cube")
		if mini_tex != null:
			var ms := mini_tex.get_size() * 2.0
			c.draw_set_transform(mid + Vector2(jx, 2.0), deg_to_rad(tilt_deg), Vector2.ONE)
			c.draw_texture_rect(mini_tex, Rect2(-ms * 0.5, ms), false)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)

		# Small crisp cursor diamond nudging edge briefly (0..0.75s), then disappearing completely
		if t < 0.75:
			var tap_off := sin(t * 9.0) * 2.0
			var cp := mid + Vector2(-42.0 + nudge_p * 6.0 + tap_off, -22.0)
			c.draw_colored_polygon(
				PackedVector2Array([cp, cp + Vector2(10.0, -5.0), cp + Vector2(6.0, 7.0)]),
				Color("#ffe06e")
			)


func _draw_screen_wipes() -> void:
	if _wipe_open_p < 1.0:
		var h := 180.0 * (1.0 - _wipe_open_p)
		_wipe_fx.draw_rect(Rect2(0.0, 0.0, 640.0, h), Color("#08060d"))
		_wipe_fx.draw_rect(Rect2(0.0, 360.0 - h, 640.0, h), Color("#08060d"))
	if _shutter_close_p > 0.01:
		# Classic Pokemon GBA alternating horizontal stripe shutter wipe
		var stripes := 12
		var sh := 360.0 / float(stripes)
		for i in range(stripes):
			var w := 640.0 * _shutter_close_p
			var sx := 0.0 if (i % 2 == 0) else (640.0 - w)
			_wipe_fx.draw_rect(Rect2(sx, float(i) * sh, w, sh + 1.0), Color("#07050c"))
	if _fade_alpha > 0.01:
		_wipe_fx.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color(0.03, 0.02, 0.05, _fade_alpha))


func _draw_abyss() -> void:
	_abyss_layer.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color("#0b0918"))
	if _beat == Beat.FALLING:
		for i in range(20):
			var sx := fmod(float(i * 73 + 29), 640.0)
			var sy := fmod(float(i * 47) - _fall_y * 1.4, 360.0)
			if sy < 0.0:
				sy += 360.0
			_abyss_layer.draw_rect(Rect2(sx, sy, 2.0, 24.0), Color(0.45, 0.50, 0.84, 0.38))


func _draw_bedroom_bg(c: Node2D) -> void:
	var bg: Texture2D = _tex.get("bed_room", null)
	if bg != null:
		c.draw_texture_rect(bg, Rect2(Vector2.ZERO, SCREEN_SIZE), false)
	else:
		c.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color("#d8c2a4"))

	var door_tex: Texture2D = _tex.get("door", null)
	if door_tex != null:
		c.draw_texture(door_tex, Vector2(46.0, 142.0 - float(door_tex.get_height())))

	var notice_tex: Texture2D = _tex.get("notice", null)
	if notice_tex != null:
		c.draw_texture(notice_tex, Vector2(390.0, 48.0))

	_draw_bedroom_ladder(c)

	var win_tex: Texture2D = _tex.get("window", null)
	if win_tex != null:
		c.draw_texture(win_tex, Vector2(534.0, 36.0))


func _draw_bedroom_ladder(c: Node2D) -> void:
	var lx := 480.0
	var top_y := 32.0
	var bot_y := 146.0
	c.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#150e17"))
	c.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#4e301d"), false, 1.5)
	c.draw_rect(Rect2(lx, top_y, 3.5, bot_y - top_y), Color("#6d4427"))
	c.draw_rect(Rect2(lx + 21.0, top_y, 3.5, bot_y - top_y), Color("#6d4427"))
	c.draw_rect(Rect2(lx, top_y, 3.5, bot_y - top_y), Color("#3a2214"), false, 1.0)
	c.draw_rect(Rect2(lx + 21.0, top_y, 3.5, bot_y - top_y), Color("#3a2214"), false, 1.0)
	var ry := top_y + 10.0
	while ry < bot_y - 4.0:
		c.draw_rect(Rect2(lx + 2.0, ry, 20.5, 3.0), Color("#8a5834"))
		c.draw_rect(Rect2(lx + 2.0, ry + 2.5, 20.5, 1.0), Color("#3a2214"))
		ry += 14.0


func _draw_sunbeams() -> void:
	if _beat >= Beat.WORLD_TILT:
		return
	var alpha := 0.16 if _beat < Beat.WAIT_TILT_MINI else 0.12
	_sunlight_layer.draw_colored_polygon(
		PackedVector2Array([
			Vector2(544.0, 44.0),
			Vector2(594.0, 44.0),
			Vector2(388.0, 316.0),
			Vector2(256.0, 316.0),
		]),
		Color(1.0, 0.92, 0.64, alpha)
	)


func _draw_floor_crack() -> void:
	if _floor_gap <= 0.5:
		return
	var cx := 312.0
	var hw := _floor_gap * 0.5
	_floor_crack_fx.draw_colored_polygon(
		PackedVector2Array([
			Vector2(cx - hw, 144.0),
			Vector2(cx + hw, 144.0),
			Vector2(cx + hw * 1.25, 340.0),
			Vector2(cx - hw * 1.25, 340.0),
		]),
		Color("#0b0918")
	)
	_floor_crack_fx.draw_rect(Rect2(cx - hw - 3.0, 144.0, 4.0, 196.0), Color("#382316"))
	_floor_crack_fx.draw_rect(Rect2(cx + hw - 1.0, 144.0, 4.0, 196.0), Color("#382316"))


func _draw_walk_dust() -> void:
	for d in _walk_dust_puffs:
		var life := float(d["life"])
		_walk_dust_fx.draw_rect(Rect2(Vector2(d["pos"]) - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.90, 0.85, 0.78, life * 0.65))


func _draw_sliding_props() -> void:
	for p in _sliding_props:
		var pos: Vector2 = p["pos"]
		var sz: Vector2 = p["size"]
		_sliding_props_layer.draw_rect(Rect2(pos - sz * 0.5, sz), Color(p["col"]))
		_sliding_props_layer.draw_rect(Rect2(pos - sz * 0.5, sz), Color("#2b1c14"), false, 1.5)


func _draw_attic_backdrop() -> void:
	_attic_backdrop.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color("#0f0c14"))
	var wt: Texture2D = _tex.get("attic_wall", null)
	if wt != null and wt.get_width() > 0:
		var x := 20.0
		var tile_w := float(wt.get_width()) * 2.0
		while x < 620.0:
			var dw := minf(tile_w, 620.0 - x)
			var src_w := dw * 0.5
			_attic_backdrop.draw_texture_rect_region(wt, Rect2(x, 24.0, dw, 112.0), Rect2(0.0, 0.0, src_w, float(wt.get_height())), Color(0.85, 0.83, 0.88))
			x += tile_w
	var ft: Texture2D = _tex.get("attic_floor", null)
	if ft != null and ft.get_width() > 0:
		var y := 142.0
		while y < 340.0:
			var x := 20.0
			while x < 620.0:
				var dw := minf(float(ft.get_width()), 620.0 - x)
				var dh := minf(float(ft.get_height()), 340.0 - y)
				_attic_backdrop.draw_texture_rect_region(ft, Rect2(x, y, dw, dh), Rect2(0.0, 0.0, dw, dh), Color(1.12, 1.08, 1.04))
				x += float(ft.get_width())
			y += float(ft.get_height())
	_attic_backdrop.draw_rect(Rect2(20.0, 136.0, 600.0, 6.0), Color("#14101a"))
	_attic_backdrop.draw_rect(Rect2(20.0, 24.0, 600.0, 316.0), Color("#251e2e"), false, 2.0)
	_draw_attic_hatch(_attic_backdrop, Vector2(500.0, 176.0))


func _draw_attic_hatch(c: Node2D, pos: Vector2) -> void:
	var r := Rect2(pos - Vector2(24.0, 16.0), Vector2(48.0, 32.0))
	c.draw_rect(r.grow(2.0), Color("#1b1318"))
	c.draw_rect(r, Color("#6a4227"))
	for i in range(4):
		var py := r.position.y + 6.0 + float(i) * 7.0
		c.draw_line(Vector2(r.position.x + 2.0, py), Vector2(r.end.x - 2.0, py), Color("#462a17"), 1.0)
	c.draw_rect(r, Color("#351e10"), false, 1.5)
	c.draw_circle(Vector2(r.end.x - 8.0, r.position.y + r.size.y * 0.5), 2.5, Color("#d4b15e"))


func _draw_attic_dust_and_beams() -> void:
	for d in _dust_puffs:
		var life := float(d["life"])
		if life > 0.0:
			_attic_fx.draw_rect(Rect2(Vector2(d["pos"]) - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.84, 0.82, 0.80, life * 0.52))
	var beam_a := 0.08 + 0.06 * _attic_flip_progress
	_attic_fx.draw_colored_polygon(
		PackedVector2Array([
			Vector2(180.0, 24.0),
			Vector2(290.0, 24.0),
			Vector2(490.0, 330.0),
			Vector2(310.0, 330.0),
		]),
		Color(0.58, 0.66, 0.98, beam_a)
	)


func _draw_skip_ring() -> void:
	var c := Vector2(9.0, 9.0)
	_skip_ring.draw_arc(c, 6.5, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.30), 1.2)
	if _skip_hold_t > 0.0:
		_skip_ring.draw_arc(c, 6.5, -PI * 0.5, -PI * 0.5 + TAU * (_skip_hold_t / SKIP_HOLD_SEC), 24, Color("#ffe28a"), 1.6)
