class_name MiniatureDoubleSequence
extends Node2D

signal sequence_finished

enum Beat {
	DISCOVERY,
	SPOT_DOUBLE,
	CREEPY_SMILE,
	PAPER_BALL,
	REVEAL_MESSAGE,
	ENDING_SHOT,
}

const SCREEN_SIZE := Vector2(640.0, 360.0)
const CENTER := Vector2(320.0, 180.0)

const T_DISCOVERY := 2.40
const T_SPOT_DOUBLE := 2.25
const T_CREEPY_SMILE := 3.45
const T_PAPER_BALL := 2.85
const T_REVEAL_MESSAGE := 4.70

var is_embedded: bool = false
var _standalone_done: bool = false
var _missing_assets: Array[String] = []
var _tex := {}

var _beat: int = Beat.DISCOVERY
var _beat_t: float = 0.0
var _global_t: float = 0.0
var _blink_t: float = 1.6
var _blinking: bool = false
var _blink_prog: float = 0.0

# Fixed straight-on room stage (exact Bedroom.gd coordinates, camera fixed 1.0x)
var _cam: Camera2D
var _modulate: CanvasModulate
var _world_canvas_layer: CanvasLayer
var _room_world: Node2D
var _ysort: Node2D
var _sunlight_fx: Node2D
var _shadow_aura_fx: Node2D
var _sort_entities: Array[Node2D] = []

var _showcase_node: Node2D
var _showcase_glass_overlay: Node2D
var _double_node: Node2D
var _double_sprite: Sprite2D

var _girl_node: Node2D
var _girl_sprite: Sprite2D
var _girl_emote_node: Node2D
var _girl_emote: String = ""
var _girl_emote_t: float = 0.0

# Paper ball animation (world space + zoomed showcase inset)
var _paper_ball_node: Node2D
var _paper_ball_pos: Vector2 = Vector2(342.0, 134.0)
var _paper_trail_pts: Array[Vector2] = []
var _paper_trail_fx: Node2D
var _paper_land_sfx_done: bool = false
var _paper_unfold_sfx_done: bool = false
var _double_sting_done: bool = false
var _read_shock_done: bool = false
var _bend_done: bool = false

# Crisp 2D Pixel HUD: fixed camera + 2.2x Showcase Magnifier Inset + Unfolded Message Card
var _hud: CanvasLayer
var _event_panel: PanelContainer
var _event_lbl: Label

var _zoom_inset_panel: PanelContainer
var _zoom_inset_title: Label
var _zoom_inset_canvas: Control

var _note_panel: PanelContainer
var _note_canvas: Control

var _dlg_panel: PanelContainer
var _orig_port: TextureRect
var _double_port_frame: PanelContainer
var _double_port: TextureRect
var _speaker_bg: ColorRect
var _speaker_lbl: Label
var _dlg_text_lbl: Label
var _dlg_cursor: Label
var _dlg_full_text: String = ""
var _dlg_chars_shown: float = 0.0

var _continue_pill: PanelContainer
var _continue_lbl: Label
var _can_finish: bool = false


static func launch(parent_host: Node) -> MiniatureDoubleSequence:
	var inst := MiniatureDoubleSequence.new()
	inst.is_embedded = true
	parent_host.add_child(inst)
	return inst


func _ready() -> void:
	_load_assets()
	_build_bedroom_fixed_stage()
	_build_camera_and_lighting()
	_build_hud()
	_enter_beat(Beat.DISCOVERY)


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
	}
	for k in paths.keys():
		var t := Player._load_tex(String(paths[k]))
		if t == null:
			_missing_assets.append(String(paths[k]))
		_tex[k] = t

	for expr in ["curious", "curious_blink", "surprised", "fear", "look_down"]:
		var gtex := _make_girl_variant_tex(expr)
		_tex["girl_" + expr] = gtex
		_tex["girl_port_" + expr] = _crop_portrait(gtex, Rect2i(1, 1, 29, 29))

	for dmode in ["away", "turn", "smirk", "creepy", "throw"]:
		var dtex := _make_double_variant_tex(dmode)
		_tex["double_" + dmode] = dtex
		_tex["double_port_" + dmode] = _crop_portrait(dtex, Rect2i(1, 1, 29, 29))

	_tex["paper_ball"] = _make_paper_ball_tex()


func _make_girl_variant_tex(expr: String) -> Texture2D:
	var base: Texture2D = _tex.get("girl", null)
	if base == null:
		return Player._create_placeholder_tex(31, 80, Color("#ffd126"))
	var src := base.get_image()
	if src == null or src.is_empty():
		return base
	var img := src.duplicate() as Image
	var skin := Color("#fbe4cf")
	var lash := Color("#231926")
	var sclera := Color("#fffcf7")
	var blue := Color("#4d98cf")
	var pupil := Color("#1c2438")

	if expr == "curious_blink":
		for ex in [11, 19]:
			for dy in range(4):
				for dx in range(-1, 2):
					_set_px(img, ex + dx, 22 + dy, skin)
			for dx in range(-1, 2):
				_set_px(img, ex + dx, 24, lash)
	elif expr == "surprised" or expr == "fear":
		for ex in [11, 19]:
			for dy in range(4):
				for dx in range(-2, 3):
					_set_px(img, ex + dx, 22 + dy, sclera)
			for dy in range(1, 3):
				for dx in range(-1, 2):
					_set_px(img, ex + dx, 22 + dy, blue)
			_set_px(img, ex, 23, pupil)
			_set_px(img, ex - 1, 22, sclera)
		if expr == "fear":
			_set_px(img, 15, 27, lash)
	elif expr == "look_down":
		for ex in [11, 19]:
			for dy in range(4):
				for dx in range(-2, 3):
					_set_px(img, ex + dx, 22 + dy, sclera)
			for dx in range(-1, 2):
				_set_px(img, ex + dx, 22, skin)
				_set_px(img, ex + dx, 23, lash)
				_set_px(img, ex + dx, 24, blue)
				_set_px(img, ex + dx, 25, pupil)
	return ImageTexture.create_from_image(img)


