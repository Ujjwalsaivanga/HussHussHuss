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

# Beat durations
const T_ESTABLISH := 2.40
const T_POV_UNDERBED := 1.75
const T_POV_UNBOX := 2.00
const T_PULL_AND_OPEN := T_POV_UNDERBED + T_POV_UNBOX
const T_MINI_SELF_TILT := 2.70
const T_WORLD_TILT := 2.10
const T_FLOOR_SPLIT := 1.45
const T_FALLING := 1.65
const T_ATTIC_LANDING := 1.95
const T_ATTIC_REVEAL := 2.85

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
var _box_mat: ShaderMaterial
var _mini_node: Node2D
var _mini_sprite: Sprite2D
var _mini_mat: ShaderMaterial

var _girl_node: Node2D
var _girl_sprite: Sprite2D
var _cat_node: Node2D
var _cat_sprite: Sprite2D

# Act 4 Attic stage (mirrors Attic.gd + AtticClutter.gd + upside-down flip)
var _attic_pivot: Node2D
var _attic_world: Node2D
var _attic_backdrop: Node2D
var _attic_wall_decor: Node2D
var _attic_ysort: Node2D
var _attic_sort_entities: Array[Node2D] = []
var _attic_fx: Node2D
var _dust_puffs: Array[Dictionary] = []

# Close-up POV cinematic layer (Under-bed reach, Unboxing, Miniature self-tilt)
var _pov_layer: CanvasLayer
var _pov_canvas: Node2D
var _pov_active: bool = false
var _pov_mode: String = "" # "underbed", "unbox", "tilt"
var _pov_t: float = 0.0
var _pov_flash: float = 0.0
var _pov_box_open_sfx_done: bool = false
var _pov_mini_lift_sfx_done: bool = false
var _pov_tilt_sfx_done: bool = false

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
var _attic_flip_progress: float = 0.0


func _ready() -> void:
	_load_assets()
	_build_abyss_background()
	_build_bedroom_stage()
	_build_attic_stage()
	_build_characters()
	_build_pov_layer()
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
		"attic_wall": "res://assets/attic/wall.png",
		"attic_floor": "res://assets/attic/floor_wood.png",
		"cobweb_0": "res://assets/attic/cobweb_0.png",
		"cobweb_1": "res://assets/attic/cobweb_1.png",
		"holder": "res://assets/attic/holder.png",
		"broom": "res://assets/attic/broom_0.png",
		"dust_pile": "res://assets/attic/dust_pile.png",
		"box_open": "res://assets/attic/box_open.png",
	}
	for k in paths.keys():
		var t := Player._load_tex(String(paths[k]))
		if t == null:
			_missing_assets.append(String(paths[k]))
		_tex[k] = t

	_tex["pedestal"] = _make_pedestal_tex()
	_tex["box_closed_px"] = _make_cardboard_box_tex(false)
	_tex["box_open_px"] = _make_cardboard_box_tex(true)
	_tex["mini_glass_cube"] = _make_miniature_glass_tex()


func _make_padded_tex(tex: Texture2D, pad: int = 3) -> Texture2D:
	if tex == null:
		return null
	var src := tex.get_image()
	if src == null or src.is_empty():
		return tex
	var padded := Image.create(src.get_width() + pad * 2, src.get_height() + pad * 2, false, Image.FORMAT_RGBA8)
	padded.blit_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(pad, pad))
	return ImageTexture.create_from_image(padded)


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


func _make_cardboard_box_tex(opened: bool) -> Texture2D:
	var w := 34 if opened else 30
	var h := 26 if opened else 20
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var border := Color("#2e1b0f")
	var cb_top := Color("#d49a60")
	var cb_front := Color("#b87b43")
	var cb_side := Color("#915b2e")
	var cb_inner := Color("#422614")
	var tape := Color("#e8dab5")
	var dust := Color(0.84, 0.83, 0.80, 0.72)

	if not opened:
		# Closed taped dusty cardboard box
		_img_rect(img, 3, 4, 24, 15, border)
		_img_rect(img, 4, 5, 16, 5, cb_top)
		_img_rect(img, 4, 10, 16, 8, cb_front)
		_img_rect(img, 20, 5, 6, 13, cb_side)
		_img_rect(img, 4, 9, 22, 1, border)
		_img_rect(img, 20, 5, 1, 13, border)
		# Packing tape across lid seam
		_img_rect(img, 10, 5, 5, 8, tape)
		_img_rect(img, 10, 12, 5, 1, Color("#bdae86"))
		# Dusty corners & faded label
		_img_rect(img, 6, 12, 5, 3, Color("#e4dcc9"))
		img.set_pixel(5, 6, dust)
		img.set_pixel(6, 5, dust)
		img.set_pixel(23, 7, dust)
	else:
		# Opened cardboard box with spread flaps
		_img_rect(img, 5, 8, 24, 16, border)
		_img_rect(img, 6, 9, 22, 5, cb_inner)
		_img_rect(img, 6, 14, 16, 9, cb_front)
		_img_rect(img, 22, 14, 6, 9, cb_side)
		# Left & right open flaps
		_img_rect(img, 1, 5, 6, 7, border)
		_img_rect(img, 2, 6, 4, 5, cb_top)
		_img_rect(img, 27, 5, 6, 7, border)
		_img_rect(img, 28, 6, 4, 5, cb_top)
		# Front bent-down flap
		_img_rect(img, 7, 13, 14, 4, cb_top)
		_img_rect(img, 7, 17, 14, 1, border)

	return _make_padded_tex(ImageTexture.create_from_image(img), 2)


func _img_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for py in range(maxi(0, y), mini(img.get_height(), y + h)):
		for px in range(maxi(0, x), mini(img.get_width(), x + w)):
			img.set_pixel(px, py, col)


