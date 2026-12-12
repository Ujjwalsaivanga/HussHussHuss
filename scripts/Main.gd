extends Node2D

const ROOM_W := 640.0
const ROOM_H := 360.0
const FLOOR_RECT := Rect2(20.0, 142.0, 600.0, 198.0)

# Attic <-> Bedroom ladder/hatch
const LADDER_CX := 492.0
const BEDROOM_LADDER_POS := Vector2(492.0, 154.0)
const ATTIC_HATCH_POS := Vector2(492.0, 178.0)

# Bedroom <-> Living Room stairs (at bedroom door)
const BEDROOM_DOOR_POS := Vector2(76.0, 154.0)
const LIVING_STAIRS_POS := Vector2(76.0, 174.0)
const LIVING_KITCHEN_DOOR_POS := Vector2(592.0, 156.0)

# Attic spots
const ATTIC_HOLDER_POS := Vector2(64.0, 96.0)
const ATTIC_HOLDER_INTERACT := Vector2(64.0, 156.0)
const ATTIC_BROOM_POS := Vector2(566.0, 212.0)
const ATTIC_WEB_POS := Vector2(316.0, 194.0)

# Living Room spots
const LIVING_FIREPLACE_POS := Vector2(320.0, 152.0)
const LIVING_CUPBOARD_POS := Vector2(512.0, 168.0)

# Kitchen spots
const KITCHEN_LEFT_DOOR_POS := Vector2(68.0, 156.0)
const KITCHEN_SINK_POS := Vector2(472.0, 186.0)
const KITCHEN_CLOTH_POS := Vector2(272.0, 186.0)
const KITCHEN_BACKDOOR_POS := Vector2(576.0, 156.0)

var tex := {}
var attic_tex := {}
var living_tex := {}
var kitchen_tex := {}
var girl_textures := {}
var cat_textures := {}

@onready var cam: Camera2D = $Camera2D

var hud_layer: CanvasLayer
var challenge_label: Label
var room_label: Label
var interact_label: Label
var bag_btn: Button
var bag_panel: PanelContainer
var bag_list_box: VBoxContainer
var dialogue_panel: PanelContainer
var speaker_label: Label
var dialogue_label: Label
var task_panel: PanelContainer
var task_title_label: Label
var task_body_label: Label
var task_btn: Button
var dark_overlay: ColorRect
var dark_shader_mat: ShaderMaterial
var fade_rect: ColorRect

# Cobweb drag-to-wipe panel
var sweep_panel: PanelContainer
var sweep_area: Control
var sweep_status_label: Label
var sweep_src_img: Image
var sweep_live_img: Image
var sweep_live_tex: ImageTexture
var sweep_total_opaque := 0
var sweep_cleared_opaque := 0
var sweep_dragging := false
var sweep_cursor_pos := Vector2.ZERO
var sweep_anim_t := 0.0
var sweep_dust: Array = []
var sweep_done_timer := -1.0

# Fireplace drag-spark-onto-logs panel
var spark_panel: PanelContainer
var spark_area: Control
var spark_status_label: Label
var spark_pos := Vector2(52.0, 126.0)
var spark_dragging := false
var spark_done_timer := -1.0

var state := {}
var active_task_type := ""
var active_task_step := 0
var cam_target_pos := Vector2(320.0, 180.0)
var cam_target_zoom := 1.0

# Transition states: "idle", "climb_out", "fade_out", "fade_in", "climb_in", "stairs_fade_out", "stairs_fade_in"
var climb_state := "idle"
var climb_phase_timer := 0.0
var climb_target_room := ""

var bedroom_furniture := [
	{"id": "bed", "tex": "bed", "cx": 192.0, "base_y": 216.0, "base_rect": Rect2(141.0, 142.0, 102.0, 74.0)},
	{"id": "drawer_unit", "tex": "drawer_unit", "cx": 276.0, "base_y": 166.0, "base_rect": Rect2(255.0, 142.0, 42.0, 24.0)},
	{"id": "table_lamp", "tex": "table_lamp", "cx": 276.0, "base_y": 166.1, "y_offset": -30.0, "base_rect": Rect2(0, 0, 0, 0), "no_shadow": true},
	{"id": "miniature_showcase", "tex": "miniature_showcase", "cx": 346.0, "base_y": 188.0, "base_rect": Rect2(315.0, 142.0, 62.0, 46.0)},
	{"id": "dresser", "tex": "dresser", "cx": 562.0, "base_y": 176.0, "base_rect": Rect2(503.0, 142.0, 118.0, 34.0)},
]

var living_furniture := [
	{"id": "log_basket", "tex": "log_basket", "cx": 254.0, "base_y": 156.0, "movable": true, "base_rect": Rect2(238.0, 142.0, 32.0, 14.0)},
	{"id": "floor_lamp", "tex": "floor_lamp", "cx": 384.0, "base_y": 156.0, "movable": true, "base_rect": Rect2(371.0, 142.0, 26.0, 14.0)},
	{"id": "cupboard_box", "tex": "cupboard_box", "cx": 512.0, "base_y": 168.0, "movable": false, "base_rect": Rect2(486.0, 142.0, 52.0, 26.0)},
	{"id": "drawer_cabinet", "tex": "drawer_cabinet", "cx": 46.0, "base_y": 244.0, "movable": true, "base_rect": Rect2(32.0, 224.0, 28.0, 20.0)},
	{"id": "tall_plant", "tex": "tall_plant", "cx": 592.0, "base_y": 246.0, "movable": true, "base_rect": Rect2(576.0, 224.0, 32.0, 22.0)},
	{"id": "sofa", "tex": "sofa", "cx": 150.0, "base_y": 324.0, "movable": true, "base_rect": Rect2(78.0, 294.0, 144.0, 30.0)},
	{"id": "coffee_table", "tex": "coffee_table", "cx": 468.0, "base_y": 320.0, "movable": true, "base_rect": Rect2(434.0, 298.0, 68.0, 22.0)},
]

var kitchen_furniture := [
	{"id": "fridge", "tex": "fridge", "cx": 152.0, "base_y": 172.0, "base_rect": Rect2(118.0, 142.0, 68.0, 30.0)},
	{"id": "counter", "tex": "counter", "cx": 368.0, "base_y": 176.0, "base_rect": Rect2(230.0, 142.0, 276.0, 34.0)},
]

var optional_floor_decor := [
	{"tex": "rug", "cx": 320.0, "base_y": 143.0, "under_all": true, "no_shadow": true, "base_rect": Rect2(0, 0, 0, 0)},
	{"tex": "bench_teddy", "cx": 192.0, "base_y": 254.0, "base_rect": Rect2(152.0, 236.0, 80.0, 18.0)},
	{"tex": "cat_tree", "cx": 42.0, "base_y": 224.0, "base_rect": Rect2(24.0, 198.0, 36.0, 26.0)},
	{"tex": "floor_lamp", "cx": 124.0, "base_y": 178.0, "base_rect": Rect2(114.0, 166.0, 20.0, 12.0)},
	{"tex": "travel_case_books", "cx": 584.0, "base_y": 244.0, "base_rect": Rect2(562.0, 224.0, 44.0, 20.0)},
	{"tex": "plant_1", "cx": 44.0, "base_y": 318.0, "base_rect": Rect2(30.0, 302.0, 28.0, 16.0)},
	{"tex": "plant_2", "cx": 594.0, "base_y": 318.0, "base_rect": Rect2(580.0, 302.0, 28.0, 16.0)},
	{"tex": "dresser_jars", "cx": 562.0, "base_y": 176.1, "y_offset": -46.0, "no_shadow": true, "base_rect": Rect2(0, 0, 0, 0)},
]

var optional_wall_decor := [
	{"tex": "string_lights", "pos": Vector2(210.0, 26.0)},
	{"tex": "frames", "pos": Vector2(150.0, 44.0)},
	{"tex": "calendar", "pos": Vector2(490.0, 46.0)},
	{"tex": "wall_charms", "pos": Vector2(114.0, 56.0)},
]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_load_bedroom_textures()
	_load_attic_textures()
	_load_living_textures()
	_load_kitchen_textures()
	_load_character_textures()
	_build_darkness_overlay()
	_build_hud()
	_reset_game()

func _load_bedroom_textures() -> void:
	var keys := [
		"room_empty", "door", "window", "bed", "dresser", "table_lamp",
		"miniature_showcase", "notice_board", "drawer_unit", "dreamcatcher",
		"rug", "floor_lamp", "bench_teddy", "cat_tree", "travel_case_books",
		"plant_1", "plant_2", "frames", "calendar", "string_lights",
		"wall_charms", "dresser_jars",
	]
	for key in keys:
		tex[key] = _load_optional_tex("res://assets/bedroom/" + key + ".png")

func _load_attic_textures() -> void:
	attic_tex["wall"] = _load_optional_tex("res://assets/attic/wall.png")
	attic_tex["floor_wood"] = _load_optional_tex("res://assets/attic/floor_wood.png")
	attic_tex["holder"] = _load_optional_tex("res://assets/attic/holder.png")
	attic_tex["cobweb_0"] = _load_optional_tex("res://assets/attic/cobweb_0.png")
	attic_tex["cobweb_1"] = _load_optional_tex("res://assets/attic/cobweb_1.png")
	attic_tex["cobweb_big"] = _load_optional_tex("res://assets/attic/cobweb_big.png")
	for i in range(3):
		attic_tex["broom_%d" % i] = _load_optional_tex("res://assets/attic/broom_%d.png" % i)
	for i in range(6):
		attic_tex["torch_%d" % i] = _load_optional_tex("res://assets/attic/torch_%d.png" % i)

func _load_living_textures() -> void:
	var keys := [
		"wall", "floor", "ladder", "cupboard_box", "sofa", "coffee_table", "rug",
		"floor_lamp", "log_basket", "window_curtains", "clock", "shelf_cat",
		"ceiling_lamp", "shelf_frame", "banner", "drawer_cabinet", "tall_plant",
	]
	for key in keys:
		living_tex[key] = _load_optional_tex("res://assets/living/" + key + ".png")
	for i in range(6):
		living_tex["fireplace_%d" % i] = _load_optional_tex("res://assets/living/fireplace_%d.png" % i)