func _make_double_variant_tex(mode: String) -> Texture2D:
	var base: Texture2D = _tex.get("girl", null)
	if base == null:
		return Player._create_placeholder_tex(31, 80, Color("#2a1746"))
	var src := base.get_image()
	if src == null or src.is_empty():
		return base
	var img := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
	for y in range(src.get_height()):
		for x in range(src.get_width()):
			var px := src.get_pixel(x, y)
			if px.a < 0.08:
				continue
			var lum := 0.299 * px.r + 0.587 * px.g + 0.114 * px.b
			var sh := Color(
				clampf(lum * 0.27 + 0.04, 0.04, 0.34),
				clampf(lum * 0.15 + 0.02, 0.02, 0.20),
				clampf(lum * 0.44 + 0.08, 0.08, 0.52),
				px.a
			)
			img.set_pixel(x, y, sh)

	var eye_glow := Color("#ff4652")
	var dark_void := Color("#12071c")
	var teeth := Color("#f0e9fa")
	var shadow_crease := Color("#785e96")

	if mode == "away":
		for px in [12, 13, 20]:
			_set_px(img, px, 24, Color("#6e2438"))
	else:
		for ex in [11, 19]:
			_set_px(img, ex, 24, eye_glow)
			_set_px(img, ex + 1, 24, Color("#b82436"))
			_set_px(img, ex, 25, eye_glow)
			_set_px(img, ex + 1, 25, eye_glow)

	if mode == "smirk":
		for mx in range(13, 18):
			_set_px(img, mx, 27, teeth)
		_set_px(img, 12, 26, shadow_crease)
		_set_px(img, 18, 26, shadow_crease)
	elif mode == "creepy" or mode == "throw":
		for mx in range(10, 21):
			_set_px(img, mx, 26, dark_void)
			_set_px(img, mx, 27, teeth if (mx % 2 == 0 or mx in [12, 18]) else dark_void)
			_set_px(img, mx, 28, dark_void)
		_set_px(img, 9, 25, dark_void)
		_set_px(img, 10, 26, teeth)
		_set_px(img, 21, 25, dark_void)
		_set_px(img, 20, 26, teeth)

	if mode == "throw":
		for dy in range(41, 47):
			for dx in range(3, 8):
				_set_px(img, dx, dy, Color("#341c52"))
		_set_px(img, 3, 41, dark_void)
		_set_px(img, 3, 42, Color("#563280"))

	return ImageTexture.create_from_image(img)


func _make_paper_ball_tex() -> Texture2D:
	# High-contrast 9x9 pixel crumpled white paper ball so clearly visible at 1x & 2.2x
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	var rim := Color("#2c2230")
	var white := Color("#fffdf6")
	var fold := Color("#cfc6b9")
	for y in range(1, 8):
		for x in range(1, 8):
			if (x == 1 or x == 7) and (y == 1 or y == 7):
				continue
			var edge := (x == 1 or x == 7 or y == 1 or y == 7)
			img.set_pixel(x, y, rim if edge else (fold if (x + y * 2) % 3 == 0 else white))
	img.set_pixel(3, 3, white)
	img.set_pixel(4, 3, white)
	img.set_pixel(4, 4, fold)
	img.set_pixel(5, 4, white)
	return ImageTexture.create_from_image(img)


func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)


func _crop_portrait(tex: Texture2D, region: Rect2i) -> Texture2D:
	if tex == null:
		return null
	var src := tex.get_image()
	if src == null or src.is_empty():
		return tex
	var w := mini(region.size.x, src.get_width() - region.position.x)
	var h := mini(region.size.y, src.get_height() - region.position.y)
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.blit_rect(src, Rect2i(region.position, Vector2i(w, h)), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)