func _make_miniature_glass_tex() -> Texture2D:
	# Top glass showcase section of miniature_showcase.png with subtle cyan outline padding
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

	_bedroom_ysort = Node2D.new()
	_bedroom_ysort.name = "YSortLayer"
	_bedroom_ysort.z_index = 0
	_bedroom_world.add_child(_bedroom_ysort)

	_sunlight_layer = Node2D.new()
	_sunlight_layer.z_index = 395
	_sunlight_layer.draw.connect(_draw_sunbeams)
	_bedroom_world.add_child(_sunlight_layer)

	# Exact floor furniture matching Bedroom.gd & RoomBase.gd ROOM_FURNITURE_DB:
	# bed (192, 216), drawer_unit (276, 166) + table_lamp (0, -48), wooden pedestal at (346, 188), dresser (562, 176)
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

	# Dusty cardboard box peeking clearly out under the right corner of bed (pos bottom-center)
	_box_node = Node2D.new()
	_box_node.name = "DustyBox"
	_box_node.position = Vector2(236.0, 222.0)
	var bshad := Sprite2D.new()
	bshad.texture = Player._create_oval_shadow_tex(26, 8, 0.28)
	_box_node.add_child(bshad)
	_box_mat = _make_outline_mat(Color("#ffe070"))
	_box_sprite = Sprite2D.new()
	_box_sprite.texture = _tex.get("box_closed_px")
	_box_sprite.position = Vector2(0.0, -8.0)
	_box_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box_sprite.material = _box_mat
	_box_node.add_child(_box_sprite)
	_bedroom_ysort.add_child(_box_node)
	_bedroom_sort_entities.append(_box_node)

	# Open cardboard box prop beside pedestal (shown after unboxing in Bedroom)
	_open_box_prop = Node2D.new()
	_open_box_prop.name = "OpenedBoxBesideTable"
	_open_box_prop.position = Vector2(382.0, 194.0)
	_open_box_prop.visible = false
	var ob_shad := Sprite2D.new()
	ob_shad.texture = Player._create_oval_shadow_tex(28, 8, 0.24)
	_open_box_prop.add_child(ob_shad)
	var ob_spr := Sprite2D.new()
	ob_spr.texture = _tex.get("box_open_px")
	ob_spr.position = Vector2(0.0, -10.0)
	ob_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_open_box_prop.add_child(ob_spr)
	_bedroom_ysort.add_child(_open_box_prop)
	_bedroom_sort_entities.append(_open_box_prop)

	# Glass miniature on the wooden pedestal (revealed after unboxing POV -> matches miniature_showcase position)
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

	# Loose sliding books & pillows on bedroom floor (slide during Beat.WORLD_TILT)
	_sliding_props_layer = Node2D.new()
	_sliding_props_layer.z_index = 260
	_sliding_props_layer.draw.connect(_draw_sliding_props)
	_bedroom_world.add_child(_sliding_props_layer)
	_sliding_props = [
		{"pos": Vector2(142.0, 246.0), "size": Vector2(18.0, 10.0), "col": Color("#e8dcc2"), "vx": 0.0},
		{"pos": Vector2(418.0, 212.0), "size": Vector2(14.0, 8.0), "col": Color("#9c4f43"), "vx": 0.0},
		{"pos": Vector2(446.0, 230.0), "size": Vector2(12.0, 7.0), "col": Color("#4a6b8c"), "vx": 0.0},
		{"pos": Vector2(286.0, 268.0), "size": Vector2(16.0, 9.0), "col": Color("#6d8f5e"), "vx": 0.0},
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
	# Matches Attic.gd + AtticClutter.gd + RoomBase.gd exact layout and upright -> upside-down flip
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

	# Wall holder at HOLDER_POS = Vector2(64.0, 96.0)
	var holder := Sprite2D.new()
	holder.name = "WallHolderSprite"
	holder.texture = _tex.get("holder")
	holder.position = Vector2(64.0, 96.0)
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_attic_wall_decor.add_child(holder)

	# Exact 4 corner cobwebs matching Attic.gd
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

	# WorldBroom at BROOM_POS = Vector2(566.0, 212.0)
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

	# DustHeap at DUST_POS = Vector2(246.0, 212.0) scaled to target_w = 64.0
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

	# Exact deterministic AtticClutter matching Attic.gd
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
	_girl_node.position = Vector2(276.0, 224.0)
	var gshad := Sprite2D.new()
	gshad.texture = Player._create_oval_shadow_tex(22, 9, 0.34)
	_girl_node.add_child(gshad)
	_girl_sprite = Sprite2D.new()
	_girl_sprite.texture = _tex.get("girl")
	_girl_sprite.position = Vector2(0.0, -38.0)
	_girl_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_girl_node.add_child(_girl_sprite)
	_bedroom_ysort.add_child(_girl_node)
	_bedroom_sort_entities.append(_girl_node)

	_cat_node = Node2D.new()
	_cat_node.name = "CatActor"
	_cat_node.position = Vector2(308.0, 232.0)
	var cshad := Sprite2D.new()
	cshad.texture = Player._create_oval_shadow_tex(20, 7, 0.28)
	_cat_node.add_child(cshad)
	_cat_sprite = Sprite2D.new()
	_cat_sprite.texture = _tex.get("cat")
	_cat_sprite.position = Vector2(0.0, -15.0)
	_cat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cat_node.add_child(_cat_sprite)
	_bedroom_ysort.add_child(_cat_node)
	_bedroom_sort_entities.append(_cat_node)


func _build_pov_layer() -> void:
	_pov_layer = CanvasLayer.new()
	_pov_layer.name = "POVLayer"
	_pov_layer.layer = 10
	add_child(_pov_layer)

	_pov_canvas = Node2D.new()
	_pov_canvas.name = "POVCanvas"
	_pov_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pov_canvas.visible = false
	_pov_canvas.draw.connect(_draw_pov)
	_pov_layer.add_child(_pov_canvas)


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
	_prompt_lbl.position = Vector2(80.0, 264.0)
	_prompt_lbl.size = Vector2(480.0, 18.0)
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


func _set_pov(active: bool, mode: String = "") -> void:
	_pov_active = active
	_pov_mode = mode
	_pov_t = 0.0
	_pov_flash = 0.55 if active else 0.0
	_pov_canvas.visible = active
	if active:
		_pov_canvas.queue_redraw()


func _enter_beat(new_beat: int) -> void:
	_beat = new_beat
	_beat_t = 0.0
	_prompt_lbl.visible = false
	_box_mat.set_shader_parameter("outline_alpha", 0.0)
	_mini_mat.set_shader_parameter("outline_alpha", 0.0)

	match _beat:
		Beat.ESTABLISH:
			_set_pov(false)
			_cam_zoom_target = 1.04
			_cam_target_pos = Vector2(304.0, 178.0)
			_set_subtitle("Girl", "A quiet afternoon in my room... Wait, what's that dusty box under the bed?")
			var fade_in := create_tween()
			fade_in.tween_property(_fade_rect, "color:a", 0.0, 0.75)
			var title_tw := create_tween()
			title_tw.tween_interval(1.3)
			title_tw.tween_property(_title_lbl, "modulate:a", 0.0, 0.8)

		Beat.WAIT_PULL_BOX:
			_set_pov(false)
			_cam_zoom_target = 1.24
			_cam_target_pos = Vector2(246.0, 198.0)
			_prompt_lbl.visible = true
			_prompt_lbl.text = "E / Click the dusty box under the bed to pull it out"

		Beat.PULL_AND_OPEN:
			_play_sfx("ui", "interact")
			_pov_box_open_sfx_done = false
			_pov_mini_lift_sfx_done = false
			_set_pov(true, "underbed")
			_set_subtitle("Girl", "Let me reach underneath the bed and pull this heavy box out...")

		Beat.WAIT_TILT_MINI:
			_set_pov(false)
			_box_node.visible = false
			_open_box_prop.visible = true
			_mini_node.visible = true
			_girl_node.position = Vector2(316.0, 200.0)
			_cat_node.position = Vector2(376.0, 204.0)
			_cam_zoom_target = 1.38
			_cam_target_pos = Vector2(342.0, 158.0)
			_prompt_lbl.visible = true
			_prompt_lbl.text = "E / Click the glass miniature to gently tilt one corner"
			_set_subtitle("Girl", "Whoa... inside the box is a delicate glass replica of my own bedroom!")

		Beat.MINI_SELF_TILT:
			_prompt_lbl.visible = false
			_pov_tilt_sfx_done = false
			_play_sfx("story", "chit_shimmer")
			_set_pov(true, "tilt")
			_set_subtitle("Girl", "Just a gentle nudge on the corner...")

		Beat.WORLD_TILT:
			_set_pov(false)
			if _sunlight_layer != null:
				_sunlight_layer.queue_redraw()
			_modulate.color = Color(0.62, 0.65, 0.88, 1.0)
			_cam_zoom_target = 1.02
			_cam_target_pos = CENTER
			_set_subtitle("Girl", "Wait—the whole bedroom is tilting with it! Hold on!")

		Beat.FLOOR_SPLIT:
			_set_pov(false)
			_set_subtitle("Girl", "The floorboards are cracking open beneath us—!")
			var sa := get_node_or_null("/root/StoryAudio")
			if sa != null and sa.has_method("on_floor_gives_way"):
				sa.on_floor_gives_way()
			_shake_t = 0.65
			_shake_amp = 4.0

		Beat.FALLING:
			_set_pov(false)
			_cam_zoom_target = 1.04
			_cam_target_pos = CENTER
			_set_subtitle("Girl", "Aaah—!")
			_fall_vy = 28.0
			_bedroom_sort_entities.erase(_girl_node)
			_bedroom_sort_entities.erase(_cat_node)
			_girl_node.reparent(self)
			_girl_node.z_index = 18
			_cat_node.reparent(self)
			_cat_node.z_index = 17
			if _tex.get("cat_scared") != null:
				_cat_sprite.texture = _tex.get("cat_scared")

		Beat.ATTIC_LANDING:
			_switch_to_attic_visuals()
			var sa := get_node_or_null("/root/StoryAudio")
			if sa != null and sa.has_method("on_landing_thud"):
				sa.on_landing_thud()
			_shake_t = 0.45
			_shake_amp = 5.0
			_spawn_landing_dust()
			_cam_zoom_target = 1.32
			_cam_target_pos = Vector2(444.0, 186.0)
			_set_subtitle("Girl", "Oof... Where did we land? This looks like an abandoned attic...")

		Beat.ATTIC_REVEAL:
			_cam_zoom_target = 1.0
			_cam_target_pos = CENTER
			_set_subtitle("Girl", "Wait... gravity just flipped—why is the whole attic upside down?!")

		Beat.DONE:
			_set_pov(false)
			_finish_to_attic()


func _switch_to_attic_visuals() -> void:
	_bedroom_pivot.visible = false
	_attic_pivot.visible = true
	_attic_pivot.scale = Vector2(1.0, 1.0)
	_attic_pivot.rotation_degrees = 0.0
	_attic_flip_progress = 0.0
	_modulate.color = Color(0.76, 0.80, 0.96, 1.0)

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

	# Subtle idle breathing for wide-shot characters
	if not _pov_active and (_beat <= Beat.WAIT_TILT_MINI or _beat >= Beat.ATTIC_LANDING):
		var bob := -1.0 if sin(_global_t * 2.6) > 0.25 else 0.0
		_girl_sprite.position.y = -38.0 + bob
		_cat_sprite.position.y = -15.0 + (0.0 if sin(_global_t * 3.1) > 0.0 else -1.0)

	# Continuous Y-sort inside active room
	if _bedroom_pivot.visible:
		_sort_entities(_bedroom_sort_entities)
	if _attic_pivot.visible:
		_sort_entities(_attic_sort_entities)

	# Smooth camera lerp + shake
	var k := 1.0 - exp(-5.2 * dt)
	_cam.zoom = _cam.zoom.lerp(Vector2(_cam_zoom_target, _cam_zoom_target), k)
	var shake_off := Vector2.ZERO
	if _shake_t > 0.0:
		_shake_t = maxf(_shake_t - dt, 0.0)
		shake_off = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
	_cam.position = _cam.position.lerp(_cam_target_pos, k) + shake_off

	if _pov_active:
		_pov_t += dt
		_pov_flash = maxf(_pov_flash - dt * 2.4, 0.0)
		_pov_canvas.queue_redraw()

	match _beat:
		Beat.ESTABLISH:
			_box_mat.set_shader_parameter("outline_alpha", 0.28 + 0.20 * sin(_beat_t * 4.0))
			if _beat_t >= T_ESTABLISH:
				_enter_beat(Beat.WAIT_PULL_BOX)

		Beat.WAIT_PULL_BOX:
			_box_mat.set_shader_parameter("outline_alpha", 0.65 + 0.35 * sin(_global_t * 6.0))
			_sunlight_layer.queue_redraw()

		Beat.PULL_AND_OPEN:
			if _pov_mode == "underbed" and _beat_t >= T_POV_UNDERBED:
				_set_pov(true, "unbox")
				_set_subtitle("Girl", "Let's set the box on the table, open the flaps, and check inside...")
			if _pov_mode == "unbox":
				var sa := get_node_or_null("/root/StoryAudio")
				if not _pov_box_open_sfx_done and _pov_t >= 0.48:
					_pov_box_open_sfx_done = true
					if sa != null and sa.has_method("on_box_open"):
						sa.on_box_open()
				if not _pov_mini_lift_sfx_done and _pov_t >= 1.10:
					_pov_mini_lift_sfx_done = true
					if sa != null and sa.has_method("on_chit_revealed"):
						sa.on_chit_revealed()
					_set_subtitle("Girl", "A glass miniature... wait, it looks just like my room!")
			if _beat_t >= T_PULL_AND_OPEN:
				_enter_beat(Beat.WAIT_TILT_MINI)

		Beat.WAIT_TILT_MINI:
			_mini_mat.set_shader_parameter("outline_alpha", 0.65 + 0.35 * sin(_global_t * 6.0))

		Beat.MINI_SELF_TILT:
			if not _pov_tilt_sfx_done and _pov_t >= 0.90:
				_set_subtitle("Girl", "Wait—I already let go!")
			if _pov_t >= 1.25 and not _pov_tilt_sfx_done:
				_pov_tilt_sfx_done = true
				var sa := get_node_or_null("/root/StoryAudio")
				if sa != null and sa.has_method("on_miniature_tilt"):
					sa.on_miniature_tilt()
				_shake_t = 0.45
				_shake_amp = 3.2
				_set_subtitle("Girl", "Why is it tilting further all by itself?!")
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
			_girl_node.rotation_degrees += 110.0 * dt
			_cat_node.rotation_degrees -= 140.0 * dt
			_bedroom_pivot.position.y -= _fall_vy * 0.45 * dt
			_bedroom_pivot.scale = _bedroom_pivot.scale.lerp(Vector2(0.55, 0.55), 1.5 * dt)
			_abyss_layer.queue_redraw()
			if _beat_t >= 1.15:
				_fade_rect.color.a = clampf((_beat_t - 1.15) / 0.45, 0.0, 1.0)
			if _beat_t >= T_FALLING:
				_enter_beat(Beat.ATTIC_LANDING)

		Beat.ATTIC_LANDING:
			_fade_rect.color.a = maxf(0.0, _fade_rect.color.a - dt * 2.8)
			_step_dust(dt)
			if _beat_t >= T_ATTIC_LANDING:
				_enter_beat(Beat.ATTIC_REVEAL)

		Beat.ATTIC_REVEAL:
			# 0.0..0.95: wide pull-back revealing the upright Attic room;
			# 0.95..2.15: gravity inverts the entire Attic into the exact scale.y = -1 state of Attic.tscn!
			var flip_p := clampf((_beat_t - 0.95) / 1.20, 0.0, 1.0)
			var smooth_p := flip_p * flip_p * (3.0 - 2.0 * flip_p)
			_attic_flip_progress = smooth_p
			var sy := cos(smooth_p * PI)
			if absf(sy) < 0.04:
				sy = -0.04 if smooth_p >= 0.5 else 0.04
			_attic_pivot.scale = Vector2(1.0, sy)
			_attic_pivot.rotation_degrees = sin(smooth_p * PI) * 5.0
			_attic_fx.queue_redraw()
			if _beat_t >= 2.25:
				_fade_rect.color.a = clampf((_beat_t - 2.25) / 0.55, 0.0, 1.0)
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


# ── Backdrop & World Drawing ─────────────────────────────────────────────────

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

	# Exact fixtures matching Bedroom.gd lines 146-180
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


func _draw_sliding_props() -> void:
	for p in _sliding_props:
		var pos: Vector2 = p["pos"]
		var sz: Vector2 = p["size"]
		_sliding_props_layer.draw_rect(Rect2(pos - sz * 0.5, sz), Color(p["col"]))
		_sliding_props_layer.draw_rect(Rect2(pos - sz * 0.5, sz), Color("#2b1c14"), false, 1.5)


func _draw_attic_backdrop() -> void:
	# Exact Attic.gd backdrop: #0f0c14 base, wall.png 2x, floor_wood.png 1x, baseboard, outline, trapdoor hatch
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
			_attic_fx.draw_circle(Vector2(d["pos"]), 5.0 * life + 2.0, Color(0.84, 0.82, 0.80, life * 0.48))
	# Cool moonlight shafts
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


# ── Multi-POV Cinematic Drawings ─────────────────────────────────────────────

func _draw_pov() -> void:
	match _pov_mode:
		"underbed":
			_draw_pov_underbed()
		"unbox":
			_draw_pov_unbox()
		"tilt":
			_draw_pov_tilt()
	# Cinema letterbox frame + cut flash
	_pov_canvas.draw_rect(Rect2(0.0, 0.0, 640.0, 24.0), Color("#09070d"))
	_pov_canvas.draw_rect(Rect2(0.0, 336.0, 640.0, 24.0), Color("#09070d"))
	if _pov_flash > 0.01:
		_pov_canvas.draw_rect(Rect2(Vector2.ZERO, SCREEN_SIZE), Color(1.0, 0.96, 0.88, _pov_flash * 0.28))


func _draw_pov_underbed() -> void:
	# POV Shot A: Side-angle close-up under the bed (Girl kneeling, reaching under & dragging box out)
	var p := clampf(_pov_t / T_POV_UNDERBED, 0.0, 1.0)
	var reach_p := clampf(p / 0.28, 0.0, 1.0)
	var pull_p := clampf((p - 0.30) / 0.46, 0.0, 1.0)
	pull_p = pull_p * pull_p * (3.0 - 2.0 * pull_p)
	var lift_p := clampf((p - 0.78) / 0.22, 0.0, 1.0)

	# Bedroom striped wallpaper upper + warm oak planks lower
	_pov_canvas.draw_rect(Rect2(0.0, 24.0, 640.0, 174.0), Color("#e9d5b2"))
	for i in range(16):
		if i % 2 == 0:
			_pov_canvas.draw_rect(Rect2(float(i) * 40.0, 24.0, 20.0, 174.0), Color("#dfc69e"))
	_pov_canvas.draw_rect(Rect2(0.0, 198.0, 640.0, 6.0), Color("#7d4c29"))
	_pov_canvas.draw_rect(Rect2(0.0, 204.0, 640.0, 132.0), Color("#c67e46"))
	for y_plank in [224.0, 250.0, 280.0, 312.0]:
		_pov_canvas.draw_line(Vector2(0.0, y_plank), Vector2(640.0, y_plank), Color("#9d5d2f"), 2.0)

	# Sunlight beam on right floor
	_pov_canvas.draw_colored_polygon(
		PackedVector2Array([Vector2(390.0, 24.0), Vector2(600.0, 24.0), Vector2(520.0, 336.0), Vector2(280.0, 336.0)]),
		Color(1.0, 0.94, 0.72, 0.14)
	)

	# Side cross-section of the Bed on left (x = 0..274)
	_pov_canvas.draw_rect(Rect2(0.0, 190.0, 266.0, 66.0), Color("#150e19")) # Deep under-bed shadow cavity
	# Floor planks slightly lit near bed edge
	_pov_canvas.draw_rect(Rect2(40.0, 242.0, 224.0, 14.0), Color("#301c16"))
	# Dusty cardboard box moving from under bed (x = 136 -> 300) and lifting at end
	var box_x := lerpf(134.0, 298.0, pull_p)
	var box_y := lerpf(212.0, 174.0, lift_p)
	_draw_big_cardboard_box(_pov_canvas, Vector2(box_x, box_y), 74.0, 46.0, 0.0, 0.0, false)

	# Scrape dust puffs while dragging out
	if pull_p > 0.05 and pull_p < 0.98:
		for d_idx in range(4):
			var dx := box_x - 36.0 - float(d_idx) * 14.0
			var dy := 252.0 - float(d_idx % 2) * 5.0
			_pov_canvas.draw_circle(Vector2(dx, dy), 5.0 - float(d_idx) * 0.8, Color(0.84, 0.80, 0.76, 0.45 * (1.0 - pull_p)))

	# Bed overhang over the dark cavity (green pillow + cream sheet + zig-zag blanket + wood frame & front post)
	_pov_canvas.draw_rect(Rect2(0.0, 44.0, 276.0, 38.0), Color("#7e8a45")) # olive bedspread trim
	_pov_canvas.draw_rect(Rect2(0.0, 82.0, 276.0, 86.0), Color("#cbb99b")) # striped patterned blanket
	for b_line in range(6):
		_pov_canvas.draw_line(Vector2(0.0, 96.0 + float(b_line) * 12.0), Vector2(276.0, 96.0 + float(b_line) * 12.0), Color("#e6dcc6"), 2.0)
	_pov_canvas.draw_rect(Rect2(0.0, 168.0, 276.0, 24.0), Color("#6d4225")) # wooden side rail
	_pov_canvas.draw_rect(Rect2(0.0, 168.0, 276.0, 24.0), Color("#2d190c"), false, 2.0)
	_pov_canvas.draw_rect(Rect2(246.0, 168.0, 28.0, 96.0), Color("#59341d")) # right front wooden bed leg
	_pov_canvas.draw_rect(Rect2(246.0, 168.0, 28.0, 96.0), Color("#2d190c"), false, 2.0)

	# Girl kneeling on floor facing LEFT, reaching under bed -> pulling box back
	var lean_x := lerpf(382.0, 398.0, pull_p)
	var stand_lift := lift_p * 18.0
	var hand_x := box_x + 36.0
	var hand_y := lerpf(lerpf(218.0, 232.0, reach_p), 192.0, lift_p)
	_draw_kneeling_girl_side(_pov_canvas, Vector2(lean_x, 268.0 - stand_lift), Vector2(hand_x, hand_y), reach_p)

	# Orange tabby cat watching curiously beside her knees
	var cat_bob := sin(_global_t * 6.0) * 1.5
	_draw_closeup_cat(_pov_canvas, Vector2(510.0, 266.0 + cat_bob), true)


func _draw_pov_unbox() -> void:
	# POV Shot B: Tabletop Unboxing Close-Up (Box on table -> flaps fold open -> miniature lifted up cleanly)
	var p := clampf(_pov_t / T_POV_UNBOX, 0.0, 1.0)
	var set_p := clampf(p / 0.22, 0.0, 1.0)
	var open_p := clampf((p - 0.24) / 0.30, 0.0, 1.0)
	open_p = open_p * open_p * (3.0 - 2.0 * open_p)
	var lift_p := clampf((p - 0.56) / 0.34, 0.0, 1.0)
	lift_p = 1.0 - pow(1.0 - lift_p, 3.0)

	# Soft bedroom backdrop behind wooden table
	_pov_canvas.draw_rect(Rect2(0.0, 24.0, 640.0, 210.0), Color("#e5cda7"))
	for i in range(16):
		if i % 2 == 0:
			_pov_canvas.draw_rect(Rect2(float(i) * 40.0, 24.0, 20.0, 210.0), Color("#dac096"))
	# Warm bedroom lamp glow top-left
	_pov_canvas.draw_circle(Vector2(104.0, 118.0), 86.0, Color(1.0, 0.90, 0.62, 0.20))

	# Wooden Cabinet / Pedestal Table spanning foreground
	_pov_canvas.draw_rect(Rect2(0.0, 224.0, 640.0, 112.0), Color("#cb9863"))
	_pov_canvas.draw_rect(Rect2(0.0, 224.0, 640.0, 6.0), Color("#e2b480"))
	_pov_canvas.draw_rect(Rect2(0.0, 276.0, 640.0, 60.0), Color("#ab7544"))
	_pov_canvas.draw_line(Vector2(0.0, 276.0), Vector2(640.0, 276.0), Color("#57341a"), 2.0)

	# Cat head & paws peeking up over right edge of table
	_draw_closeup_cat(_pov_canvas, Vector2(534.0, 260.0), true)

	# Cardboard Box placed down onto wood table (set_p lowers it into place with small bounce)
	var drop_y := lerpf(154.0, 208.0, set_p) - sin(clampf(set_p * 1.15, 0.0, 1.0) * PI) * 8.0 * (1.0 - open_p)
	var mini_y := lerpf(drop_y + 10.0, 128.0, lift_p)

	# Warm golden aura when open
	if open_p > 0.2:
		var glow_a := clampf((open_p - 0.2) * 1.2, 0.0, 1.0) * 0.28
		_pov_canvas.draw_circle(Vector2(320.0, drop_y - 10.0), 68.0, Color(1.0, 0.88, 0.52, glow_a))

	# Draw back & base of cardboard box first
	_draw_big_cardboard_box(_pov_canvas, Vector2(320.0, drop_y), 132.0, 82.0, open_p, 0.0, true, false)

	# Glass miniature lifted smoothly up out of box once flaps open!
	if open_p > 0.35:
		var m_alpha := clampf((open_p - 0.35) / 0.3, 0.0, 1.0)
		_draw_miniature_bedroom_cube(_pov_canvas, Vector2(320.0, mini_y), Vector2(88.0, 74.0), 0.0, 0.0, 0.0, m_alpha)

	# Draw front lip + open flaps in front of base of miniature while rising
	_draw_big_cardboard_box(_pov_canvas, Vector2(320.0, drop_y), 132.0, 82.0, open_p, 0.0, false, true)

	# Girl's two yellow-sleeved hands: lowering box -> opening flaps -> gripping & lifting miniature out!
	if open_p < 0.05:
		_draw_pov_hand(_pov_canvas, Vector2(236.0, drop_y + 24.0), true, 0.0)
		_draw_pov_hand(_pov_canvas, Vector2(404.0, drop_y + 24.0), false, 0.0)
	elif lift_p <= 0.02:
		var spread := open_p * 34.0
		_draw_pov_hand(_pov_canvas, Vector2(276.0 - spread, drop_y - 34.0), true, -0.3 * open_p)
		_draw_pov_hand(_pov_canvas, Vector2(364.0 + spread, drop_y - 34.0), false, 0.3 * open_p)
	else:
		_draw_pov_hand(_pov_canvas, Vector2(264.0, mini_y + 12.0), true, 0.1)
		_draw_pov_hand(_pov_canvas, Vector2(376.0, mini_y + 12.0), false, -0.1)


func _draw_pov_tilt() -> void:
	# POV Shot C: Macro Close-up of the Glass Miniature Bedroom (hand nudges corner -> lets go -> self-tilts!)
	var t := _pov_t
	var nudge_p := clampf(t / 0.48, 0.0, 1.0)
	var hand_away_p := clampf((t - 0.72) / 0.35, 0.0, 1.0)
	var self_tilt_p := clampf((t - 1.25) / 0.75, 0.0, 1.0)
	self_tilt_p = 1.0 - pow(1.0 - self_tilt_p, 2.6)

	var cold_p := clampf((t - 1.25) / 1.10, 0.0, 1.0)
	var bg_col := Color("#e5cca6").lerp(Color("#252a48"), cold_p)
	_pov_canvas.draw_rect(Rect2(0.0, 24.0, 640.0, 224.0), bg_col)
	var wood_col := Color("#c8935d").lerp(Color("#4c4c70"), cold_p)
	_pov_canvas.draw_rect(Rect2(0.0, 246.0, 640.0, 90.0), wood_col)
	_pov_canvas.draw_line(Vector2(0.0, 246.0), Vector2(640.0, 246.0), Color("#462815"), 2.0)

	var tilt_deg := 6.5 * nudge_p - 30.5 * self_tilt_p
	var interior_slide := self_tilt_p * 14.0
	var cube_center := Vector2(320.0, 174.0)

	if cold_p > 0.1:
		_pov_canvas.draw_circle(cube_center, 94.0 + 18.0 * sin(t * 9.0), Color(0.45, 0.68, 1.0, 0.16 * cold_p))

	_draw_miniature_bedroom_cube(_pov_canvas, cube_center, Vector2(150.0, 118.0), tilt_deg, interior_slide, cold_p, 1.0)

	# Hand nudges left upper corner then pulls completely off-screen
	if hand_away_p < 0.99:
		var hand_pos := Vector2(228.0, 134.0 + nudge_p * 6.0).lerp(Vector2(110.0, 296.0), hand_away_p)
		_draw_pov_hand(_pov_canvas, hand_pos, true, 0.25 * (1.0 - hand_away_p))


# ── Detailed Pixel-Styled POV Helpers ────────────────────────────────────────

func _draw_big_cardboard_box(c: Node2D, center: Vector2, bw: float, bh: float, open_p: float, dust_a: float, draw_back: bool = true, draw_front: bool = true) -> void:
	var left := center.x - bw * 0.5
	var top := center.y - bh * 0.5
	var rim := Color("#2e1b0f")
	var cb_top := Color("#d79f66")
	var cb_front := Color("#bc7e45")
	var cb_side := Color("#915b2d")
	var cb_inside := Color("#3a2112")
	var tape := Color("#ebe0bd")

	if draw_back:
		if open_p > 0.02:
			# Back open cavity + top back flap
			c.draw_rect(Rect2(left, top - 10.0 * open_p, bw, bh * 0.45), cb_inside)
			c.draw_rect(Rect2(left + 4.0, top - 16.0 * open_p, bw - 8.0, 14.0 * open_p), Color("#a86f3c"))
			c.draw_rect(Rect2(left + 4.0, top - 16.0 * open_p, bw - 8.0, 14.0 * open_p), rim, false, 2.0)
		else:
			# Closed top face + front body
			c.draw_rect(Rect2(left, top, bw, bh * 0.34), cb_top)
			c.draw_rect(Rect2(left, top, bw, bh * 0.34), rim, false, 2.0)
			# Taped seam
			c.draw_rect(Rect2(center.x - bw * 0.14, top + 2.0, bw * 0.28, bh * 0.32), tape)

	if draw_front:
		var body_top := top + bh * 0.32
		var body_h := bh * 0.68
		c.draw_rect(Rect2(left, body_top, bw * 0.78, body_h), cb_front)
		c.draw_rect(Rect2(left + bw * 0.78, body_top, bw * 0.22, body_h), cb_side)
		c.draw_rect(Rect2(left, body_top, bw, body_h), rim, false, 2.0)
		# Faded storage label on cardboard front
		c.draw_rect(Rect2(left + 10.0, body_top + 10.0, bw * 0.26, body_h * 0.36), Color("#e6dec8"))
		c.draw_line(Vector2(left + 14.0, body_top + 16.0), Vector2(left + bw * 0.28, body_top + 16.0), Color("#7d5438"), 1.5)
		if open_p <= 0.25:
			var t_peel := open_p * 4.0
			c.draw_rect(Rect2(center.x - bw * 0.12, body_top - t_peel * 12.0, bw * 0.24, 12.0), tape)
		if open_p > 0.05:
			# Wide swinging left & right cardboard flaps
			var fw := bw * 0.38 * open_p
			var fh := 20.0 * open_p
			var l_poly := PackedVector2Array([
				Vector2(left, body_top),
				Vector2(left - fw, body_top - fh),
				Vector2(left - fw + 6.0, body_top - fh - 10.0),
				Vector2(left + 10.0, body_top - 4.0),
			])
			c.draw_colored_polygon(l_poly, cb_top)
			var l_ring := l_poly.duplicate()
			l_ring.append(l_poly[0])
			c.draw_polyline(l_ring, rim, 2.0)
			var r_x := left + bw
			var r_poly := PackedVector2Array([
				Vector2(r_x, body_top),
				Vector2(r_x + fw, body_top - fh),
				Vector2(r_x + fw - 6.0, body_top - fh - 10.0),
				Vector2(r_x - 10.0, body_top - 4.0),
			])
			c.draw_colored_polygon(r_poly, cb_top)
			var r_ring := r_poly.duplicate()
			r_ring.append(r_poly[0])
			c.draw_polyline(r_ring, rim, 2.0)
		if dust_a >= 0.0:
			c.draw_circle(Vector2(left + 12.0, body_top + 4.0), 3.0, Color(0.84, 0.83, 0.80, 0.35))


func _draw_miniature_bedroom_cube(c: Node2D, center: Vector2, sz: Vector2, tilt_deg: float, slide_x: float, cold_p: float, alpha: float) -> void:
	var old_xform := Transform2D.IDENTITY
	var rad := deg_to_rad(tilt_deg)
	c.draw_set_transform(center, rad, Vector2.ONE)

	var hw := sz.x * 0.5
	var hh := sz.y * 0.5
	var rim := Color("#233247", alpha)
	var wall_col := Color("#efd8b3", alpha).lerp(Color("#707ca8", alpha), cold_p)
	var floor_col := Color("#c67f45", alpha).lerp(Color("#4c567e", alpha), cold_p)
	var glass_tint := Color(0.68, 0.88, 1.0, 0.24 * alpha)

	# Outer glass case & interior walls matching Bedroom.gd!
	c.draw_rect(Rect2(-hw, -hh, sz.x, sz.y), wall_col)
	c.draw_rect(Rect2(-hw, 6.0, sz.x, hh - 6.0), floor_col)
	c.draw_line(Vector2(-hw, 6.0), Vector2(hw, 6.0), Color("#59321b", alpha), 2.0)

	# Tiny bedroom props inside miniature (matching Bedroom.gd! Slide inside when tilting!)
	var sx := clampf(-slide_x, -16.0, 16.0)
	# Tiny door left, notice board & window right
	c.draw_rect(Rect2(-hw + 10.0, -hh + 12.0, 14.0, hh - 6.0), Color("#6e4427", alpha))
	c.draw_rect(Rect2(10.0, -hh + 12.0, 16.0, 12.0), Color("#916238", alpha))
	c.draw_rect(Rect2(hw - 26.0, -hh + 10.0, 16.0, 20.0), Color(0.95, 0.90, 0.65, alpha).lerp(Color(0.55, 0.64, 0.95, alpha), cold_p))

	# Tiny sliding bed + nightstand + lamp + dresser!
	c.draw_rect(Rect2(-hw + 24.0 + sx, -2.0, 28.0, 22.0), Color("#7f8948", alpha))
	c.draw_rect(Rect2(-hw + 24.0 + sx, 10.0, 28.0, 14.0), Color("#d7c3a1", alpha))
	c.draw_rect(Rect2(-6.0 + sx * 0.7, 2.0, 12.0, 14.0), Color("#c2894f", alpha))
	c.draw_circle(Vector2(0.0 + sx * 0.7, -2.0), 4.0, Color("#ffe388", alpha))
	c.draw_rect(Rect2(hw - 30.0 + sx * 0.8, 2.0, 22.0, 16.0), Color("#d5b68f", alpha))

	# Beveled glass panes & diagonal specular reflection streaks + wooden base
	c.draw_rect(Rect2(-hw, -hh, sz.x, sz.y), glass_tint)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-hw + 6.0, -hh + 4.0), Vector2(-hw + 22.0, -hh + 4.0), Vector2(-hw + 6.0, hh - 8.0)]), Color(1.0, 1.0, 1.0, 0.22 * alpha))
	c.draw_colored_polygon(PackedVector2Array([Vector2(hw - 22.0, -hh + 4.0), Vector2(hw - 8.0, -hh + 4.0), Vector2(hw - 26.0, hh - 6.0)]), Color(1.0, 1.0, 1.0, 0.14 * alpha))
	c.draw_rect(Rect2(-hw, -hh, sz.x, sz.y), rim, false, 2.5)
	c.draw_rect(Rect2(-hw - 3.0, hh - 4.0, sz.x + 6.0, 8.0), Color("#734525", alpha))
	c.draw_rect(Rect2(-hw - 3.0, hh - 4.0, sz.x + 6.0, 8.0), Color("#26150b", alpha), false, 2.0)

	c.draw_set_transform_matrix(old_xform)