func _load_kitchen_textures() -> void:
	for key in ["wall", "top_trim", "baseboard", "floor", "fridge", "counter", "upper_cabinets", "shelves", "knives", "utensils", "clock", "rug", "cloth", "sink_active"]:
		kitchen_tex[key] = _load_optional_tex("res://assets/kitchen/" + key + ".png")

func _load_optional_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func _load_character_textures() -> void:
	girl_textures["base"] = _load_optional_tex("res://assets/characters/girl.png")
	girl_textures["climb"] = _load_optional_tex("res://assets/characters/girl_climb.png")
	for d in ["down", "up", "left", "right"]:
		girl_textures["idle_" + d] = _load_optional_tex("res://assets/characters/girl_idle_" + d + ".png")
		girl_textures["walk_" + d] = _load_optional_tex("res://assets/characters/girl_walk_" + d + ".png")

	var cat_big := _load_optional_tex("res://assets/characters/cat_big_eyes.png")
	cat_textures["base"] = cat_big if cat_big != null else _load_optional_tex("res://assets/characters/cat.png")
	for d in ["down", "up", "left", "right"]:
		cat_textures["idle_" + d] = _load_optional_tex("res://assets/characters/cat_idle_" + d + ".png")
		cat_textures["walk_" + d] = _load_optional_tex("res://assets/characters/cat_walk_" + d + ".png")

func _build_darkness_overlay() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform vec2 player_pos = vec2(160.0, 210.0);
uniform vec2 hatch_pos = vec2(492.0, 178.0);
uniform vec2 screen_size = vec2(640.0, 360.0);
uniform float light_radius = 86.0;