func _build_bedroom_fixed_stage() -> void:
	_room_world = Node2D.new()
	_room_world.name = "BedroomWorld"
	_room_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if is_embedded:
		_world_canvas_layer = CanvasLayer.new()
		_world_canvas_layer.layer = 31
		add_child(_world_canvas_layer)
		_world_canvas_layer.add_child(_room_world)
	else:
		add_child(_room_world)

	var bg := Node2D.new()
	bg.name = "BedroomBackdrop"
	bg.z_index = -10
	bg.draw.connect(_draw_bedroom_bg.bind(bg))
	_room_world.add_child(bg)

	_ysort = Node2D.new()
	_ysort.name = "YSortLayer"
	_ysort.z_index = 0
	_room_world.add_child(_ysort)

	_add_prop("Bed", _tex.get("bed"), Vector2(192.0, 216.0), Vector2(103.0, 128.0))
	var ns := _add_prop("Nightstand", _tex.get("drawer"), Vector2(276.0, 166.0), Vector2(43.0, 50.0))
	var lamp := Sprite2D.new()
	lamp.texture = _tex.get("lamp")
	lamp.position = Vector2(0.0, -48.0)
	lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ns.add_child(lamp)

	_showcase_node = _add_prop("MiniatureShowcase", _tex.get("showcase"), Vector2(346.0, 188.0), Vector2(62.0, 96.0))
	_add_prop("Dresser", _tex.get("dresser"), Vector2(562.0, 176.0), Vector2(119.0, 70.0))

	_double_node = Node2D.new()
	_double_node.name = "MiniatureDouble"
	_double_node.position = Vector2(0.0, -43.0)
	_double_node.z_index = 2
	_double_sprite = Sprite2D.new()
	_double_sprite.texture = _tex.get("double_away")
	_double_sprite.scale = Vector2(0.36, 0.36)
	_double_sprite.position = Vector2(0.0, -14.0)
	_double_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_double_node.add_child(_double_sprite)
	_showcase_node.add_child(_double_node)

	_showcase_glass_overlay = Node2D.new()
	_showcase_glass_overlay.z_index = 3
	_showcase_glass_overlay.draw.connect(_draw_glass_sheen)
	_showcase_node.add_child(_showcase_glass_overlay)

	_girl_node = Node2D.new()
	_girl_node.name = "OriginalGirl"
	_girl_node.position = Vector2(304.0, 200.0)
	var gshad := Sprite2D.new()
	gshad.texture = Player._create_oval_shadow_tex(22, 9, 0.34)
	_girl_node.add_child(gshad)
	_girl_sprite = Sprite2D.new()
	_girl_sprite.texture = _tex.get("girl_curious")
	_girl_sprite.position = Vector2(0.0, -38.0)
	_girl_sprite.flip_h = true
	_girl_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_girl_node.add_child(_girl_sprite)

	_girl_emote_node = Node2D.new()
	_girl_emote_node.position = Vector2(0.0, -88.0)
	_girl_emote_node.z_index = 400
	_girl_emote_node.visible = false
	_girl_emote_node.draw.connect(_draw_emote_bubble)
	_girl_node.add_child(_girl_emote_node)

	_ysort.add_child(_girl_node)
	_sort_entities.append(_girl_node)

	_paper_trail_fx = Node2D.new()
	_paper_trail_fx.z_index = 385
	_paper_trail_fx.draw.connect(_draw_paper_trail)
	_room_world.add_child(_paper_trail_fx)

	_paper_ball_node = Node2D.new()
	_paper_ball_node.name = "CrumpledPaperBall"
	_paper_ball_node.position = _paper_ball_pos
	_paper_ball_node.visible = false
	var pb_shad := Sprite2D.new()
	pb_shad.texture = Player._create_oval_shadow_tex(12, 5, 0.30)
	pb_shad.position = Vector2(0.0, 3.0)
	_paper_ball_node.add_child(pb_shad)
	var pb_spr := Sprite2D.new()
	pb_spr.texture = _tex.get("paper_ball")
	pb_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper_ball_node.add_child(pb_spr)
	_ysort.add_child(_paper_ball_node)
	_sort_entities.append(_paper_ball_node)

	_shadow_aura_fx = Node2D.new()
	_shadow_aura_fx.z_index = -3
	_shadow_aura_fx.draw.connect(_draw_shadow_aura)
	_room_world.add_child(_shadow_aura_fx)

	_sunlight_fx = Node2D.new()
	_sunlight_fx.z_index = 395
	_sunlight_fx.draw.connect(_draw_sunbeams)
	_room_world.add_child(_sunlight_fx)


func _add_prop(pname: String, tex: Texture2D, bottom_pos: Vector2, fallback_sz: Vector2) -> Node2D:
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
	_ysort.add_child(n)
	_sort_entities.append(n)
	return n