func _draw_kneeling_girl_side(c: Node2D, base: Vector2, hand_pos: Vector2, reach_p: float) -> void:
	# Side-angle kneeling Girl matching girl.png's colors (yellow cropped jacket, dark blue pants, twin buns + headband)
	var outline := Color("#1c1518")
	var skin := Color("#ffe0c4")
	var hair := Color("#362018")
	var yellow := Color("#ffd126")
	var navy := Color("#232a3c")
	var belt := Color("#784826")
	var red_accent := Color("#d94c38")

	var bx := base.x
	var by := base.y
	var lean := -reach_p * 14.0

	# Kneeling dark-blue baggy legs + red stripe + yellow sneaker behind
	c.draw_rect(Rect2(bx - 12.0, by - 22.0, 56.0, 22.0), navy)
	c.draw_rect(Rect2(bx - 12.0, by - 22.0, 56.0, 22.0), outline, false, 2.0)
	c.draw_rect(Rect2(bx + 18.0, by - 12.0, 24.0, 4.0), red_accent)
	c.draw_rect(Rect2(bx + 42.0, by - 12.0, 14.0, 12.0), yellow) # sneaker
	c.draw_rect(Rect2(bx + 42.0, by - 12.0, 14.0, 12.0), outline, false, 1.5)

	# Torso & brown belt leaning slightly forward
	var shoulder := Vector2(bx + 6.0 + lean, by - 58.0)
	c.draw_rect(Rect2(shoulder.x - 10.0, shoulder.y, 28.0, 36.0), yellow)
	c.draw_rect(Rect2(shoulder.x - 10.0, shoulder.y, 28.0, 36.0), outline, false, 2.0)
	c.draw_rect(Rect2(shoulder.x - 10.0, shoulder.y + 30.0, 28.0, 6.0), belt)

	# Head & twin hair buns + checkered headband
	var head := shoulder + Vector2(-4.0, -28.0)
	c.draw_rect(Rect2(head.x, head.y, 26.0, 26.0), skin)
	c.draw_rect(Rect2(head.x + 8.0, head.y - 4.0, 22.0, 28.0), hair) # back hair
	c.draw_rect(Rect2(head.x - 2.0, head.y - 4.0, 24.0, 10.0), hair) # bangs
	c.draw_circle(head + Vector2(14.0, -7.0), 8.0, hair) # hair bun
	c.draw_rect(Rect2(head.x + 1.0, head.y - 2.0, 22.0, 5.0), Color("#eceef5")) # headband
	c.draw_rect(Rect2(head.x + 6.0, head.y - 2.0, 5.0, 5.0), Color("#252834"))
	c.draw_rect(Rect2(head.x + 16.0, head.y - 2.0, 5.0, 5.0), Color("#252834"))
	c.draw_rect(Rect2(head.x + 3.0, head.y + 11.0, 4.0, 5.0), Color("#3885c7")) # eye focused left under bed

	# Reaching arms (yellow jacket sleeves extending all the way to grip box!)
	var arm_pts := PackedVector2Array([
		shoulder + Vector2(2.0, 10.0),
		hand_pos + Vector2(10.0, -6.0),
		hand_pos + Vector2(10.0, 8.0),
		shoulder + Vector2(8.0, 22.0),
	])
	c.draw_colored_polygon(arm_pts, yellow)
	c.draw_polyline(arm_pts + PackedVector2Array([arm_pts[0]]), outline, 2.0)
	c.draw_rect(Rect2(hand_pos.x, hand_pos.y - 5.0, 12.0, 11.0), skin)
	c.draw_rect(Rect2(hand_pos.x, hand_pos.y - 5.0, 12.0, 11.0), outline, false, 1.5)


