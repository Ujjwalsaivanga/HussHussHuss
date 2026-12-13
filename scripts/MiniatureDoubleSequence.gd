class_name MiniatureDoubleSequence
extends Node2D

signal sequence_finished

enum Beat {
	DISCOVERY,
	SPOT_DOUBLE,
	CREEPY_SMILE,
	PAPER_BALL,
	FINAL_REVEAL,
}

const SCREEN_SIZE := Vector2(640.0, 360.0)
const CENTER := Vector2(320.0, 180.0)

const T_DISCOVERY := 2.45
const T_SPOT_DOUBLE := 2.35
const T_CREEPY_SMILE := 3.60
const T_PAPER_BALL := 2.55
const T_FINAL_HOLD := 3.20

var is_embedded: bool = false
var _standalone_loop_done: bool = false
var _missing_assets: Array[String] = []
var _tex := {}

var _beat: int = Beat.DISCOVERY
var _beat_t: float = 0.0
var _global_t: float = 0.0
var _blink_t: float = 1.6
var _blinking: bool = false
var _blink_prog: float = 0.0

# Fixed straight-on room stage (exact Bedroom.gd coordinates, camera locked at 1.0x)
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

var _paper_ball_node: Node2D
var _paper_ball_pos: Vector2 = Vector2(346.0, 134.0)
var _paper_landed: bool = false
var _paper_land_sfx_done: bool = false
var _double_sound_done: bool = false

# Crisp 2D Adventure HUD (fixed camera never moves!)
var _hud: CanvasLayer
var _event_panel: PanelContainer
var _event_lbl: Label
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

	# Original Girl expression sprites & portraits derived cleanly at native 31x80
	for expr in ["curious", "curious_blink", "surprised", "fear", "look_down"]:
		var gtex := _make_girl_variant_tex(expr)
		_tex["girl_" + expr] = gtex
		_tex["girl_port_" + expr] = _crop_portrait(gtex, Rect2i(1, 1, 29, 29))

	# Miniature Double counterpart sprites (shadowy purple + red eyes + widening creepy smile)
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
		# Eyes shifted 1px downward to gaze at the paper ball by her feet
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
	# Matches the uploaded purple shadowy counterpart reference + jagged creepy smile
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
		# Dimly looking sideways away inside the glass house before turning
		for px in [12, 13, 20]:
			_set_px(img, px, 24, Color("#6e2438"))
	else:
		# Direct glowing crimson eye-contact matching uploaded reference image (y=24..25)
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
		# Unnaturally wide threatening grin with dark tooth gaps & upturned slit corners (NOT cute)
		for mx in range(10, 21):
			_set_px(img, mx, 26, dark_void)
			_set_px(img, mx, 27, teeth if (mx % 2 == 0 or mx in [12, 18]) else dark_void)
			_set_px(img, mx, 28, dark_void)
		_set_px(img, 9, 25, dark_void)
		_set_px(img, 10, 26, teeth)
		_set_px(img, 21, 25, dark_void)
		_set_px(img, 20, 26, teeth)

	if mode == "throw":
		# Raised shadow arm on left/front throwing the paper ball forward
		for dy in range(42, 47):
			for dx in range(4, 9):
				_set_px(img, dx, dy, Color("#2c1846"))
		_set_px(img, 4, 42, dark_void)
		_set_px(img, 4, 43, Color("#492970"))

	return ImageTexture.create_from_image(img)