func _build_camera_and_lighting() -> void:
	_modulate = CanvasModulate.new()
	_modulate.color = Color.WHITE
	if is_embedded and _world_canvas_layer != null:
		_world_canvas_layer.add_child(_modulate)
	else:
		add_child(_modulate)
		# Camera locked strictly straight-on at 1.0x (close-ups happen in HUD inset!)
		_cam = Camera2D.new()
		_cam.position = CENTER
		_cam.zoom = Vector2.ONE
		_cam.enabled = true
		add_child(_cam)
		_cam.make_current()


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 32
	add_child(_hud)

	_event_panel = PanelContainer.new()
	_event_panel.position = Vector2(44.0, 14.0)
	_event_panel.size = Vector2(360.0, 26.0)
	_event_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_panel.visible = false
	var es := StyleBoxFlat.new()
	es.bg_color = Color(0.08, 0.06, 0.14, 0.86)
	es.border_color = Color("#8f6bb8")
	es.set_border_width_all(2)
	es.set_corner_radius_all(4)
	_event_panel.add_theme_stylebox_override("panel", es)
	_hud.add_child(_event_panel)

	var bold_font := SystemFont.new()
	bold_font.font_names = PackedStringArray(["Arial Black", "Helvetica Neue", "DejaVu Sans"])
	bold_font.font_weight = 900

	_event_lbl = Label.new()
	_event_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_lbl.add_theme_font_override("font", bold_font)
	_event_lbl.add_theme_font_size_override("font_size", 11)
	_event_lbl.add_theme_color_override("font_color", Color("#f4e8ff"))
	_event_lbl.add_theme_color_override("font_outline_color", Color("#090612"))
	_event_lbl.add_theme_constant_override("outline_size", 3)
	_event_panel.add_child(_event_lbl)

	# ── 2.2x Showcase Magnifier Inset (keeps room camera fixed while showing Double & Paper Throw clearly!)
	_zoom_inset_panel = PanelContainer.new()
	_zoom_inset_panel.position = Vector2(422.0, 44.0)
	_zoom_inset_panel.size = Vector2(196.0, 196.0)
	_zoom_inset_panel.pivot_offset = Vector2(98.0, 98.0)
	_zoom_inset_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_zoom_inset_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_inset_panel.visible = false
	var zs := StyleBoxFlat.new()
	zs.bg_color = Color("#130e1c")
	zs.border_color = Color("#c89d60")
	zs.set_border_width_all(3)
	zs.set_corner_radius_all(6)
	_zoom_inset_panel.add_theme_stylebox_override("panel", zs)
	_hud.add_child(_zoom_inset_panel)

	var zm := MarginContainer.new()
	zm.add_theme_constant_override("margin_left", 6)
	zm.add_theme_constant_override("margin_right", 6)
	zm.add_theme_constant_override("margin_top", 4)
	zm.add_theme_constant_override("margin_bottom", 6)
	_zoom_inset_panel.add_child(zm)

	var zv := VBoxContainer.new()
	zv.add_theme_constant_override("separation", 3)
	zm.add_child(zv)

	_zoom_inset_title = Label.new()
	_zoom_inset_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_inset_title.add_theme_font_size_override("font_size", 8)
	_zoom_inset_title.add_theme_color_override("font_color", Color("#ffe09e"))
	_zoom_inset_title.text = "SHOWCASE CLOSE-UP (1.85x)"
	zv.add_child(_zoom_inset_title)

	_zoom_inset_canvas = Control.new()
	_zoom_inset_canvas.custom_minimum_size = Vector2(180.0, 166.0)
	_zoom_inset_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_zoom_inset_canvas.clip_contents = true
	_zoom_inset_canvas.draw.connect(_draw_zoom_inset)
	zv.add_child(_zoom_inset_canvas)

	# ── Unfolded Handwritten Threatening Note ("I WILL REPLACE YOU SOON.")
	_note_panel = PanelContainer.new()
	_note_panel.position = Vector2(406.0, 62.0)
	_note_panel.size = Vector2(212.0, 134.0)
	_note_panel.pivot_offset = Vector2(106.0, 67.0)
	_note_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_panel.visible = false
	var ns_sb := StyleBoxFlat.new()
	ns_sb.bg_color = Color(0.08, 0.05, 0.12, 0.90)
	ns_sb.border_color = Color("#d43f52")
	ns_sb.set_border_width_all(2)
	ns_sb.set_corner_radius_all(6)
	_note_panel.add_theme_stylebox_override("panel", ns_sb)
	_hud.add_child(_note_panel)

	var nm := MarginContainer.new()
	nm.add_theme_constant_override("margin_left", 6)
	nm.add_theme_constant_override("margin_right", 6)
	nm.add_theme_constant_override("margin_top", 6)
	nm.add_theme_constant_override("margin_bottom", 6)
	_note_panel.add_child(nm)

	_note_canvas = Control.new()
	_note_canvas.custom_minimum_size = Vector2(196.0, 118.0)
	_note_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_note_canvas.draw.connect(_draw_unfolded_note)
	nm.add_child(_note_canvas)

	# ── Classic Adventure RPG Bottom Dialogue Box
	_dlg_panel = PanelContainer.new()
	_dlg_panel.position = Vector2(28.0, 276.0)
	_dlg_panel.size = Vector2(584.0, 68.0)
	_dlg_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dlg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

	var op_frame := PanelContainer.new()
	op_frame.custom_minimum_size = Vector2(50.0, 50.0)
	var op_s := StyleBoxFlat.new()
	op_s.bg_color = Color("#ebe2cd")
	op_s.border_color = Color("#4a6482")
	op_s.set_border_width_all(2)
	op_s.set_corner_radius_all(4)
	op_frame.add_theme_stylebox_override("panel", op_s)
	hbox.add_child(op_frame)

	_orig_port = TextureRect.new()
	_orig_port.texture = _tex.get("girl_port_curious")
	_orig_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_orig_port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	op_frame.add_child(_orig_port)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 3)
	hbox.add_child(text_col)

	var header := HBoxContainer.new()
	text_col.add_child(header)

	_speaker_bg = ColorRect.new()
	_speaker_bg.custom_minimum_size = Vector2(74.0, 14.0)
	_speaker_bg.color = Color("#c84d3b")
	header.add_child(_speaker_bg)

	_speaker_lbl = Label.new()
	_speaker_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speaker_lbl.add_theme_font_size_override("font_size", 8)
	_speaker_lbl.add_theme_color_override("font_color", Color.WHITE)
	_speaker_bg.add_child(_speaker_lbl)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_col.add_child(row)

	_dlg_text_lbl = Label.new()
	_dlg_text_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text_lbl.add_theme_font_size_override("font_size", 10)
	_dlg_text_lbl.add_theme_color_override("font_color", Color("#282430"))
	row.add_child(_dlg_text_lbl)

	_dlg_cursor = Label.new()
	_dlg_cursor.text = "v"
	_dlg_cursor.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_dlg_cursor.add_theme_font_size_override("font_size", 9)
	_dlg_cursor.add_theme_color_override("font_color", Color("#d64538"))
	row.add_child(_dlg_cursor)

	_double_port_frame = PanelContainer.new()
	_double_port_frame.custom_minimum_size = Vector2(50.0, 50.0)
	_double_port_frame.visible = false
	var dp_s := StyleBoxFlat.new()
	dp_s.bg_color = Color("#180f28")
	dp_s.border_color = Color("#a83c54")
	dp_s.set_border_width_all(2)
	dp_s.set_corner_radius_all(4)
	_double_port_frame.add_theme_stylebox_override("panel", dp_s)
	hbox.add_child(_double_port_frame)

	_double_port = TextureRect.new()
	_double_port.texture = _tex.get("double_port_away")
	_double_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_double_port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_double_port_frame.add_child(_double_port)

	_continue_pill = PanelContainer.new()
	_continue_pill.position = Vector2(394.0, 324.0)
	_continue_pill.size = Vector2(218.0, 22.0)
	_continue_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_pill.visible = false
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.11, 0.08, 0.16, 0.90)
	ps.border_color = Color("#ffe08a")
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(4)
	_continue_pill.add_theme_stylebox_override("panel", ps)
	_hud.add_child(_continue_pill)

	_continue_lbl = Label.new()
	_continue_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_continue_lbl.add_theme_font_size_override("font_size", 9)
	_continue_lbl.add_theme_color_override("font_color", Color("#ffe87d"))
	_continue_lbl.text = "[E / Enter] Continue" if is_embedded else "[R] Replay  |  [Esc] Close"
	_continue_pill.add_child(_continue_lbl)