func _draw_closeup_cat(c: Node2D, base: Vector2, look_left: bool) -> void:
	var dir := -1.0 if look_left else 1.0
	var fur := Color("#eaa574")
	var cream := Color("#fde1ca")
	var stripe := Color("#8a4a24")
	var outline := Color("#2c160b")

	var x := base.x
	var y := base.y
	# Tail curled up behind
	c.draw_rect(Rect2(x - dir * 24.0, y - 34.0, 8.0, 24.0), fur)
	c.draw_rect(Rect2(x - dir * 24.0, y - 34.0, 8.0, 24.0), outline, false, 1.5)
	# Body & chest
	c.draw_rect(Rect2(x - 16.0, y - 24.0, 32.0, 24.0), fur)
	c.draw_rect(Rect2(x - 10.0, y - 20.0, 16.0, 18.0), cream)
	c.draw_rect(Rect2(x - 16.0, y - 24.0, 32.0, 24.0), outline, false, 2.0)
	# Head & triangular ears
	c.draw_rect(Rect2(x - 15.0, y - 46.0, 30.0, 24.0), fur)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x - 14.0, y - 46.0), Vector2(x - 10.0, y - 58.0), Vector2(x - 3.0, y - 46.0)]), stripe)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x + 3.0, y - 46.0), Vector2(x + 10.0, y - 58.0), Vector2(x + 14.0, y - 46.0)]), stripe)
	c.draw_rect(Rect2(x - 15.0, y - 46.0, 30.0, 24.0), outline, false, 2.0)
	# Big dark eyes & pink cheeks
	c.draw_rect(Rect2(x - 9.0, y - 38.0, 4.0, 6.0), Color("#1e2030"))
	c.draw_rect(Rect2(x + 3.0, y - 38.0, 4.0, 6.0), Color("#1e2030"))
	c.draw_rect(Rect2(x - 12.0, y - 31.0, 4.0, 2.0), Color("#e58a8c"))
	c.draw_rect(Rect2(x + 6.0, y - 31.0, 4.0, 2.0), Color("#e58a8c"))