void fragment() {
	vec2 px = UV * screen_size;
	float d_player = distance(px, player_pos);
	float d_hatch = distance(px, hatch_pos);

	float a_player = smoothstep(light_radius * 0.48, light_radius, d_player);
	float a_hatch = mix(0.68, 0.96, smoothstep(14.0, 44.0, d_hatch));
	float alpha = min(a_player * 0.96, a_hatch);
	COLOR = vec4(0.03, 0.02, 0.05, alpha);
}
"""
	dark_shader_mat = ShaderMaterial.new()
	dark_shader_mat.shader = shader

	dark_overlay = ColorRect.new()
	dark_overlay.position = Vector2.ZERO
	dark_overlay.size = Vector2(ROOM_W, ROOM_H)
	dark_overlay.material = dark_shader_mat
	dark_overlay.z_index = 50
	dark_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark_overlay)

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)

	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(8, 4)
	top_bar.size = Vector2(390, 18)
	hud_layer.add_child(top_bar)

	challenge_label = Label.new()
	challenge_label.add_theme_font_size_override("font_size", 9)
	top_bar.add_child(challenge_label)

	room_label = Label.new()
	room_label.position = Vector2(436, 5)
	room_label.size = Vector2(130, 16)
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	room_label.add_theme_font_size_override("font_size", 9)
	hud_layer.add_child(room_label)

	bag_btn = Button.new()
	bag_btn.text = "Bag(0)"
	bag_btn.position = Vector2(572, 3)
	bag_btn.size = Vector2(60, 18)
	bag_btn.focus_mode = Control.FOCUS_NONE
	bag_btn.add_theme_font_size_override("font_size", 9)
	bag_btn.pressed.connect(_toggle_bag)
	hud_layer.add_child(bag_btn)

	bag_panel = PanelContainer.new()
	bag_panel.position = Vector2(468, 24)
	bag_panel.size = Vector2(164, 88)
	bag_panel.visible = false
	hud_layer.add_child(bag_panel)

	bag_list_box = VBoxContainer.new()
	bag_panel.add_child(bag_list_box)

	interact_label = Label.new()
	interact_label.position = Vector2(160, 336)
	interact_label.size = Vector2(320, 16)
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.add_theme_font_size_override("font_size", 9)
	interact_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	interact_label.visible = false
	hud_layer.add_child(interact_label)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.position = Vector2(40, 312)
	dialogue_panel.size = Vector2(560, 42)
	dialogue_panel.visible = false
	hud_layer.add_child(dialogue_panel)

	var vbox := VBoxContainer.new()
	dialogue_panel.add_child(vbox)

	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 9)
	speaker_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.45))
	vbox.add_child(speaker_label)

	dialogue_label = Label.new()
	dialogue_label.add_theme_font_size_override("font_size", 9)
	vbox.add_child(dialogue_label)

	task_panel = PanelContainer.new()
	task_panel.position = Vector2(180, 110)
	task_panel.size = Vector2(280, 108)
	task_panel.visible = false
	hud_layer.add_child(task_panel)

	var tbox := VBoxContainer.new()
	task_panel.add_child(tbox)

	task_title_label = Label.new()
	task_title_label.add_theme_font_size_override("font_size", 10)
	tbox.add_child(task_title_label)

	task_body_label = Label.new()
	task_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	task_body_label.add_theme_font_size_override("font_size", 9)
	tbox.add_child(task_body_label)

	task_btn = Button.new()
	task_btn.text = "Continue [Space]"
	task_btn.focus_mode = Control.FOCUS_NONE
	task_btn.add_theme_font_size_override("font_size", 9)
	task_btn.pressed.connect(_step_task)
	tbox.add_child(task_btn)

	# Cobweb Sweep Panel
	sweep_panel = PanelContainer.new()
	sweep_panel.position = Vector2(190, 74)
	sweep_panel.size = Vector2(260, 200)
	sweep_panel.visible = false
	hud_layer.add_child(sweep_panel)

	var svbox := VBoxContainer.new()
	sweep_panel.add_child(svbox)

	sweep_status_label = Label.new()
	sweep_status_label.text = "Hold Left Mouse & Drag to Sweep (0%) [Esc]"
	sweep_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sweep_status_label.add_theme_font_size_override("font_size", 9)
	svbox.add_child(sweep_status_label)

	sweep_area = Control.new()
	sweep_area.custom_minimum_size = Vector2(244, 168)
	sweep_area.mouse_filter = Control.MOUSE_FILTER_STOP
	sweep_area.draw.connect(_draw_sweep_area)
	sweep_area.gui_input.connect(_on_sweep_gui_input)
	svbox.add_child(sweep_area)

	# Fireplace Drag-Spark Panel
	spark_panel = PanelContainer.new()
	spark_panel.position = Vector2(190, 82)
	spark_panel.size = Vector2(260, 188)
	spark_panel.visible = false
	hud_layer.add_child(spark_panel)

	var fpvbox := VBoxContainer.new()
	spark_panel.add_child(fpvbox)

	spark_status_label = Label.new()
	spark_status_label.text = "Drag the Spark onto the Logs! [Esc]"
	spark_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spark_status_label.add_theme_font_size_override("font_size", 9)
	fpvbox.add_child(spark_status_label)

	spark_area = Control.new()
	spark_area.custom_minimum_size = Vector2(244, 156)
	spark_area.mouse_filter = Control.MOUSE_FILTER_STOP
	spark_area.draw.connect(_draw_spark_area)
	spark_area.gui_input.connect(_on_spark_gui_input)
	fpvbox.add_child(spark_area)

	fade_rect = ColorRect.new()
	fade_rect.position = Vector2.ZERO
	fade_rect.size = Vector2(ROOM_W, ROOM_H)
	fade_rect.color = Color(0.02, 0.015, 0.04, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(fade_rect)

func _reset_game() -> void:
	state = {
		"currentRoom": "attic",
		"gravityInverted": true,
		"firestickLit": false,
		"fpAnimPhase": "unlit", # "unlit", "igniting", "lit"
		"fpAnimTimer": 0.0,
		"atticIlluminated": false,
		"hasCleanBroom": false,
		"messCleaned": false,
		"riddleRead": false,
		"boxOpened": false,
		"sinkFixed": false,
		"clothLifted": false,
		"suitcaseUnlocked": false,
		"visionBoardDone": false,
		"miniatureInspected": false,
		"dreamcatcherHung": false,
		"hasGoldenKey": false,
		"inventory": [],
		"player": {
			"cx": 160.0,
			"feetY": 236.0,
			"w": 29.0,
			"h": 76.0,
			"footHalfW": 9.0,
			"footHalfH": 5.0,
			"dir": "down",
			"facing": 1,
			"moving": false,
			"climbing": false,
			"ladderMode": "", # "broom" or "fireplace"
			"ladderH": 0.0,
			"climbOffsetY": 0.0,
			"animTime": 0.0,
			"walkTimer": 0.0,
			"climbTimer": 0.0,
			"blinkTimer": 2.6,
		},
		"cat": {
			"cx": 124.0,
			"feetY": 236.0,
			"w": 30.0,
			"h": 30.0,
			"dir": "right",
			"facing": 1,
			"moving": false,
			"hopTimer": 0.0,
			"walkTimer": 0.0,
			"tailTimer": 2.2,
			"path": [],
		},
	}
	climb_state = "idle"
	fade_rect.color.a = 0.0
	sweep_panel.visible = false
	spark_panel.visible = false
	task_panel.visible = false
	_update_objective()
	_refresh_bag()

func _say(speaker: String, text: String) -> void:
	speaker_label.text = speaker
	dialogue_label.text = text
	dialogue_panel.visible = true

func _toggle_bag() -> void:
	bag_panel.visible = not bag_panel.visible
	_refresh_bag()

func _refresh_bag() -> void:
	var inv: Array = state["inventory"]
	bag_btn.text = "Bag(%d)" % inv.size()
	for child in bag_list_box.get_children():
		child.queue_free()

	var title := Label.new()
	title.text = "Inventory"
	title.add_theme_font_size_override("font_size", 9)
	bag_list_box.add_child(title)

	if inv.is_empty():
		var empty := Label.new()
		empty.text = "(Empty)"
		empty.add_theme_font_size_override("font_size", 8)
		bag_list_box.add_child(empty)
		return

	for item in inv:
		var lbl := Label.new()
		lbl.text = "• " + String(item["name"])
		lbl.add_theme_font_size_override("font_size", 8)
		bag_list_box.add_child(lbl)

func _has_item(id: String) -> bool:
	for item in state["inventory"]:
		if item["id"] == id:
			return true
	return false

func _add_item(id: String, item_name: String) -> void:
	if _has_item(id):
		return
	state["inventory"].append({"id": id, "name": item_name})
	_refresh_bag()

func _remove_item(id: String) -> void:
	var next := []
	for item in state["inventory"]:
		if item["id"] != id:
			next.append(item)
	state["inventory"] = next
	_refresh_bag()

func _open_spark_panel() -> void:
	spark_pos = Vector2(46.0, 118.0)
	spark_dragging = false
	spark_done_timer = -1.0
	spark_status_label.text = "Drag the Spark onto the Logs! [Esc]"
	spark_panel.visible = true
	spark_area.queue_redraw()

func _on_spark_gui_input(event: InputEvent) -> void:
	if not spark_panel.visible or spark_done_timer >= 0.0:
		return
	var logs_center := Vector2(150.0, 86.0)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.distance_to(spark_pos) < 28.0:
			spark_dragging = true
		elif not event.pressed:
			spark_dragging = false
	elif event is InputEventMouseMotion and spark_dragging:
		spark_pos = event.position.clamp(Vector2(16, 16), spark_area.size - Vector2(16, 16))
		if spark_pos.distance_to(logs_center) < 28.0:
			spark_dragging = false
			spark_status_label.text = "Lit!"
			spark_done_timer = 0.45
		spark_area.queue_redraw()

func _draw_spark_area() -> void:
	spark_area.draw_rect(Rect2(Vector2.ZERO, spark_area.size), Color("#1e1620"))
	var fptex: Texture2D = living_tex.get("fireplace_0", null)
	if fptex != null:
		spark_area.draw_texture(fptex, Vector2(150.0 - float(fptex.get_width()) * 0.5, 134.0 - float(fptex.get_height())))
	spark_area.draw_circle(spark_pos, 10.0, Color(1.0, 0.72, 0.25, 0.35))
	spark_area.draw_circle(spark_pos, 5.0, Color(1.0, 0.9, 0.45))

func _open_sweep_panel() -> void:
	var web_tex: Texture2D = attic_tex.get("cobweb_big", null)
	if web_tex == null:
		web_tex = attic_tex.get("cobweb_0", null)
	if web_tex == null:
		return
	sweep_src_img = web_tex.get_image()
	sweep_live_img = sweep_src_img.duplicate()
	sweep_live_tex = ImageTexture.create_from_image(sweep_live_img)
	sweep_total_opaque = 0
	for y in range(sweep_live_img.get_height()):
		for x in range(sweep_live_img.get_width()):
			if sweep_live_img.get_pixel(x, y).a > 0.1:
				sweep_total_opaque += 1
	sweep_cleared_opaque = 0
	sweep_dragging = false
	sweep_dust.clear()
	sweep_done_timer = -1.0
	sweep_status_label.text = "Hold Left Mouse & Drag to Sweep (0%) [Esc]"
	sweep_panel.visible = true
	sweep_area.queue_redraw()

func _on_sweep_gui_input(event: InputEvent) -> void:
	if not sweep_panel.visible or sweep_done_timer >= 0.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		sweep_dragging = event.pressed
		sweep_cursor_pos = event.position
		if sweep_dragging:
			_wipe_web_at(sweep_cursor_pos)
	elif event is InputEventMouseMotion:
		sweep_cursor_pos = event.position
		if sweep_dragging:
			_wipe_web_at(sweep_cursor_pos)

func _wipe_web_at(local_pos: Vector2) -> void:
	if sweep_live_img == null:
		return
	var iw := float(sweep_live_img.get_width())
	var ih := float(sweep_live_img.get_height())
	var ox := (sweep_area.size.x - iw) * 0.5
	var oy := (sweep_area.size.y - ih) * 0.5
	var img_pos := local_pos - Vector2(ox, oy)

	var radius := 13.0
	var r_sq := radius * radius
	var x0 := maxi(0, int(floor(img_pos.x - radius)))
	var x1 := mini(int(iw) - 1, int(ceil(img_pos.x + radius)))
	var y0 := maxi(0, int(floor(img_pos.y - radius)))
	var y1 := mini(int(ih) - 1, int(ceil(img_pos.y + radius)))

	var erased_any := false
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx := float(x) - img_pos.x
			var dy := float(y) - img_pos.y
			if dx * dx + dy * dy <= r_sq:
				var col := sweep_live_img.get_pixel(x, y)
				if col.a > 0.1:
					col.a = 0.0
					sweep_live_img.set_pixel(x, y, col)
					sweep_cleared_opaque += 1
					erased_any = true

	if erased_any:
		sweep_live_tex.update(sweep_live_img)
		for i in range(3):
			sweep_dust.append({
				"x": local_pos.x + randf_range(-8.0, 8.0),
				"y": local_pos.y + randf_range(-8.0, 8.0),
				"vx": randf_range(-24.0, 24.0),
				"vy": randf_range(-26.0, 6.0),
				"life": 0.35,
			})
		var pct := int(round((float(sweep_cleared_opaque) / maxf(1.0, float(sweep_total_opaque))) * 100.0))
		if pct >= 90:
			sweep_status_label.text = "Clean!"
			sweep_done_timer = 0.75
		else:
			sweep_status_label.text = "Hold Left Mouse & Drag to Sweep (%d%%) [Esc]" % pct
	sweep_area.queue_redraw()

func _draw_sweep_area() -> void:
	sweep_area.draw_rect(Rect2(Vector2.ZERO, sweep_area.size), Color("#1d1624"))
	if sweep_live_tex != null:
		var iw := float(sweep_live_tex.get_width())
		var ih := float(sweep_live_tex.get_height())
		var ox := (sweep_area.size.x - iw) * 0.5
		var oy := (sweep_area.size.y - ih) * 0.5
		sweep_area.draw_texture(sweep_live_tex, Vector2(ox, oy))

	for d in sweep_dust:
		sweep_area.draw_circle(Vector2(d["x"], d["y"]), 2.0, Color(0.85, 0.80, 0.72, float(d["life"]) / 0.35))

	var b_idx := 0
	if sweep_dragging:
		b_idx = 1 if sin(sweep_anim_t * 16.0) > 0.0 else 2
	var btex: Texture2D = attic_tex.get("broom_%d" % b_idx, null)
	if btex != null:
		sweep_area.draw_texture(btex, sweep_cursor_pos - Vector2(float(btex.get_width()) * 0.5, 10.0))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			var mode := DisplayServer.window_get_mode()
			if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif event.keycode == KEY_F2:
			_add_item("lit_firestick", "Lit Firestick")
			state["firestickLit"] = true
			_say("DEBUG", "Added Lit Firestick to Bag!")
		elif event.keycode == KEY_E and climb_state == "idle" and not sweep_panel.visible and not spark_panel.visible:
			_handle_interact()
		elif event.keycode == KEY_B and climb_state == "idle" and not sweep_panel.visible and not spark_panel.visible:
			_toggle_bag()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			if task_panel.visible:
				_step_task()
			elif dialogue_panel.visible:
				dialogue_panel.visible = false
				cam_target_pos = Vector2(320.0, 180.0)
				cam_target_zoom = 1.0
		elif event.keycode == KEY_ESCAPE:
			if spark_panel.visible:
				spark_panel.visible = false
			elif sweep_panel.visible:
				sweep_panel.visible = false
			elif task_panel.visible:
				task_panel.visible = false
				active_task_type = ""
			cam_target_pos = Vector2(320.0, 180.0)
			cam_target_zoom = 1.0

func _process(delta: float) -> void:
	var dt := minf(0.05, delta)
	cam.position = cam.position.lerp(cam_target_pos, minf(1.0, dt * 6.0))
	var z := lerpf(cam.zoom.x, cam_target_zoom, minf(1.0, dt * 6.0))
	cam.zoom = Vector2(z, z)

	if state["fpAnimPhase"] == "igniting":
		state["fpAnimTimer"] += dt
		if state["fpAnimTimer"] >= 0.64:
			state["fpAnimPhase"] = "lit"
			state["fpAnimTimer"] = 0.0
	elif state["fpAnimPhase"] == "lit":
		state["fpAnimTimer"] += dt

	if spark_panel.visible:
		if spark_done_timer >= 0.0:
			spark_done_timer -= dt
			if spark_done_timer <= 0.0:
				spark_done_timer = -1.0
				spark_panel.visible = false
				state["firestickLit"] = true
				state["fpAnimPhase"] = "igniting"
				state["fpAnimTimer"] = 0.0
				state["player"]["ladderMode"] = ""
				state["player"]["climbing"] = false
				state["player"]["ladderH"] = 0.0
				state["player"]["climbOffsetY"] = 0.0
				_add_item("lit_firestick", "Lit Firestick")
				_say("PROTAGONIST", "The fire is roaring! Got the Lit Firestick—let's take it up to the Attic.")
				_update_objective()
	elif sweep_panel.visible:
		sweep_anim_t += dt
		for i in range(sweep_dust.size() - 1, -1, -1):
			var d: Dictionary = sweep_dust[i]
			d["x"] += float(d["vx"]) * dt
			d["y"] += float(d["vy"]) * dt
			d["life"] -= dt
			if d["life"] <= 0.0:
				sweep_dust.remove_at(i)
		if sweep_done_timer >= 0.0:
			sweep_done_timer -= dt
			if sweep_done_timer <= 0.0:
				sweep_done_timer = -1.0
				sweep_panel.visible = false
				state["messCleaned"] = true
				_say("PROTAGONIST", "Clean! Something is glowing underneath the cobweb—a riddle chit!")
				_update_objective()
		sweep_area.queue_redraw()
	elif climb_state != "idle":
		_process_climb_transition(dt)
	elif not task_panel.visible:
		_update_player_movement(dt)
		_update_cat_pathing(dt)

	var in_dark_attic: bool = state["currentRoom"] == "attic" and not state["atticIlluminated"]
	dark_overlay.visible = in_dark_attic
	if in_dark_attic:
		var p: Dictionary = state["player"]
		dark_shader_mat.set_shader_parameter("player_pos", Vector2(p["cx"], p["feetY"] - 34.0))
		dark_shader_mat.set_shader_parameter("hatch_pos", ATTIC_HATCH_POS)

	match state["currentRoom"]:
		"attic": room_label.text = "Attic | F11"
		"bedroom": room_label.text = "Bedroom | F11"
		"living": room_label.text = "Living Room | F11"
		"kitchen": room_label.text = "Kitchen | F11"

	if climb_state == "idle" and not sweep_panel.visible:
		var nearby := _get_nearby_interactable()
		if nearby.is_empty():
			interact_label.visible = false
		else:
			interact_label.visible = true
			interact_label.text = String(nearby["label"])
	else:
		interact_label.visible = false

	queue_redraw()

func _start_climb_transition(target_room: String) -> void:
	climb_target_room = target_room
	climb_state = "climb_out"
	climb_phase_timer = 0.0
	var p: Dictionary = state["player"]
	p["moving"] = false
	p["climbing"] = true
	p["dir"] = "up"
	if state["currentRoom"] == "attic":
		p["cx"] = ATTIC_HATCH_POS.x
		p["feetY"] = ATTIC_HATCH_POS.y
	else:
		p["cx"] = BEDROOM_LADDER_POS.x
		p["feetY"] = BEDROOM_LADDER_POS.y

func _start_stairs_transition(target_room: String) -> void:
	climb_target_room = target_room
	climb_state = "stairs_fade_out"
	climb_phase_timer = 0.0
	state["player"]["moving"] = false

func _start_door_transition(target_room: String) -> void:
	climb_target_room = target_room
	climb_state = "door_fade_out"
	climb_phase_timer = 0.0
	state["player"]["moving"] = false

func _process_climb_transition(dt: float) -> void:
	var p: Dictionary = state["player"]
	p["climbTimer"] += dt
	climb_phase_timer += dt

	if climb_state == "door_fade_out":
		var a := minf(1.0, climb_phase_timer / 0.25)
		fade_rect.color.a = a
		if a >= 1.0:
			state["currentRoom"] = climb_target_room
			if climb_target_room == "kitchen":
				p["cx"] = KITCHEN_LEFT_DOOR_POS.x
				p["feetY"] = KITCHEN_LEFT_DOOR_POS.y + 8.0
				state["cat"]["cx"] = KITCHEN_LEFT_DOOR_POS.x + 36.0
				state["cat"]["feetY"] = KITCHEN_LEFT_DOOR_POS.y + 8.0
			else:
				p["cx"] = LIVING_KITCHEN_DOOR_POS.x
				p["feetY"] = LIVING_KITCHEN_DOOR_POS.y + 8.0
				state["cat"]["cx"] = LIVING_KITCHEN_DOOR_POS.x - 36.0
				state["cat"]["feetY"] = LIVING_KITCHEN_DOOR_POS.y + 8.0
			state["cat"]["path"].clear()
			_update_objective()
			climb_state = "door_fade_in"
			climb_phase_timer = 0.0
		return
	elif climb_state == "door_fade_in":
		var a := 1.0 - minf(1.0, climb_phase_timer / 0.25)
		fade_rect.color.a = a
		if a <= 0.0:
			fade_rect.color.a = 0.0
			climb_state = "idle"
		return

	if climb_state == "stairs_fade_out":
		var a := minf(1.0, climb_phase_timer / 0.25)
		fade_rect.color.a = a
		if a >= 1.0:
			state["currentRoom"] = climb_target_room
			if climb_target_room == "living":
				p["cx"] = LIVING_STAIRS_POS.x
				p["feetY"] = LIVING_STAIRS_POS.y + 8.0
				state["cat"]["cx"] = LIVING_STAIRS_POS.x + 36.0
				state["cat"]["feetY"] = LIVING_STAIRS_POS.y + 8.0
			else:
				p["cx"] = BEDROOM_DOOR_POS.x
				p["feetY"] = BEDROOM_DOOR_POS.y + 8.0
				state["cat"]["cx"] = BEDROOM_DOOR_POS.x + 36.0
				state["cat"]["feetY"] = BEDROOM_DOOR_POS.y + 8.0
			state["cat"]["path"].clear()
			_update_objective()
			climb_state = "stairs_fade_in"
			climb_phase_timer = 0.0
		return
	elif climb_state == "stairs_fade_in":
		var a := 1.0 - minf(1.0, climb_phase_timer / 0.25)
		fade_rect.color.a = a
		if a <= 0.0:
			fade_rect.color.a = 0.0
			climb_state = "idle"
		return

	if climb_state == "climb_out":
		var prog := minf(1.0, climb_phase_timer / 0.35)
		p["climbOffsetY"] = (14.0 * prog) if state["currentRoom"] == "attic" else (-26.0 * prog)
		if prog >= 1.0:
			climb_state = "fade_out"
			climb_phase_timer = 0.0
	elif climb_state == "fade_out":
		var a := minf(1.0, climb_phase_timer / 0.25)
		fade_rect.color.a = a
		if a >= 1.0:
			state["currentRoom"] = climb_target_room
			if climb_target_room == "bedroom":
				p["cx"] = BEDROOM_LADDER_POS.x
				p["feetY"] = BEDROOM_LADDER_POS.y + 8.0
				p["climbOffsetY"] = -26.0
				state["cat"]["cx"] = BEDROOM_LADDER_POS.x - 36.0
				state["cat"]["feetY"] = BEDROOM_LADDER_POS.y + 10.0
			else:
				p["cx"] = ATTIC_HATCH_POS.x
				p["feetY"] = ATTIC_HATCH_POS.y + 8.0
				p["climbOffsetY"] = 14.0
				state["cat"]["cx"] = ATTIC_HATCH_POS.x - 36.0
				state["cat"]["feetY"] = ATTIC_HATCH_POS.y + 8.0
			state["cat"]["path"].clear()
			_update_objective()
			climb_state = "fade_in"
			climb_phase_timer = 0.0
	elif climb_state == "fade_in":
		var a := 1.0 - minf(1.0, climb_phase_timer / 0.25)
		fade_rect.color.a = a
		if a <= 0.0:
			fade_rect.color.a = 0.0
			climb_state = "climb_in"
			climb_phase_timer = 0.0
	elif climb_state == "climb_in":
		var prog := minf(1.0, climb_phase_timer / 0.30)
		var start_off := -26.0 if state["currentRoom"] == "bedroom" else 14.0
		p["climbOffsetY"] = lerpf(start_off, 0.0, prog)
		if prog >= 1.0:
			p["climbOffsetY"] = 0.0
			p["climbing"] = false
			p["dir"] = "down"
			climb_state = "idle"

func _update_player_movement(dt: float) -> void:
	var p: Dictionary = state["player"]
	p["animTime"] += dt
	p["blinkTimer"] -= dt
	if p["blinkTimer"] <= -0.12:
		p["blinkTimer"] = 3.2 + fmod(p["animTime"], 1.3)

	var input_vec := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vec.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vec.y += 1.0

	# Ladder climbing for Attic broom OR Living Room fireplace firestick
	var ladder_target := Vector2.ZERO
	var ladder_id := ""
	if state["currentRoom"] == "attic" and state["atticIlluminated"] and state["gravityInverted"] and not state["hasCleanBroom"]:
		ladder_target = ATTIC_BROOM_POS
		ladder_id = "broom"
	elif state["currentRoom"] == "living" and state["gravityInverted"] and not state["firestickLit"]:
		ladder_target = LIVING_FIREPLACE_POS + Vector2(0.0, 14.0)
		ladder_id = "fireplace"

	if ladder_id != "":
		var dist_lad := Vector2(p["cx"], p["feetY"]).distance_to(ladder_target)
		if dist_lad < 26.0 and absf(input_vec.y) > 0.0 and absf(input_vec.x) < 0.1:
			if p["ladderMode"] == "" and input_vec.y < 0.0:
				p["ladderMode"] = ladder_id
				p["cx"] = ladder_target.x
				p["feetY"] = ladder_target.y
				p["dir"] = "up"

	if p["ladderMode"] != "":
		p["moving"] = false
		p["climbing"] = true
		if absf(input_vec.y) > 0.0:
			p["climbTimer"] += dt
			p["ladderH"] = clampf(p["ladderH"] - input_vec.y * 65.0 * dt, 0.0, 38.0)
			p["climbOffsetY"] = -float(p["ladderH"])
			if p["ladderH"] <= 0.0 and input_vec.y > 0.0:
				p["ladderMode"] = ""
				p["climbing"] = false
				p["climbOffsetY"] = 0.0
		return

	p["moving"] = input_vec.length_squared() > 0.0
	if p["moving"]:
		input_vec = input_vec.normalized()
		p["walkTimer"] += dt
		if absf(input_vec.x) >= absf(input_vec.y):
			p["dir"] = "right" if input_vec.x > 0.0 else "left"
			p["facing"] = 1 if input_vec.x > 0.0 else -1
		else:
			p["dir"] = "down" if input_vec.y > 0.0 else "up"
	else:
		p["walkTimer"] = 0.0

	var speed := 115.0
	var next_cx: float = p["cx"] + input_vec.x * speed * dt
	var next_fy: float = p["feetY"] + input_vec.y * speed * dt

	if not _collides_at(next_cx, p["feetY"], p["footHalfW"], p["footHalfH"]):
		p["cx"] = next_cx
	if not _collides_at(p["cx"], next_fy, p["footHalfW"], p["footHalfH"]):
		p["feetY"] = next_fy

func _collides_at(cx: float, fy: float, hw: float, hh: float) -> bool:
	var foot := Rect2(cx - hw, fy - hh, hw * 2.0, hh * 2.0)
	if foot.position.x < FLOOR_RECT.position.x or foot.end.x > FLOOR_RECT.end.x:
		return true
	if foot.position.y < FLOOR_RECT.position.y or foot.end.y > FLOOR_RECT.end.y:
		return true
	if state["currentRoom"] == "bedroom":
		for item in bedroom_furniture:
			var br: Rect2 = item["base_rect"]
			if br.size.x > 0.0 and foot.intersects(br):
				return true
		for item in optional_floor_decor:
			if tex.get(item["tex"], null) != null:
				var br: Rect2 = item["base_rect"]
				if br.size.x > 0.0 and foot.intersects(br):
					return true
	elif state["currentRoom"] == "living":
		for item in living_furniture:
			var br: Rect2 = item["base_rect"]
			if br.size.x > 0.0 and foot.intersects(br):
				return true
		if foot.intersects(Rect2(LIVING_FIREPLACE_POS.x - 40.0, 142.0, 80.0, 14.0)):
			return true
	elif state["currentRoom"] == "kitchen":
		for item in kitchen_furniture:
			var br: Rect2 = item["base_rect"]
			if br.size.x > 0.0 and foot.intersects(br):
				return true
	return false

func _update_cat_pathing(dt: float) -> void:
	var p: Dictionary = state["player"]
	var c: Dictionary = state["cat"]
	var girl_pos := Vector2(p["cx"], p["feetY"])

	var path: Array = c["path"]
	if path.is_empty() or girl_pos.distance_to(path[-1]) >= 6.0:
		path.append(girl_pos)
		if path.size() > 160:
			path.pop_front()

	var cat_pos := Vector2(c["cx"], c["feetY"])
	var dist_to_girl := cat_pos.distance_to(girl_pos)
	var min_dist := 34.0
	var prev_pos := cat_pos
	var moved := false

	if dist_to_girl > min_dist + 4.0 and not path.is_empty():
		var wp: Vector2 = path[0]
		var to_wp := wp - cat_pos
		var d := to_wp.length()
		var speed := 125.0 if dist_to_girl > 80.0 else 108.0
		if d <= 3.0:
			cat_pos = wp
			path.pop_front()
		else:
			cat_pos += (to_wp / d) * minf(d, speed * dt)
			moved = true
	else:
		path.clear()

	var diff := cat_pos - girl_pos
	if diff.length() < min_dist and diff.length() > 0.01:
		cat_pos = girl_pos + diff.normalized() * min_dist

	c["cx"] = clampf(cat_pos.x, FLOOR_RECT.position.x + 15.0, FLOOR_RECT.end.x - 15.0)
	c["feetY"] = clampf(cat_pos.y, FLOOR_RECT.position.y + 8.0, FLOOR_RECT.end.y - 4.0)

	var delta_pos := Vector2(c["cx"], c["feetY"]) - prev_pos
	c["moving"] = moved and delta_pos.length() > 0.1
	if c["moving"]:
		c["hopTimer"] += dt
		c["walkTimer"] += dt
		if absf(delta_pos.x) >= absf(delta_pos.y):
			c["dir"] = "right" if delta_pos.x > 0.0 else "left"
			c["facing"] = 1 if delta_pos.x > 0.0 else -1
		else:
			c["dir"] = "down" if delta_pos.y > 0.0 else "up"
	else:
		c["hopTimer"] = 0.0
		c["walkTimer"] = 0.0
		var to_girl := girl_pos - Vector2(c["cx"], c["feetY"])
		if absf(to_girl.x) >= absf(to_girl.y):
			c["dir"] = "right" if to_girl.x > 0.0 else "left"
			c["facing"] = 1 if to_girl.x > 0.0 else -1
		else:
			c["dir"] = "down" if to_girl.y > 0.0 else "up"

	c["tailTimer"] -= dt
	if c["tailTimer"] <= -0.18:
		c["tailTimer"] = 3.0 + fmod(p["animTime"], 1.2)

func _get_nearby_interactable() -> Dictionary:
	var p: Dictionary = state["player"]
	var pos := Vector2(p["cx"], p["feetY"])

	if state["currentRoom"] == "attic":
		if pos.distance_to(ATTIC_HATCH_POS) < 38.0 and p["ladderMode"] == "":
			return {"type": "climb_down", "label": "E - Climb down"}
		if not state["atticIlluminated"] and pos.distance_to(ATTIC_HOLDER_INTERACT) < 36.0:
			return {"type": "holder_interact", "label": "E - Place light"}
		if state["atticIlluminated"] and not state["hasCleanBroom"] and pos.distance_to(ATTIC_BROOM_POS) < 34.0:
			if not state["gravityInverted"] or p["ladderH"] >= 22.0:
				return {"type": "take_broom", "label": "E - Collect Broom"}
			return {"type": "broom_hint", "label": "W/Up - Climb Ladder to Broom"}
		if state["atticIlluminated"] and not state["messCleaned"] and pos.distance_to(ATTIC_WEB_POS) < 40.0:
			return {"type": "clean_web", "label": "E - Inspect Cobweb"}
		if state["messCleaned"] and not state["riddleRead"] and pos.distance_to(ATTIC_WEB_POS) < 38.0:
			return {"type": "read_chit", "label": "E - Read Glowing Chit"}
		return {}

	if state["currentRoom"] == "bedroom":
		if pos.distance_to(BEDROOM_DOOR_POS) < 38.0:
			return {"type": "go_downstairs", "label": "E - Go downstairs"}
		if pos.distance_to(BEDROOM_LADDER_POS) < 36.0:
			return {"type": "climb_up", "label": "E - Climb up"}
		if pos.distance_to(Vector2(437.0, 152.0)) < 36.0 and not state["visionBoardDone"]:
			return {"type": "vision_board", "label": "[E] Inspect Notice Board (0/5)"}
		if pos.distance_to(Vector2(346.0, 198.0)) < 36.0 and not state["miniatureInspected"]:
			return {"type": "miniature", "label": "[E] Inspect Miniature Showcase"}
		if pos.distance_to(Vector2(122.0, 152.0)) < 34.0 and state["miniatureInspected"] and not state["dreamcatcherHung"]:
			return {"type": "hang_dreamcatcher", "label": "[E] Hang Dreamcatcher on Wall"}
		if pos.distance_to(Vector2(276.0, 178.0)) < 32.0 and state["dreamcatcherHung"] and not state["hasGoldenKey"]:
			return {"type": "grab_key", "label": "[E] Take Golden Key from Drawer"}
		return {}

	if state["currentRoom"] == "living":
		if pos.distance_to(LIVING_STAIRS_POS) < 38.0 and p["ladderMode"] == "":
			return {"type": "go_upstairs", "label": "E - Go upstairs"}
		if not state["firestickLit"] and pos.distance_to(LIVING_FIREPLACE_POS + Vector2(0.0, 14.0)) < 38.0:
			if not state["gravityInverted"] or p["ladderH"] >= 22.0:
				return {"type": "light_firestick", "label": "E - Light Firestick"}
			return {"type": "fp_hint", "label": "W/Up - Climb Ladder to Firestick"}
		if pos.distance_to(LIVING_CUPBOARD_POS + Vector2(0.0, 14.0)) < 36.0 and not state["boxOpened"]:
			return {"type": "moms_box", "label": "[E] Open Mom's Stuff Box"}
		if pos.distance_to(LIVING_KITCHEN_DOOR_POS) < 36.0:
			return {"type": "enter_kitchen", "label": "E - Enter Kitchen"}
		return {}

	# Kitchen
	if pos.distance_to(KITCHEN_LEFT_DOOR_POS) < 38.0:
		return {"type": "return_living", "label": "E - Return to Living Room"}
	if not state["sinkFixed"] and pos.distance_to(KITCHEN_SINK_POS) < 34.0:
		return {"type": "kitchen_sink", "label": "[E] Fix Overflowing Sink"}
	if not state["clothLifted"] and pos.distance_to(KITCHEN_CLOTH_POS) < 34.0:
		return {"type": "kitchen_cloth", "label": "[E] Lift Kitchen Cloth"}
	if pos.distance_to(KITCHEN_BACKDOOR_POS) < 36.0 and state["hasGoldenKey"]:
		return {"type": "kitchen_backdoor", "label": "[E] Unlock Kitchen Backdoor"}
	return {}

func _handle_interact() -> void:
	if task_panel.visible or sweep_panel.visible:
		return
	var target := _get_nearby_interactable()
	if target.is_empty():
		return
	var t := String(target["type"])
	if t == "climb_down":
		_start_climb_transition("bedroom")
	elif t == "climb_up":
		_start_climb_transition("attic")
	elif t == "go_downstairs":
		_start_stairs_transition("living")
	elif t == "go_upstairs":
		_start_stairs_transition("bedroom")
	elif t == "enter_kitchen":
		_start_door_transition("kitchen")
	elif t == "return_living":
		_start_door_transition("living")
	elif t == "kitchen_sink":
		active_task_type = "kitchen_sink"
		task_title_label.text = "Overflowing Sink"
		task_body_label.text = "Shut off all 3 leaking valves in the green zone."
		task_panel.visible = true
	elif t == "kitchen_cloth":
		state["clothLifted"] = true
		_say("PROTAGONIST", "Found a 4-digit code hidden under the kitchen cloth: 0419!")
	elif t == "kitchen_backdoor":
		_say("ENDING", "You unlocked the kitchen backdoor with the Golden Key and escaped!")
	elif t == "holder_interact":
		if _has_item("lit_firestick"):
			_remove_item("lit_firestick")
			state["atticIlluminated"] = true
			_say("PROTAGONIST", "Placed the lit torch in the holder! The attic is lit.")
		else:
			_say("PROTAGONIST", "I need something to light.")
	elif t == "take_broom":
		state["hasCleanBroom"] = true
		state["player"]["ladderMode"] = ""
		state["player"]["climbing"] = false
		state["player"]["ladderH"] = 0.0
		state["player"]["climbOffsetY"] = 0.0
		_add_item("broom", "Dusty Broom")
		_say("PROTAGONIST", "Got the broom! Let's sweep that large cobweb in the middle.")
	elif t == "clean_web":
		if not state["hasCleanBroom"]:
			_say("PROTAGONIST", "I need something to clean this.")
		else:
			_open_sweep_panel()
	elif t == "read_chit":
		active_task_type = "read_chit"
		task_title_label.text = "Glowing Chit"
		task_body_label.text = "'When the world turns upside down, look to the tall light in the bedroom.'"
		task_panel.visible = true
	elif t == "light_firestick":
		_open_spark_panel()
	elif t == "moms_box":
		if state["gravityInverted"]:
			_say("PROTAGONIST", "It's too high while gravity is inverted! Restore gravity first.")
		else:
			active_task_type = "moms_box"
			task_title_label.text = "Mom's Stuff"
			task_body_label.text = "Drag the cart to reach and open Mom's box on top of the cupboard."
			task_panel.visible = true
	elif t == "vision_board":
		active_task_type = "vision_board"
		task_title_label.text = "Notice Board"
		task_body_label.text = "Spot the 5 differences on the notice board."
		task_panel.visible = true
	elif t == "miniature":
		active_task_type = "miniature"
		cam_target_pos = Vector2(346.0, 146.0)
		cam_target_zoom = 2.1
		task_title_label.text = "Miniature Showcase"
		task_body_label.text = "Inspecting the miniature inside the showcase."
		task_panel.visible = true
	elif t == "hang_dreamcatcher":
		state["dreamcatcherHung"] = true
		_remove_item("dreamcatcher_restored")
		_say("PROTAGONIST", "Hung the dreamcatcher on the wall! The bedside drawer is glowing.")
	elif t == "grab_key":
		state["hasGoldenKey"] = true
		_add_item("golden_key", "Golden Key")
		_say("PROTAGONIST", "Got the Golden Key from the bedside drawer!")
	_update_objective()

func _step_task() -> void:
	if active_task_type == "fireplace":
		active_task_step += 1
		if active_task_step == 1:
			task_title_label.text = "Fireplace (Step 2/3)"
			task_body_label.text = "Tuck dry kindling twigs beneath the logs."
			return
		elif active_task_step == 2:
			task_title_label.text = "Fireplace (Step 3/3)"
			task_body_label.text = "Strike the flint to spark the firestick!"
			return
		else:
			task_panel.visible = false
			state["firestickLit"] = true
			state["player"]["ladderMode"] = ""
			state["player"]["climbing"] = false
			state["player"]["ladderH"] = 0.0
			state["player"]["climbOffsetY"] = 0.0
			_add_item("lit_firestick", "Lit Firestick")
			_say("PROTAGONIST", "Lit the firestick! Let's take it back up to the Attic wall holder.")
			active_task_type = ""
			_update_objective()
			return

	task_panel.visible = false
	if active_task_type == "read_chit":
		state["riddleRead"] = true
	elif active_task_type == "kitchen_sink":
		state["sinkFixed"] = true
		_say("PROTAGONIST", "Fixed all 3 valves! The kitchen sink stopped overflowing.")
	elif active_task_type == "moms_box":
		state["boxOpened"] = true
		_add_item("dreamcatcher_incomplete", "Incomplete Dreamcatcher")
		_say("PROTAGONIST", "Found Mom's incomplete dreamcatcher!")
	elif active_task_type == "suitcase":
		state["suitcaseUnlocked"] = true
		_add_item("tassel", "Silk Tassel")
		_say("PROTAGONIST", "Unlocked the suitcase with 0419 and found the Silk Tassel!")
	elif active_task_type == "vision_board":
		state["visionBoardDone"] = true
		_add_item("dreamcatcher_restored", "Woven Dreamcatcher")
		_say("PROTAGONIST", "Found the Woven Dreamcatcher and placed it in Bag!")
	elif active_task_type == "miniature":
		state["miniatureInspected"] = true
		cam_target_pos = Vector2(320.0, 180.0)
		cam_target_zoom = 1.0
		_say("PROTAGONIST", "Now hang the dreamcatcher from Bag onto the wall beside the door.")
	active_task_type = ""
	_update_objective()

func _update_objective() -> void:
	if not state["firestickLit"]:
		challenge_label.text = "1. Go down to the Living Room and light the firestick at the fireplace."
	elif not state["atticIlluminated"]:
		challenge_label.text = "2. Bring the Lit Firestick back to the Attic wall holder."
	elif not state["hasCleanBroom"]:
		challenge_label.text = "3. Climb the ladder in the Attic to collect the floating broom."
	elif not state["messCleaned"]:
		challenge_label.text = "4. Sweep the large cobweb on the Attic floor."
	elif not state["riddleRead"]:
		challenge_label.text = "5. Read the glowing chit under the cobweb."
	elif not state["visionBoardDone"]:
		challenge_label.text = "6. Inspect the Notice Board in the Bedroom."
	else:
		challenge_label.text = "Route ready: Attic <-> Bedroom <-> Living Room!"

func _draw() -> void:
	match state["currentRoom"]:
		"attic": _draw_attic_room()
		"bedroom": _draw_bedroom_room()
		"living": _draw_living_room()
		"kitchen": _draw_kitchen_room()

func _draw_attic_room() -> void:
	draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#0f0c14"))

	var wall_t: Texture2D = attic_tex.get("wall", null)
	if wall_t != null:
		var ww := float(wall_t.get_width()) * 2.0
		var wh := float(wall_t.get_height()) * 2.0
		var wx := 20.0
		while wx < 620.0:
			var draw_w := minf(ww, 620.0 - wx)
			draw_texture_rect_region(wall_t, Rect2(wx, 24.0, draw_w, wh), Rect2(0.0, 0.0, draw_w / 2.0, float(wall_t.get_height())), Color(0.85, 0.83, 0.88))
			wx += ww

	var floor_t: Texture2D = attic_tex.get("floor_wood", null)
	if floor_t != null:
		var fw := float(floor_t.get_width())
		var fh := float(floor_t.get_height())
		var fy := FLOOR_RECT.position.y
		while fy < FLOOR_RECT.end.y:
			var dh := minf(fh, FLOOR_RECT.end.y - fy)
			var fx := FLOOR_RECT.position.x
			while fx < FLOOR_RECT.end.x:
				var dw := minf(fw, FLOOR_RECT.end.x - fx)
				draw_texture_rect_region(floor_t, Rect2(fx, fy, dw, dh), Rect2(0.0, 0.0, dw, dh), Color(1.16, 1.14, 1.12))
				fx += fw
			fy += fh

	draw_rect(Rect2(20.0, 136.0, 600.0, 6.0), Color("#14101a"))
	draw_rect(Rect2(20.0, 24.0, 600.0, 316.0), Color("#251e2e"), false, 2.0)

	_draw_corner_web("cobweb_0", Vector2(22.0, 24.0), false)
	_draw_corner_web("cobweb_1", Vector2(566.0, 24.0), true)
	_draw_corner_web("cobweb_1", Vector2(22.0, 294.0), false)
	_draw_corner_web("cobweb_0", Vector2(564.0, 294.0), true)

	# Fixed wall holder (never rotates, spins, bobs, or flips)
	var htex: Texture2D = attic_tex.get("holder", null)
	if htex != null:
		draw_texture(htex, ATTIC_HOLDER_POS - Vector2(float(htex.get_width()) * 0.5, float(htex.get_height()) * 0.5))

	# Only the flame animates once lit
	if state["atticIlluminated"]:
		var flame_frames := [2, 3, 4]
		var f_idx: int = flame_frames[int(floor(state["player"]["animTime"] * 8.0)) % flame_frames.size()]
		var ttex: Texture2D = attic_tex.get("torch_%d" % f_idx, null)
		if ttex != null:
			draw_texture(ttex, ATTIC_HOLDER_POS + Vector2(3.0, -32.0))
		draw_circle(ATTIC_HOLDER_POS + Vector2(8.0, -24.0), 34.0, Color(1.0, 0.72, 0.28, 0.14))

	_draw_attic_hatch(ATTIC_HATCH_POS)

	if not state["messCleaned"]:
		var wtex: Texture2D = attic_tex.get("cobweb_0", null)
		if wtex != null:
			var ww := float(wtex.get_width())
			var wh := float(wtex.get_height())
			draw_texture_rect(wtex, Rect2(ATTIC_WEB_POS.x - ww * 0.5, ATTIC_WEB_POS.y - wh * 0.5, ww, wh), false)
	elif not state["riddleRead"]:
		var pulse := 0.7 + 0.3 * sin(state["player"]["animTime"] * 4.0)
		draw_circle(ATTIC_WEB_POS, 14.0, Color(0.55, 0.95, 0.85, 0.25 * pulse))
		draw_rect(Rect2(ATTIC_WEB_POS.x - 6.0, ATTIC_WEB_POS.y - 4.0, 12.0, 8.0), Color(0.75, 0.98, 0.88))

	var drawables := [
		{"y": state["cat"]["feetY"], "kind": "cat"},
		{"y": state["player"]["feetY"], "kind": "girl"},
	]
	if not state["hasCleanBroom"]:
		drawables.append({"y": ATTIC_BROOM_POS.y, "kind": "broom"})
	drawables.sort_custom(func(a, b): return a["y"] < b["y"])

	for d in drawables:
		match d["kind"]:
			"broom": _draw_attic_broom()
			"cat": _draw_cat()
			"girl": _draw_girl()

func _draw_living_room() -> void:
	draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#181218"))

	# Back wall repeated horizontally (baseboard at y=142 meets floor)
	var wall_t: Texture2D = living_tex.get("wall", null)
	if wall_t != null:
		var ww := float(wall_t.get_width())
		var wh := float(wall_t.get_height())
		var wx := 20.0
		while wx < 620.0:
			var dw := minf(ww, 620.0 - wx)
			draw_texture_rect_region(wall_t, Rect2(wx, 20.0, dw, wh), Rect2(0.0, 0.0, dw, wh))
			wx += ww

	# Floor repeated without stretching
	var floor_t: Texture2D = living_tex.get("floor", null)
	if floor_t != null:
		var fw := float(floor_t.get_width())
		var fh := float(floor_t.get_height())
		var fy := FLOOR_RECT.position.y
		while fy < FLOOR_RECT.end.y:
			var dh := minf(fh, FLOOR_RECT.end.y - fy)
			var fx := FLOOR_RECT.position.x
			while fx < FLOOR_RECT.end.x:
				var dw := minf(fw, FLOOR_RECT.end.x - fx)
				draw_texture_rect_region(floor_t, Rect2(fx, fy, dw, dh), Rect2(0.0, 0.0, dw, dh))
				fx += fw
			fy += fh

	draw_rect(Rect2(20.0, 20.0, 600.0, 320.0), Color("#2d1f18"), false, 4.0)

	# Upright Exits: Ladder on left (way up to bedroom), Kitchen door on right
	var ltex: Texture2D = living_tex.get("ladder", null)
	if ltex != null:
		draw_texture(ltex, Vector2(36.0, 24.0))
	_draw_kitchen_doorway()

	# Wall decor: window with curtains, clock, ceiling lamp, shelves, banner
	for wp in [
		{"tex": "window_curtains", "pos": Vector2(126.0, 36.0)},
		{"tex": "clock", "pos": Vector2(236.0, 42.0)},
		{"tex": "ceiling_lamp", "pos": Vector2(306.0, 20.0)},
		{"tex": "shelf_cat", "pos": Vector2(382.0, 38.0)},
		{"tex": "shelf_frame", "pos": Vector2(476.0, 44.0)},
		{"tex": "banner", "pos": Vector2(530.0, 42.0)},
	]:
		var wt: Texture2D = living_tex.get(wp["tex"], null)
		if wt != null:
			draw_texture(wt, wp["pos"])

	# Fireplace in middle of back wall (stays upright; animates frames 0->3 once, then loops 3,4,5)
	var fp_idx := 0
	if state["fpAnimPhase"] == "igniting":
		fp_idx = clampi(int(floor(state["fpAnimTimer"] / 0.16)), 0, 3)
	elif state["fpAnimPhase"] == "lit":
		var loop_frames := [3, 4, 5]
		fp_idx = loop_frames[int(floor(state["fpAnimTimer"] * 7.0)) % 3]
	var fptex: Texture2D = living_tex.get("fireplace_%d" % fp_idx, null)
	if fptex != null:
		draw_texture(fptex, Vector2(LIVING_FIREPLACE_POS.x - float(fptex.get_width()) * 0.5, LIVING_FIREPLACE_POS.y - float(fptex.get_height())))
	if state["fpAnimPhase"] == "lit":
		var flicker := 0.16 + 0.06 * sin(state["player"]["animTime"] * 11.0)
		draw_circle(LIVING_FIREPLACE_POS - Vector2(0.0, 24.0), 46.0, Color(1.0, 0.68, 0.25, flicker))

	# Rug in middle floor (clear walking space)
	var rtex: Texture2D = living_tex.get("rug", null)
	if rtex != null:
		draw_texture(rtex, Vector2(320.0 - float(rtex.get_width()) * 0.5, 224.0 - float(rtex.get_height()) * 0.5))

	# Y-Sorted objects
	var drawables: Array = []
	for item in living_furniture:
		drawables.append({"y": item["base_y"], "kind": "living_prop", "data": item})
	if not state["firestickLit"]:
		drawables.append({"y": LIVING_FIREPLACE_POS.y + 14.0, "kind": "firestick"})
	drawables.append({"y": state["cat"]["feetY"], "kind": "cat"})
	drawables.append({"y": state["player"]["feetY"], "kind": "girl"})
	drawables.sort_custom(func(a, b): return a["y"] < b["y"])

	for d in drawables:
		match d["kind"]:
			"living_prop": _draw_living_prop(d["data"])
			"firestick": _draw_living_firestick()
			"cat": _draw_cat()
			"girl": _draw_girl()

func _draw_kitchen_doorway() -> void:
	var dx := 574.0
	var dy := 44.0
	draw_rect(Rect2(dx, dy, 42.0, 98.0), Color("#1e1a24"))
	draw_rect(Rect2(dx, dy, 42.0, 98.0), Color("#6b4932"), false, 3.0)

func _draw_living_firestick() -> void:
	var fx := LIVING_FIREPLACE_POS.x
	var fy := LIVING_FIREPLACE_POS.y + 14.0
	if state["gravityInverted"]:
		var lx := fx - 10.0
		draw_rect(Rect2(lx, fy - 48.0, 2.0, 48.0), Color("#8f643e"))
		draw_rect(Rect2(lx + 18.0, fy - 48.0, 2.0, 48.0), Color("#8f643e"))
		for ry in [fy - 40.0, fy - 30.0, fy - 20.0, fy - 10.0]:
			draw_rect(Rect2(lx + 2.0, ry, 16.0, 2.0), Color("#b58456"))
	var float_off := (34.0 + sin(state["player"]["animTime"] * 2.4) * 2.5) if state["gravityInverted"] else 0.0
	_draw_soft_shadow(fx, fy, 7.0, 2.8, 0.25)
	var stex: Texture2D = attic_tex.get("torch_0", null)
	if stex != null:
		draw_texture(stex, Vector2(roundf(fx - float(stex.get_width()) * 0.5), roundf(fy - float_off - float(stex.get_height()))))

func _draw_living_prop(item: Dictionary) -> void:
	var t: Texture2D = living_tex.get(item["tex"], null)
	if t == null:
		return
	var tw := float(t.get_width())
	var th := float(t.get_height())
	var cx := float(item["cx"])
	var by := float(item["base_y"]) + float(item.get("y_offset", 0.0))
	var upside_down: bool = state["gravityInverted"] and item.get("movable", false)
	if not item.get("no_shadow", false):
		_draw_soft_shadow(cx, float(item["base_y"]), tw * 0.44, 5.0, 0.25)
	if upside_down:
		draw_set_transform(Vector2(roundf(cx - tw * 0.5), roundf(by - th)), 0.0, Vector2(1.0, -1.0))
		draw_texture_rect(t, Rect2(0.0, -th, tw, th), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(t, Rect2(roundf(cx - tw * 0.5), roundf(by - th), tw, th), false)

func _draw_kitchen_room() -> void:
	draw_rect(Rect2(0.0, 0.0, ROOM_W, ROOM_H), Color("#18141a"))

	# Top trim, striped wall, and baseboard repeated horizontally
	var trim_t: Texture2D = kitchen_tex.get("top_trim", null)
	var wall_t: Texture2D = kitchen_tex.get("wall", null)
	var base_t: Texture2D = kitchen_tex.get("baseboard", null)
	var trim_h := float(trim_t.get_height()) if trim_t != null else 16.0
	var base_h := float(base_t.get_height()) if base_t != null else 11.0
	var wall_y := 20.0 + trim_h
	var wall_h := 142.0 - base_h - wall_y

	var wx := 20.0
	while wx < 620.0:
		if trim_t != null:
			var dw := minf(float(trim_t.get_width()), 620.0 - wx)
			draw_texture_rect_region(trim_t, Rect2(wx, 20.0, dw, trim_h), Rect2(0.0, 0.0, dw, trim_h))
		if wall_t != null:
			var dw := minf(float(wall_t.get_width()), 620.0 - wx)
			draw_texture_rect_region(wall_t, Rect2(wx, wall_y, dw, wall_h), Rect2(0.0, 0.0, dw, minf(wall_h, float(wall_t.get_height()))))
		if base_t != null:
			var dw := minf(float(base_t.get_width()), 620.0 - wx)
			draw_texture_rect_region(base_t, Rect2(wx, 142.0 - base_h, dw, base_h), Rect2(0.0, 0.0, dw, base_h))
		var step := float(wall_t.get_width()) if wall_t != null else 200.0
		wx += step

	# 2x2 checker floor tiled across FLOOR_RECT without stretching
	var floor_t: Texture2D = kitchen_tex.get("floor", null)
	if floor_t != null:
		var fw := float(floor_t.get_width())
		var fh := float(floor_t.get_height())
		var fy := FLOOR_RECT.position.y
		while fy < FLOOR_RECT.end.y:
			var dh := minf(fh, FLOOR_RECT.end.y - fy)
			var fx := FLOOR_RECT.position.x
			while fx < FLOOR_RECT.end.x:
				var dw := minf(fw, FLOOR_RECT.end.x - fx)
				draw_texture_rect_region(floor_t, Rect2(fx, fy, dw, dh), Rect2(0.0, 0.0, dw, dh))
				fx += fw
			fy += fh

	draw_rect(Rect2(20.0, 20.0, 600.0, 320.0), Color("#3a281d"), false, 4.0)

	# Left door back to Living Room & Backdoor on right
	draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#1e1a24"))
	draw_rect(Rect2(46.0, 44.0, 44.0, 98.0), Color("#6b4932"), false, 3.0)
	draw_rect(Rect2(554.0, 44.0, 44.0, 98.0), Color("#34d399") if state["hasGoldenKey"] else Color("#4f3529"))
	draw_rect(Rect2(554.0, 44.0, 44.0, 98.0), Color("#2d1a0d"), false, 2.0)

	# Back wall props: clock, shelves, upper cabinets, knives, utensils
	for wp in [
		{"tex": "clock", "pos": Vector2(106.0, 44.0)},
		{"tex": "shelves", "pos": Vector2(174.0, 48.0)},
		{"tex": "upper_cabinets", "pos": Vector2(288.0, 40.0)},
		{"tex": "knives", "pos": Vector2(304.0, 102.0)},
		{"tex": "utensils", "pos": Vector2(382.0, 102.0)},
	]:
		var wt: Texture2D = kitchen_tex.get(wp["tex"], null)
		if wt != null:
			draw_texture(wt, wp["pos"])

	# Kitchen rug under characters
	var rtex: Texture2D = kitchen_tex.get("rug", null)
	if rtex != null:
		draw_texture(rtex, Vector2(350.0 - float(rtex.get_width()) * 0.5, 204.0))

	# Y-Sorted kitchen furniture + characters
	var drawables: Array = []
	for item in kitchen_furniture:
		drawables.append({"y": item["base_y"], "kind": "kitchen_prop", "data": item})
	drawables.append({"y": state["cat"]["feetY"], "kind": "cat"})
	drawables.append({"y": state["player"]["feetY"], "kind": "girl"})
	drawables.sort_custom(func(a, b): return a["y"] < b["y"])

	for d in drawables:
		match d["kind"]:
			"kitchen_prop": _draw_kitchen_prop(d["data"])
			"cat": _draw_cat()
			"girl": _draw_girl()

func _draw_kitchen_prop(item: Dictionary) -> void:
	var t: Texture2D = kitchen_tex.get(item["tex"], null)
	if t == null:
		return
	var tw := float(t.get_width())
	var th := float(t.get_height())
	var cx := float(item["cx"])
	var by := float(item["base_y"])
	_draw_soft_shadow(cx, by, tw * 0.46, 5.0, 0.25)
	draw_texture_rect(t, Rect2(roundf(cx - tw * 0.5), roundf(by - th), tw, th), false)

func _draw_corner_web(key: String, pos: Vector2, flip_x: bool) -> void:
	var wtex: Texture2D = attic_tex.get(key, null)
	if wtex == null:
		return
	var ww := float(wtex.get_width())
	var wh := float(wtex.get_height())
	draw_set_transform(Vector2(pos.x + (ww if flip_x else 0.0), pos.y), 0.0, Vector2(-1.0 if flip_x else 1.0, 1.0))
	draw_texture_rect(wtex, Rect2(0.0, 0.0, ww, wh), false, Color(1, 1, 1, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_attic_broom() -> void:
	var bx := ATTIC_BROOM_POS.x
	var fy := ATTIC_BROOM_POS.y
	if state["gravityInverted"]:
		var lx := bx - 10.0
		draw_rect(Rect2(lx, fy - 48.0, 2.0, 48.0), Color("#8f643e"))
		draw_rect(Rect2(lx + 18.0, fy - 48.0, 2.0, 48.0), Color("#8f643e"))
		for ry in [fy - 40.0, fy - 30.0, fy - 20.0, fy - 10.0]:
			draw_rect(Rect2(lx + 2.0, ry, 16.0, 2.0), Color("#b58456"))

	var float_off := (34.0 + sin(state["player"]["animTime"] * 2.4) * 2.5) if state["gravityInverted"] else 0.0
	_draw_soft_shadow(bx, fy, 8.0, 3.0, 0.28)
	var btex: Texture2D = attic_tex.get("broom_0", null)
	if btex != null:
		var bw := float(btex.get_width())
		var bh := float(btex.get_height())
		draw_texture_rect(btex, Rect2(roundf(bx - bw * 0.5), roundf(fy - float_off - bh), bw, bh), false)

func _draw_attic_hatch(pos: Vector2) -> void:
	var hx := pos.x - 18.0
	var hy := pos.y - 16.0
	draw_rect(Rect2(hx, hy, 36.0, 26.0), Color("#0b0810"))
	draw_rect(Rect2(hx - 2.0, hy - 2.0, 40.0, 30.0), Color("#6b4a32"), false, 2.0)
	draw_rect(Rect2(hx, hy - 12.0, 36.0, 10.0), Color("#543824"))
	draw_rect(Rect2(hx, hy - 12.0, 36.0, 10.0), Color("#2e1c11"), false, 1.0)
	draw_rect(Rect2(hx + 7.0, hy + 2.0, 3.0, 24.0), Color("#9e7248"))
	draw_rect(Rect2(hx + 26.0, hy + 2.0, 3.0, 24.0), Color("#9e7248"))
	for ry in [hy + 6.0, hy + 13.0, hy + 20.0]:
		draw_rect(Rect2(hx + 10.0, ry, 16.0, 2.0), Color("#b8895a"))

func _draw_bedroom_ladder() -> void:
	var lx := LADDER_CX - 12.0
	var top_y := 32.0
	var bot_y := 146.0
	draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#15101c"))
	draw_rect(Rect2(lx - 6.0, top_y - 12.0, 36.0, 14.0), Color("#6b4a32"), false, 2.0)
	draw_rect(Rect2(lx, top_y, 3.0, bot_y - top_y), Color("#8f643e"))
	draw_rect(Rect2(lx + 21.0, top_y, 3.0, bot_y - top_y), Color("#8f643e"))
	var ry := top_y + 10.0
	while ry < bot_y - 4.0:
		draw_rect(Rect2(lx + 3.0, ry, 18.0, 3.0), Color("#b58456"))
		ry += 14.0

func _draw_bedroom_room() -> void:
	if tex["room_empty"] != null:
		draw_texture_rect(tex["room_empty"], Rect2(0.0, 0.0, ROOM_W, ROOM_H), false)

	for wd in optional_wall_decor:
		var wt: Texture2D = tex.get(wd["tex"], null)
		if wt != null:
			var wp: Vector2 = wd["pos"]
			draw_texture_rect(wt, Rect2(wp.x, wp.y, float(wt.get_width()), float(wt.get_height())), false)

	if tex["door"] != null:
		var dtex: Texture2D = tex["door"]
		draw_texture_rect(dtex, Rect2(46.0, 142.0 - float(dtex.get_height()), float(dtex.get_width()), float(dtex.get_height())), false)
	if tex["dreamcatcher"] != null and state["dreamcatcherHung"]:
		var dctex: Texture2D = tex["dreamcatcher"]
		draw_texture_rect(dctex, Rect2(116.0, 74.0, float(dctex.get_width()), float(dctex.get_height())), false)
	if tex["notice_board"] != null:
		var nbtex: Texture2D = tex["notice_board"]
		draw_texture_rect(nbtex, Rect2(390.0, 48.0, float(nbtex.get_width()), float(nbtex.get_height())), false)

	_draw_bedroom_ladder()

	if tex["window"] != null:
		var wtex: Texture2D = tex["window"]
		draw_texture_rect(wtex, Rect2(534.0, 36.0, float(wtex.get_width()), float(wtex.get_height())), false)

	for fd in optional_floor_decor:
		if fd.get("under_all", false) and tex.get(fd["tex"], null) != null:
			_draw_prop(fd)

	var drawables: Array = []
	for item in bedroom_furniture:
		drawables.append({"y": item["base_y"], "kind": "prop", "data": item})
	for fd in optional_floor_decor:
		if not fd.get("under_all", false) and tex.get(fd["tex"], null) != null:
			drawables.append({"y": fd["base_y"], "kind": "prop", "data": fd})
	drawables.append({"y": state["cat"]["feetY"], "kind": "cat", "data": {}})
	drawables.append({"y": state["player"]["feetY"], "kind": "girl", "data": {}})
	drawables.sort_custom(func(a, b): return a["y"] < b["y"])

	for d in drawables:
		match d["kind"]:
			"prop": _draw_prop(d["data"])
			"cat": _draw_cat()
			"girl": _draw_girl()

func _draw_prop(item: Dictionary) -> void:
	var t: Texture2D = tex.get(item["tex"], null)
	if t == null:
		return
	var tw := float(t.get_width())
	var th := float(t.get_height())
	var cx := float(item["cx"])
	var by := float(item["base_y"]) + float(item.get("y_offset", 0.0))
	if not item.get("no_shadow", false):
		_draw_soft_shadow(cx, float(item["base_y"]), tw * 0.44, 5.0, 0.25)
	draw_texture_rect(t, Rect2(roundf(cx - tw * 0.5), roundf(by - th), tw, th), false)

func _draw_soft_shadow(cx: float, fy: float, rx: float, ry: float, alpha: float) -> void:
	draw_set_transform(Vector2(cx, fy), 0.0, Vector2(1.0, ry / rx))
	draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_girl() -> void:
	var p: Dictionary = state["player"]
	var cx := roundf(p["cx"])
	var feet_y := roundf(p["feetY"]) + roundf(p["climbOffsetY"])
	_draw_soft_shadow(cx, roundf(p["feetY"]), 11.0, 4.0, 0.22 if p["climbing"] else 0.34)

	var gtex: Texture2D = girl_textures["base"]
	if gtex != null:
		var bob_y := 0.0
		if p["climbing"]:
			bob_y = -1.0 if sin(p["climbTimer"] * 14.0) > 0.0 else 0.0
		elif p["moving"]:
			bob_y = -roundf(absf(sin(p["walkTimer"] * 12.0)) * 2.0)
		else:
			bob_y = -1.0 if sin(p["animTime"] * 2.4) > 0.25 else 0.0
		var flip_x: bool = p["dir"] == "left"
		var dw: float = p["w"]
		var dh: float = p["h"]
		var dx := roundf(cx - dw * 0.5)
		var dy := roundf(feet_y - dh + bob_y)
		draw_set_transform(Vector2(dx + (dw if flip_x else 0.0), dy), 0.0, Vector2(-1.0 if flip_x else 1.0, 1.0))
		draw_texture_rect(gtex, Rect2(0, 0, dw, dh), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_cat() -> void:
	var c: Dictionary = state["cat"]
	var cx := roundf(c["cx"])
	var feet_y := roundf(c["feetY"])
	var flip_x: bool = c["facing"] > 0
	_draw_soft_shadow(cx, feet_y, 10.0, 3.2, 0.30)

	var base_tex: Texture2D = cat_textures["base"]
	if base_tex != null:
		var hop_y := -roundf(absf(sin(c["hopTimer"] * 14.0)) * 3.0) if c["moving"] else 0.0
		var dx := roundf(cx - c["w"] * 0.5)
		var dy := roundf(feet_y - c["h"] + hop_y)
		draw_set_transform(Vector2(dx + (c["w"] if flip_x else 0.0), dy), 0.0, Vector2(-1.0 if flip_x else 1.0, 1.0))
		draw_texture_rect(base_tex, Rect2(0, 0, c["w"], c["h"]), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