func _say(speaker: String, text: String, expr: String = "") -> void:
	_dlg_panel.visible = true
	_speaker_lbl.text = speaker.to_upper()
	_speaker_bg.color = Color("#c84d3b") if speaker == "Girl" else Color("#7d2742")
	if not expr.is_empty():
		_set_girl_expr(expr)
	_dlg_full_text = text
	_dlg_chars_shown = 0.0
	_dlg_text_lbl.text = ""


func _set_girl_expr(expr: String) -> void:
	var spr_t: Texture2D = _tex.get("girl_" + expr)
	var port_t: Texture2D = _tex.get("girl_port_" + expr)
	if spr_t != null:
		_girl_sprite.texture = spr_t
	if port_t != null:
		_orig_port.texture = port_t


func _set_double_expr(mode: String) -> void:
	var d_t: Texture2D = _tex.get("double_" + mode)
	var dp_t: Texture2D = _tex.get("double_port_" + mode)
	if d_t != null:
		_double_sprite.texture = d_t
	if dp_t != null:
		_double_port.texture = dp_t


func _show_emote(sym: String, dur: float = 0.9) -> void:
	_girl_emote = sym
	_girl_emote_t = dur
	_girl_emote_node.visible = true
	_girl_emote_node.scale = Vector2(0.5, 0.5)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_girl_emote_node, "scale", Vector2.ONE, 0.18)
	_girl_emote_node.queue_redraw()


func _set_banner(txt: String, col: Color = Color("#f4e8ff")) -> void:
	if txt.is_empty():
		_event_panel.visible = false
		return
	var sb := _event_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = col
	_event_lbl.add_theme_color_override("font_color", col)
	_event_lbl.text = txt
	_event_panel.visible = true