func _make_paper_ball_tex() -> Texture2D:
	var img := Image.create(7, 7, false, Image.FORMAT_RGBA8)
	var rim := Color("#362b38")
	var white := Color("#f7f2e6")
	var crease := Color("#c6bdb2")
	for y in range(1, 6):
		for x in range(1, 6):
			if (x == 1 or x == 5) and (y == 1 or y == 5):
				continue
			var is_edge := (x == 1 or x == 5 or y == 1 or y == 5)
			img.set_pixel(x, y, rim if is_edge else (crease if (x + y) % 2 == 0 else white))
	img.set_pixel(2, 2, white)
	img.set_pixel(3, 2, white)
	img.set_pixel(2, 3, white)
	img.set_pixel(3, 3, crease)
	img.set_pixel(4, 3, white)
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
	# Exact Bedroom.gd + RoomBase.gd layout — camera completely fixed!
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

	# Showcase at exact Bedroom.gd position (346, 188)
	_showcase_node = _add_prop("MiniatureShowcase", _tex.get("showcase"), Vector2(346.0, 188.0), Vector2(62.0, 96.0))
	_add_prop("Dresser", _tex.get("dresser"), Vector2(562.0, 176.0), Vector2(119.0, 70.0))

	# Visibly smaller Miniature Double encased INSIDE the showcase glass house
	_double_node = Node2D.new()
	_double_node.name = "MiniatureDouble"
	_double_node.position = Vector2(0.0, -39.0) # glass miniature floor inside 62x96 showcase
	_double_node.z_index = 2
	_double_sprite = Sprite2D.new()
	_double_sprite.texture = _tex.get("double_away")
	_double_sprite.scale = Vector2(0.36, 0.36)
	_double_sprite.position = Vector2(0.0, -14.0)
	_double_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_double_node.add_child(_double_sprite)
	_showcase_node.add_child(_double_node)

	# Subtle glass sheen overlay across showcase glass front so Double reads clearly behind glass
	_showcase_glass_overlay = Node2D.new()
	_showcase_glass_overlay.z_index = 3
	_showcase_glass_overlay.draw.connect(_draw_glass_sheen)
	_showcase_node.add_child(_showcase_glass_overlay)

	# Original Girl standing right beside the showcase table (facing right toward it)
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

	# Crumpled paper ball thrown by the Miniature Double onto the bedroom floor
	_paper_ball_node = Node2D.new()
	_paper_ball_node.name = "CrumpledPaperBall"
	_paper_ball_node.position = _paper_ball_pos
	_paper_ball_node.visible = false
	var pb_shad := Sprite2D.new()
	pb_shad.texture = Player._create_oval_shadow_tex(10, 4, 0.28)
	pb_shad.position = Vector2(0.0, 2.0)
	_paper_ball_node.add_child(pb_shad)
	var pb_spr := Sprite2D.new()
	pb_spr.texture = _tex.get("paper_ball")
	pb_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper_ball_node.add_child(pb_spr)
	_ysort.add_child(_paper_ball_node)
	_sort_entities.append(_paper_ball_node)

	# Subtle unsettling floor shadow vignette + warm window sunbeams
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
		# Strict fixed straight-on 2D side view (NO zooms or pans)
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

	# Crisp bold event strip top-center (non-intrusive, crisp pixels)
	_event_panel = PanelContainer.new()
	_event_panel.position = Vector2(88.0, 16.0)
	_event_panel.size = Vector2(464.0, 26.0)
	_event_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_panel.visible = false
	var es := StyleBoxFlat.new()
	es.bg_color = Color(0.08, 0.06, 0.14, 0.84)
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

	# Classic Adventure RPG dialogue bar along bottom with dual crisp expression portraits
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

	# Right portrait slot: Miniature Double expression close-up (visible once discovered!)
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
	_continue_pill.position = Vector2(204.0, 248.0)
	_continue_pill.size = Vector2(232.0, 22.0)
	_continue_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_pill.visible = false
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.11, 0.08, 0.16, 0.92)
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
			_standalone_loop_done = false
			_continue_pill.visible = false
			_paper_ball_node.visible = false
			_paper_landed = false
			_paper_land_sfx_done = false
			_double_sound_done = false
			_double_port_frame.visible = false
			_modulate.color = Color.WHITE
			_girl_node.position = Vector2(304.0, 200.0)
			_girl_node.rotation_degrees = 2.0
			_set_girl_expr("curious")
			_set_double_expr("away")
			_set_banner("")
			_say("Girl", "Everything in the room settled... Wait, let me look inside the miniature house.")
			# Lean slightly forward curiously
			var lean_tw := create_tween().set_trans(Tween.TRANS_SINE)
			lean_tw.tween_property(_girl_node, "position:x", 309.0, 1.4)

		Beat.SPOT_DOUBLE:
			_play_sfx("ui", "interact")
			_show_emote("!", 0.95)
			_double_port_frame.visible = true
			_set_girl_expr("surprised")
			_set_double_expr("away")
			_set_banner("A TINY DOUBLE INSIDE THE HOUSE!", Color("#ffe08a"))
			_say("Girl", "Hold on... is that a miniature version of ME standing inside it?!")
			# Original Girl straightens & raises head slowly toward the glass house
			var rise_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
			rise_tw.tween_property(_girl_node, "position:x", 305.0, 0.7)
			rise_tw.tween_property(_girl_node, "rotation_degrees", -1.5, 0.9)

		Beat.CREEPY_SMILE:
			_set_girl_expr("fear")
			_set_double_expr("turn")
			_set_banner("IT TURNED AND STARTED SMILING...", Color("#ff6e82"))
			_say("Double", "Look at her... Slowly turning her face with that unnaturally wide smile.")
			if not _double_sound_done:
				_double_sound_done = true
				var sa := get_node_or_null("/root/StoryAudio")
				if sa != null and sa.has_method("on_counterpart_appears"):
					sa.on_counterpart_appears()
			# Smooth subtle shadow chill across room without sudden flash
			create_tween().tween_property(_modulate, "color", Color(0.88, 0.85, 0.95, 1.0), 1.6)

		Beat.PAPER_BALL:
			_set_girl_expr("fear")
			_set_double_expr("throw")
			_paper_ball_node.visible = true
			_paper_ball_pos = Vector2(342.0, 134.0)
			_paper_ball_node.position = _paper_ball_pos
			_set_banner("IT THREW A CRUMPLED PAPER BALL OUT!", Color("#f4e8ff"))
			_say("Girl", "Wait—without breaking eye contact, she just threw something out onto the floor!")

		Beat.FINAL_REVEAL:
			_set_double_expr("creepy")
			_show_emote("?", 0.9)
			_set_girl_expr("look_down")
			_set_banner("IT SENT SOMETHING INTO THE REAL WORLD.", Color("#ff8a9c"))
			_say("Girl", "A crumpled paper ball near my feet... and she's STILL staring at me with that smile.")
			# Slowly lower Girl's head downward toward the paper ball on the floor
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_girl_node, "rotation_degrees", 4.5, 0.9)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_beat_t += dt
	_global_t += dt

	# Typewriter text progression
	if _dlg_chars_shown < float(_dlg_full_text.length()):
		_dlg_chars_shown = minf(_dlg_chars_shown + dt * 52.0, float(_dlg_full_text.length()))
		_dlg_text_lbl.text = _dlg_full_text.substr(0, int(_dlg_chars_shown))
		_dlg_cursor.modulate.a = 0.25
	else:
		_dlg_cursor.modulate.a = 1.0 if fmod(_global_t * 3.0, 1.0) < 0.65 else 0.15

	# Subtle idle blink for Original Girl during DISCOVERY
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

	# Keep strict Y-sort & idle subtle breath
	_girl_sprite.position.y = -38.0 + (-1.0 if sin(_global_t * 2.2) > 0.45 and _beat == Beat.DISCOVERY else 0.0)
	_sort_entities_update()
	_shadow_aura_fx.queue_redraw()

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
			# Animate paper ball travelling downward out of glass showcase onto real bedroom floor
			if _beat_t < 0.45:
				_double_sprite.texture = _tex.get("double_throw")
				_paper_ball_pos = Vector2(342.0, 134.0)
			else:
				_set_double_expr("creepy")
				var fly_p := clampf((_beat_t - 0.45) / 0.85, 0.0, 1.0)
				var arc_x := lerpf(342.0, 321.0, fly_p)
				var base_y := lerpf(134.0, 204.0, fly_p * fly_p)
				var hop := 0.0
				if fly_p >= 0.82:
					var hp := (fly_p - 0.82) / 0.18
					hop = -sin(hp * PI) * 5.0
				_paper_ball_pos = Vector2(arc_x, base_y + hop)
				if fly_p >= 0.85 and not _paper_land_sfx_done:
					_paper_land_sfx_done = true
					_paper_landed = true
					_play_sfx("ui", "tick")
			_paper_ball_node.position = _paper_ball_pos
			if _beat_t >= T_PAPER_BALL:
				_enter_beat(Beat.FINAL_REVEAL)

		Beat.FINAL_REVEAL:
			# Final disturbing hold: paper ball on floor, Miniature Double keeps her wide creepy smile
			_paper_ball_node.position = Vector2(321.0, 204.0)
			_set_double_expr("creepy")
			if not _can_finish and _beat_t >= 1.4:
				_can_finish = true
				_continue_pill.visible = true
			if not is_embedded and not _standalone_loop_done and _beat_t >= T_FINAL_HOLD:
				_standalone_loop_done = true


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


# ── Exact Bedroom Backdrop & Glass Overlay ───────────────────────────────────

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
	# Keeps the Double visually inside behind the showcase glass pane
	_showcase_glass_overlay.draw_rect(Rect2(-22.0, -76.0, 44.0, 40.0), Color(0.75, 0.88, 0.96, 0.14))
	_showcase_glass_overlay.draw_line(Vector2(-18.0, -72.0), Vector2(-6.0, -60.0), Color(1.0, 1.0, 1.0, 0.30), 2.0)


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