func _draw_pov_hand(c: Node2D, pos: Vector2, is_left: bool, rot_rad: float) -> void:
	var old_xform := Transform2D.IDENTITY
	c.draw_set_transform(pos, rot_rad, Vector2.ONE)
	var side := -1.0 if is_left else 1.0
	var outline := Color("#23191d")
	# Yellow cropped jacket sleeve + navy cuff + hand
	c.draw_rect(Rect2(side * 26.0 - 24.0, -8.0, 48.0, 22.0), Color("#ffd126"))
	c.draw_rect(Rect2(side * 26.0 - 24.0, -8.0, 48.0, 22.0), outline, false, 2.0)
	c.draw_rect(Rect2(side * 4.0 - 5.0, -7.0, 10.0, 20.0), Color("#232a3c"))
	c.draw_rect(Rect2(-10.0, -6.0, 20.0, 16.0), Color("#ffe0c4"))
	c.draw_rect(Rect2(-10.0, -6.0, 20.0, 16.0), outline, false, 2.0)
	c.draw_set_transform_matrix(old_xform)


func _draw_skip_ring() -> void:
	var c := Vector2(9.0, 9.0)
	_skip_ring.draw_arc(c, 6.5, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.30), 1.2)
	if _skip_hold_t > 0.0:
		_skip_ring.draw_arc(c, 6.5, -PI * 0.5, -PI * 0.5 + TAU * (_skip_hold_t / SKIP_HOLD_SEC), 24, Color("#ffe28a"), 1.6)