func _enter_beat(new_beat: int) -> void:
	_beat = new_beat
	_beat_t = 0.0

	match _beat:
		Beat.DISCOVERY:
			_can_finish = false
			_standalone_done = false
			_continue_pill.visible = false
			_zoom_inset_panel.visible = false
			_note_panel.visible = false
			_paper_ball_node.visible = false
			_paper_trail_pts.clear()
			_paper_trail_fx.queue_redraw()
			_paper_land_sfx_done = false
			_paper_unfold_sfx_done = false
			_double_sting_done = false
			_read_shock_done = false
			_bend_done = false
			_double_port_frame.visible = false
			_modulate.color = Color.WHITE
			_girl_node.position = Vector2(304.0, 200.0)
			_girl_node.rotation_degrees = 2.0
			_set_girl_expr("curious")
			_set_double_expr("away")
			_set_banner("")
			_say("Girl", "Everything in the room settled... Let me examine the miniature room closely.")
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_girl_node, "position:x", 309.0, 1.4)

		Beat.SPOT_DOUBLE:
			_play_sfx("ui", "interact")
			_show_emote("!", 0.95)
			_double_port_frame.visible = true
			_zoom_inset_panel.visible = true
			_zoom_inset_panel.scale = Vector2(0.7, 0.7)
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_zoom_inset_panel, "scale", Vector2.ONE, 0.22)
			_set_girl_expr("surprised")
			_set_double_expr("away")
			_set_banner("A TINY FIGURE STANDS INSIDE...", Color("#ffe08a"))
			_say("Girl", "Hold on... is that a miniature version of ME standing inside my miniature bedroom?!")
			var rise_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
			rise_tw.tween_property(_girl_node, "position:x", 305.0, 0.7)
			rise_tw.tween_property(_girl_node, "rotation_degrees", -1.5, 0.9)

		Beat.CREEPY_SMILE:
			_set_girl_expr("fear")
			_set_double_expr("turn")
			_zoom_inset_panel.visible = true
			_set_banner("SHE TURNED AND STARTED SMILING...", Color("#ff6e82"))
			_say("Double", "Look at the showcase... Slowly turning her face with that unnaturally wide smile.")
			if not _double_sting_done:
				_double_sting_done = true
				_play_sfx("story", "creepy_sting")
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("PlayMusic"):
					am.PlayMusic("unsettling")
			create_tween().tween_property(_modulate, "color", Color(0.88, 0.85, 0.95, 1.0), 1.6)

		Beat.PAPER_BALL:
			_set_girl_expr("fear")
			_set_double_expr("throw")
			_zoom_inset_panel.visible = true
			_zoom_inset_title.text = "THROWN OUT OF THE GLASS (1.85x)"
			_paper_ball_node.visible = true
			_paper_ball_pos = Vector2(342.0, 134.0)
			_paper_ball_node.position = _paper_ball_pos
			_paper_trail_pts.clear()
			_set_banner("SHE THREW A PAPER BALL AT MY FEET!", Color("#f4e8ff"))
			_say("Girl", "She kept staring straight at me... and tossed a crumpled paper ball onto the floor!")

		Beat.REVEAL_MESSAGE:
			_zoom_inset_panel.visible = false
			_set_double_expr("creepy")
			_show_emote("?", 0.9)
			_set_girl_expr("look_down")
			_paper_ball_node.position = Vector2(321.0, 204.0)
			_set_banner("A HANDWRITTEN NOTE ON THE FLOOR...", Color("#ffe6a3"))
			_say("Girl", "Something landed near my shoes... Let me pick it up and unfold it.")
			# Original Girl slowly lowers her head down toward the paper ball
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_girl_node, "rotation_degrees", 4.5, 0.75)

		Beat.ENDING_SHOT:
			# Final unsettling hold: NO extra dialogue, NO extra actions — frozen frightened Girl holding the legible note + staring smiling Double
			_dlg_panel.visible = false
			_set_banner("")
			_zoom_inset_panel.visible = false
			_note_panel.visible = true
			_note_panel.position = Vector2(406.0, 62.0)
			_note_panel.scale = Vector2.ONE
			_paper_ball_node.visible = false
			_girl_node.rotation_degrees = 0.0
			_set_girl_expr("fear")
			_set_double_expr("creepy")
			_note_canvas.queue_redraw()
			_can_finish = true
			_continue_pill.visible = true


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_beat_t += dt
	_global_t += dt

	if _dlg_chars_shown < float(_dlg_full_text.length()):
		_dlg_chars_shown = minf(_dlg_chars_shown + dt * 52.0, float(_dlg_full_text.length()))
		_dlg_text_lbl.text = _dlg_full_text.substr(0, int(_dlg_chars_shown))
		_dlg_cursor.modulate.a = 0.25
	else:
		_dlg_cursor.modulate.a = 1.0 if fmod(_global_t * 3.0, 1.0) < 0.65 else 0.15

	if _beat == Beat.DISCOVERY:
		if not _blinking:
			_blink_t -= dt
			if _blink_t <= 0.0:
				_blinking = true
				_blink_prog = 0.0
				_set_girl_expr("curious_blink")
		else:
			_blink_prog += dt
			if _blink_prog >= 0.14:
				_blinking = false
				_blink_t = randf_range(1.6, 2.8)
				_set_girl_expr("curious")

	if _girl_emote_t > 0.0:
		_girl_emote_t -= dt
		if _girl_emote_t <= 0.0:
			_girl_emote_node.visible = false

	if _beat != Beat.REVEAL_MESSAGE:
		_girl_sprite.position.y = -38.0 + (-1.0 if sin(_global_t * 2.2) > 0.45 and _beat == Beat.DISCOVERY else 0.0)
	_sort_entities_update()
	_shadow_aura_fx.queue_redraw()
	if _zoom_inset_panel.visible:
		_zoom_inset_canvas.queue_redraw()

	match _beat:
		Beat.DISCOVERY:
			if _beat_t >= T_DISCOVERY:
				_enter_beat(Beat.SPOT_DOUBLE)

		Beat.SPOT_DOUBLE:
			if _beat_t >= T_SPOT_DOUBLE:
				_enter_beat(Beat.CREEPY_SMILE)

		Beat.CREEPY_SMILE:
			if _beat_t >= 0.9 and _beat_t < 1.9:
				_set_double_expr("smirk")
			elif _beat_t >= 1.9:
				_set_double_expr("creepy")
			if _beat_t >= T_CREEPY_SMILE:
				_enter_beat(Beat.PAPER_BALL)

		Beat.PAPER_BALL:
			if _beat_t < 0.65:
				_double_sprite.texture = _tex.get("double_throw")
				_paper_ball_pos = Vector2(340.0, 134.0)
			else:
				_set_double_expr("creepy")
				if not _paper_land_sfx_done:
					_paper_land_sfx_done = true
					_play_sfx("story", "paper_drop_eerie")
				var fly_p := clampf((_beat_t - 0.65) / 1.10, 0.0, 1.0)
				var arc_x := lerpf(340.0, 321.0, fly_p)
				var arc_y := lerpf(134.0, 204.0, fly_p * fly_p) - sin(minf(fly_p, 0.8) * PI / 0.8) * 14.0
				if fly_p >= 0.82:
					var hp := (fly_p - 0.82) / 0.18
					arc_y = 204.0 - sin(hp * PI) * 5.0
				_paper_ball_pos = Vector2(arc_x, arc_y)
				if _paper_trail_pts.is_empty() or _paper_trail_pts[-1].distance_to(_paper_ball_pos) >= 8.0:
					_paper_trail_pts.append(_paper_ball_pos)
					_paper_trail_fx.queue_redraw()
			_paper_ball_node.position = _paper_ball_pos
			if _beat_t >= T_PAPER_BALL:
				_enter_beat(Beat.REVEAL_MESSAGE)

		Beat.REVEAL_MESSAGE:
			# 0.0..1.05: look down at floor paper ball;
			# 1.05..2.05: bend down, pick it up, stand back up;
			# 2.05..4.40: unfold crisp note reading "I WILL REPLACE YOU SOON." -> Girl shocked!
			if not _bend_done and _beat_t >= 1.05:
				_bend_done = true
				var btw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				btw.tween_property(_girl_node, "position:y", 209.0, 0.42)
				btw.tween_callback(func() -> void:
					_paper_ball_node.visible = false
					_paper_trail_pts.clear()
					_paper_trail_fx.queue_redraw()
				)
				btw.tween_property(_girl_node, "position:y", 200.0, 0.42)
				btw.tween_property(_girl_node, "rotation_degrees", 0.0, 0.18)

			if not _paper_unfold_sfx_done and _beat_t >= 1.90:
				_paper_unfold_sfx_done = true
				_play_sfx("story", "paper_open_buildup")
				_note_panel.visible = true
				_note_panel.position = Vector2(368.0, 62.0)
				_note_panel.scale = Vector2(0.18, 0.18)
				var uw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				uw.tween_property(_note_panel, "position", Vector2(406.0, 62.0), 0.45)
				uw.tween_property(_note_panel, "scale", Vector2.ONE, 0.45)
				_say("Girl", "\"I WILL REPLACE YOU SOON.\"... What?!")

			if not _read_shock_done and _beat_t >= 3.20:
				_read_shock_done = true
				_set_girl_expr("fear")
				_show_emote("!", 1.0)
				var pw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				_note_panel.scale = Vector2(1.07, 1.07)
				pw.tween_property(_note_panel, "scale", Vector2.ONE, 0.25)
				_set_banner("I WILL REPLACE YOU SOON.", Color("#ff6e82"))

			if _beat_t >= T_REVEAL_MESSAGE:
				_enter_beat(Beat.ENDING_SHOT)

		Beat.ENDING_SHOT:
			_set_double_expr("creepy")
			_note_canvas.queue_redraw()
			if not is_embedded and not _standalone_done and _beat_t >= 2.0:
				_standalone_done = true


func _sort_entities_update() -> void:
	for n in _sort_entities:
		if is_instance_valid(n):
			n.z_index = clampi(int(roundf(n.position.y)), 1, 390)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_finish_sequence()
			return
		if (ke.keycode == KEY_E or ke.keycode == KEY_ENTER or ke.keycode == KEY_SPACE) and _can_finish:
			get_viewport().set_input_as_handled()
			_finish_sequence()
			return
		if ke.keycode == KEY_R and not is_embedded:
			get_viewport().set_input_as_handled()
			_enter_beat(Beat.DISCOVERY)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _can_finish:
		get_viewport().set_input_as_handled()
		_finish_sequence()


func _finish_sequence() -> void:
	sequence_finished.emit()
	if is_embedded:
		queue_free()
	else:
		var gs := get_node_or_null("/root/GameState")
		if gs != null and get_tree() != null:
			gs.change_room("bedroom", "")


func _play_sfx(category: String, clip: String) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("PlaySFX"):
		am.PlaySFX(category, clip)


# ── Zoomed 2.2x Showcase Inset & Unfolded Note Drawing ───────────────────────

func _inset_to_local(wp: Vector2, focus: Vector2, zoom: float, sz: Vector2) -> Vector2:
	return (wp - focus) * zoom + sz * 0.5


func _draw_zoom_inset() -> void:
	# Fixed 1.85x zoomed pixel window framing Showcase + Miniature Double + Girl + Falling Paper Ball -> floor!
	var c := _zoom_inset_canvas
	var sz := c.size
	c.draw_rect(Rect2(Vector2.ZERO, sz), Color("#181322"))

	var focus_world := Vector2(328.0, 162.0)
	var zoom := 1.85

	# Oak bedroom planks underneath in inset
	var floor_y: float = _inset_to_local(Vector2(346.0, 188.0), focus_world, zoom, sz).y - 3.0
	c.draw_rect(Rect2(0.0, floor_y, sz.x, sz.y - floor_y), Color("#b97440"))
	c.draw_line(Vector2(0.0, floor_y), Vector2(sz.x, floor_y), Color("#6e4323"), 2.0)

	# Full miniature_showcase drawn crisp at 1.85x
	var sc_tex: Texture2D = _tex.get("showcase")
	if sc_tex != null:
		var sc_sz: Vector2 = sc_tex.get_size() * zoom
		var sc_base: Vector2 = _inset_to_local(Vector2(346.0, 188.0), focus_world, zoom, sz)
		c.draw_texture_rect(sc_tex, Rect2(sc_base.x - sc_sz.x * 0.5, sc_base.y - sc_sz.y, sc_sz.x, sc_sz.y), false)

	# Visibly smaller Miniature Double inside the zoomed showcase bedroom diorama (0.36 * 1.85 scale)
	var d_tex: Texture2D = _double_sprite.texture
	if d_tex != null:
		var d_sz: Vector2 = d_tex.get_size() * (0.36 * zoom)
		var d_pos: Vector2 = _inset_to_local(Vector2(346.0, 145.0), focus_world, zoom, sz)
		c.draw_texture_rect(d_tex, Rect2(d_pos.x - d_sz.x * 0.5, d_pos.y - d_sz.y, d_sz.x, d_sz.y), false)

	# Original Girl standing beside showcase in close-up inset so floor impact near her feet is obvious!
	var g_tex: Texture2D = _girl_sprite.texture
	if g_tex != null:
		var g_sz: Vector2 = g_tex.get_size() * zoom
		var g_pos: Vector2 = _inset_to_local(_girl_node.position, focus_world, zoom, sz)
		c.draw_texture_rect(g_tex, Rect2(g_pos.x - g_sz.x * 0.5, g_pos.y - g_sz.y, g_sz.x, g_sz.y), false, Color.WHITE)

	# Crisp zoomed paper ball held inside her throwing hand then falling downward onto oak floor near Girl's feet!
	if _beat == Beat.PAPER_BALL:
		var p_tex: Texture2D = _tex.get("paper_ball")
		if p_tex != null:
			var p_pos: Vector2 = _inset_to_local(_paper_ball_pos, focus_world, zoom, sz)
			var p_sz: Vector2 = p_tex.get_size() * zoom
			c.draw_circle(p_pos, 10.0, Color(1.0, 0.96, 0.82, 0.28))
			c.draw_texture_rect(p_tex, Rect2(p_pos - p_sz * 0.5, p_sz), false)

	# Glass reflection streak over showcase front in inset
	var glass_tl: Vector2 = _inset_to_local(Vector2(323.0, 110.0), focus_world, zoom, sz)
	c.draw_rect(Rect2(glass_tl, Vector2(46.0, 44.0) * zoom), Color(0.75, 0.90, 1.0, 0.12))


func _draw_unfolded_note() -> void:
	# Legible, uneven pixel-handwritten parchment note reading EXACTLY: "I WILL REPLACE YOU SOON."
	var c := _note_canvas
	var sz := c.size
	var paper := Color("#f5ebd2")
	var crease_dark := Color("#d8cab0")
	var crease_light := Color("#fff8e6")
	var ink := Color("#23151d")

	c.draw_rect(Rect2(Vector2.ZERO, sz), Color("#30222b"))
	c.draw_rect(Rect2(Vector2(2.0, 2.0), sz - Vector2(4.0, 4.0)), paper)

	# Crumple / fold crease lines across the unfolded paper
	c.draw_line(Vector2(2.0, sz.y * 0.5), Vector2(sz.x - 2.0, sz.y * 0.48), crease_dark, 2.0)
	c.draw_line(Vector2(sz.x * 0.49, 2.0), Vector2(sz.x * 0.51, sz.y - 2.0), crease_dark, 2.0)
	c.draw_line(Vector2(14.0, 6.0), Vector2(sz.x * 0.50, sz.y * 0.49), crease_light, 1.5)
	c.draw_line(Vector2(sz.x - 16.0, sz.y - 8.0), Vector2(sz.x * 0.50, sz.y * 0.49), crease_dark, 1.5)

	# Hand-drawn jagged pixel handwriting at exact spelling: "I WILL REPLACE YOU SOON."
	var font := ThemeDB.fallback_font
	if font != null:
		var lines := [
			{"txt": "I WILL", "y": 42.0},
			{"txt": "REPLACE YOU", "y": 68.0},
			{"txt": "SOON.", "y": 94.0},
		]
		for row in lines:
			var s := String(row["txt"])
			var total_w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + float(s.length() - 1) * 1.5
			var cx := (sz.x - total_w) * 0.5
			var base_y := float(row["y"])
			for idx in range(s.length()):
				var ch := s.substr(idx, 1)
				var jy := float(((idx * 3 + int(base_y)) % 3) - 1) * 1.2
				c.draw_string(font, Vector2(cx, base_y + jy), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
				cx += font.get_char_size(ch.unicode_at(0), 14).x + 1.5


# ── Exact Bedroom Backdrop & Effects ─────────────────────────────────────────

func _draw_bedroom_bg(c: Node2D) -> void:
	var bg: Texture2D = _tex.get("bed_room", null)
	if bg != null:
		c.draw_texture_rect(bg, Rect2(Vector2.ZERO, SCREEN_SIZE), false)
	var dtex: Texture2D = _tex.get("door", null)
	if dtex != null:
		c.draw_texture(dtex, Vector2(46.0, 142.0 - float(dtex.get_height())))
	var nbtex: Texture2D = _tex.get("notice", null)
	if nbtex != null:
		c.draw_texture(nbtex, Vector2(390.0, 48.0))
	_draw_bedroom_ladder(c)
	var wtex: Texture2D = _tex.get("window", null)
	if wtex != null:
		c.draw_texture(wtex, Vector2(534.0, 36.0))


func _draw_bedroom_ladder(c: Node2D) -> void:
	var lx := 480.0
	var top_y := 32.0
	var bot_y := 146.0
	c.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#150e17"))
	c.draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#4e301d"), false, 1.5)
	c.draw_rect(Rect2(lx, top_y, 3.5, bot_y - top_y), Color("#6d4427"))
	c.draw_rect(Rect2(lx + 21.0, top_y, 3.5, bot_y - top_y), Color("#6d4427"))
	var ry := top_y + 10.0
	while ry < bot_y - 4.0:
		c.draw_rect(Rect2(lx + 2.0, ry, 20.5, 3.0), Color("#8a5834"))
		ry += 14.0


func _draw_glass_sheen() -> void:
	_showcase_glass_overlay.draw_rect(Rect2(-22.0, -76.0, 44.0, 40.0), Color(0.75, 0.88, 0.96, 0.14))
	_showcase_glass_overlay.draw_line(Vector2(-18.0, -72.0), Vector2(-6.0, -60.0), Color(1.0, 1.0, 1.0, 0.30), 2.0)


func _draw_paper_trail() -> void:
	for pt in _paper_trail_pts:
		_paper_trail_fx.draw_rect(Rect2(pt - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(1.0, 0.98, 0.90, 0.55))


func _draw_sunbeams() -> void:
	_sunlight_fx.draw_colored_polygon(
		PackedVector2Array([
			Vector2(544.0, 44.0),
			Vector2(594.0, 44.0),
			Vector2(388.0, 316.0),
			Vector2(256.0, 316.0),
		]),
		Color(1.0, 0.92, 0.64, 0.12 if _beat < Beat.CREEPY_SMILE else 0.06)
	)


func _draw_shadow_aura() -> void:
	if _beat < Beat.CREEPY_SMILE:
		return
	var alpha := clampf(_beat_t / 1.4, 0.0, 1.0) * 0.24 if _beat == Beat.CREEPY_SMILE else 0.24
	_shadow_aura_fx.draw_circle(Vector2(338.0, 192.0), 58.0, Color(0.10, 0.05, 0.22, alpha))


func _draw_emote_bubble() -> void:
	if _girl_emote.is_empty():
		return
	var r := Rect2(-9.0, -14.0, 18.0, 13.0)
	_girl_emote_node.draw_rect(r, Color("#faf6eb"))
	_girl_emote_node.draw_rect(r, Color("#2b2636"), false, 1.5)
	if _girl_emote == "!":
		_girl_emote_node.draw_rect(Rect2(-1.5, -11.5, 3.0, 5.0), Color("#d43a2e"))
		_girl_emote_node.draw_rect(Rect2(-1.5, -4.5, 3.0, 2.0), Color("#d43a2e"))
	else:
		_girl_emote_node.draw_rect(Rect2(-2.5, -11.5, 5.0, 2.0), Color("#3b649c"))
		_girl_emote_node.draw_rect(Rect2(1.0, -9.5, 2.0, 2.5), Color("#3b649c"))
		_girl_emote_node.draw_rect(Rect2(-1.0, -7.5, 2.0, 2.0), Color("#3b649c"))
		_girl_emote_node.draw_rect(Rect2(-1.0, -4.5, 2.0, 2.0), Color("#3b649c"))
