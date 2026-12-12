class_name SubPuzzleSmallBeginnings
extends Node3D

signal puzzle_completed(consequences_count: int)
signal puzzle_failed(reason: String)
signal puzzle_closed
signal puzzle_reset
signal consequence_triggered(step_name: String)
signal caption_emitted(text: String)

@export var standalone_hud := true
@export var manage_camera := true
@export var girl_mirrored := true
@export var puzzle_active := true
@export var hud_layer := 10
@export var show_close_button := false
@export var use_main_game_audio := true

const GRAVITY := 22.0
const GIRL_SPEED := 6.6
const GIRL_JUMP := 9.0
const CAT_SPEED := 7.6
const CAT_JUMP := 10.6
const GIRL_HALF_W := 0.36
const CAT_HALF_W := 0.28
const ICE_HALF_W := 0.65

var tex_gong: Texture2D
var tex_door: Texture2D
var tex_plank: Texture2D
var tex_water: Texture2D
var tex_stone_tile: Texture2D

@onready var world_base: Node3D = $WorldBase
@onready var world_pivot: Node3D = $WorldPivot
@onready var stage_root: Node3D = $WorldPivot/StageRoot
@onready var sun_orb: MeshInstance3D = $WorldBase/SunOrb
@onready var moon_orb: MeshInstance3D = $WorldBase/MoonOrb
@onready var cam: Camera3D = $DroneCamera

var sfx: SfxSynth
var girl: LivelyBot
var cat: LivelyCat

var waterfall_right: MeshInstance3D
var waterfall_left: MeshInstance3D
var pebble_mesh: MeshInstance3D
var gong_ring_mesh: MeshInstance3D
var gate_mesh: MeshInstance3D
var basin_water_mesh: MeshInstance3D
var fire_stream_mesh: MeshInstance3D
var fire_pit_mesh: MeshInstance3D
var ice_mesh: MeshInstance3D
var obsidian_bridge_mesh: MeshInstance3D
var ramp_pivot: Node3D
var lock_switch_mesh: MeshInstance3D
var door_sp: Sprite3D

var hud_canvas: CanvasLayer
var lbl_title: Label
var lbl_chain: Label
var lbl_active: Label
var lbl_status: Label
var lbl_trolls: Label
var lbl_hint: Label
var btn_close: Button
var lbl_context: Label3D

var elapsed := 0.0
var world_angle := 0.0
var target_angle := 0.0
var shake_t := 0.0
var status_t := 0.0
var cam_wide := false
var cam_look := Vector3.ZERO
var won := false
var consequences := 0
var active_idx := 1 # 0 = Girl, 1 = Cat

# Girl state
var gx := -7.2
var gy := 0.0
var gvx := 0.0
var gvy := 0.0
var g_ground := true
var g_coyote := 0.0
var g_jump_buf := 0.0

# Cat state
var cx := -5.2
var cy := 0.0
var cvx := 0.0
var cvy := 0.0
var c_ground := true
var c_coyote := 0.0
var c_jump_buf := 0.0
var cat_loaf := false

# Puzzle state
var pebble_x := -4.3
var pebble_vx := 0.0
var pebble_nudged := false
var trigger_stone_hit := false

var gong_dir := 0
var gong_ring_t := 0.0

var gate_open := false
var basin_level := 1.0
var fire_flow_x := -8.6
var fire_pit_h := 0.0
var fire_revealed := false
var fire_bounce_cd := 0.0

var ice_x := -1.8
var ice_y := 0.65
var ice_vx := 0.0
var ice_vy := 0.0
var ice_in_chasm := false
var grabbing_ice := false
var grab_side := 1.0

var obsidian_ready := false
var ramp_angle := -0.34
var ramp_locked := false
var door_x := 12.6
var door_charmed := false
var door_scared_cd := 0.0

var fx_particles: Array[Dictionary] = []


func _resolve_tex(file_name: String) -> Texture2D:
	var script_obj: Script = get_script() as Script
	if script_obj != null and not script_obj.resource_path.is_empty():
		var rel_path := script_obj.resource_path.get_base_dir().path_join("../assets/sprites/" + file_name).simplify_path()
		if ResourceLoader.exists(rel_path):
			return load(rel_path) as Texture2D
	return load("res://assets/sprites/" + file_name) as Texture2D


func _host_audio(cue: String) -> void:
	if not use_main_game_audio:
		return
	var audio_mgr := get_node_or_null("/root/AudioManager")
	var story_audio := get_node_or_null("/root/StoryAudio")
	match cue:
		"task_open":
			if story_audio != null and story_audio.has_method("on_task_open"):
				story_audio.call("on_task_open")
		"task_close":
			if story_audio != null and story_audio.has_method("on_task_close"):
				story_audio.call("on_task_close")
		"pebble":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "ui", "tick")
		"world_tilt":
			if story_audio != null and story_audio.has_method("on_miniature_tilt"):
				story_audio.call("on_miniature_tilt")
		"gong":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "story", "clang")
				audio_mgr.call("PlaySFX", "story", "room_rumble")
		"fire":
			if story_audio != null and story_audio.has_method("on_fire_lit"):
				story_audio.call("on_fire_lit")
			elif audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "world", "fire_crackle")
		"obsidian":
			if story_audio != null and story_audio.has_method("on_item_combine"):
				story_audio.call("on_item_combine")
		"interact":
			if audio_mgr != null and audio_mgr.has_method("PlaySFX"):
				audio_mgr.call("PlaySFX", "ui", "interact")
		"fail":
			if story_audio != null and story_audio.has_method("on_task_fail"):
				story_audio.call("on_task_fail")
		"win":
			if story_audio != null and story_audio.has_method("on_task_success"):
				story_audio.call("on_task_success")


func open_puzzle(mirrored: bool = girl_mirrored) -> void:
	girl_mirrored = mirrored
	puzzle_active = true
	visible = true
	if hud_canvas != null:
		hud_canvas.visible = standalone_hud
	if cam != null:
		cam.current = manage_camera
	_host_audio("task_open")
	_update_ui()
	if lbl_status != null and not lbl_status.text.is_empty():
		caption_emitted.emit(lbl_status.text)


func close_puzzle() -> void:
	puzzle_active = false
	_host_audio("task_close")
	puzzle_closed.emit()


func set_puzzle_active(active: bool) -> void:
	puzzle_active = active
	if hud_canvas != null:
		hud_canvas.visible = standalone_hud and active


func set_mirrored(mirrored: bool) -> void:
	girl_mirrored = mirrored
	if is_inside_tree() and girl != null:
		_update_ui()


func is_solved() -> bool:
	return won


func get_state() -> Dictionary:
	return {
		"won": won,
		"consequences": consequences,
		"girl_mirrored": girl_mirrored,
		"pebble_nudged": pebble_nudged,
		"trigger_stone_hit": trigger_stone_hit,
		"gate_open": gate_open,
		"basin_level": basin_level,
		"fire_revealed": fire_revealed,
		"ice_x": ice_x,
		"ice_y": ice_y,
		"ice_in_chasm": ice_in_chasm,
		"obsidian_ready": obsidian_ready,
		"ramp_locked": ramp_locked,
		"door_x": door_x,
		"door_charmed": door_charmed,
		"gx": gx,
		"gy": gy,
		"cx": cx,
		"cy": cy,
		"cat_loaf": cat_loaf,
	}


func apply_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	won = bool(data.get("won", won))
	consequences = int(data.get("consequences", consequences))
	girl_mirrored = bool(data.get("girl_mirrored", girl_mirrored))
	pebble_nudged = bool(data.get("pebble_nudged", pebble_nudged))
	trigger_stone_hit = bool(data.get("trigger_stone_hit", trigger_stone_hit))
	gate_open = bool(data.get("gate_open", gate_open))
	basin_level = float(data.get("basin_level", basin_level))
	fire_revealed = bool(data.get("fire_revealed", fire_revealed))
	ice_x = float(data.get("ice_x", ice_x))
	ice_y = float(data.get("ice_y", ice_y))
	ice_in_chasm = bool(data.get("ice_in_chasm", ice_in_chasm))
	obsidian_ready = bool(data.get("obsidian_ready", obsidian_ready))
	ramp_locked = bool(data.get("ramp_locked", ramp_locked))
	door_x = float(data.get("door_x", door_x))
	door_charmed = bool(data.get("door_charmed", door_charmed))
	gx = float(data.get("gx", gx))
	gy = float(data.get("gy", gy))
	cx = float(data.get("cx", cx))
	cy = float(data.get("cy", cy))
	cat_loaf = bool(data.get("cat_loaf", cat_loaf))

	pebble_mesh.visible = not trigger_stone_hit
	gate_mesh.visible = not gate_open
	basin_water_mesh.visible = basin_level > 0.02 and not obsidian_ready
	basin_water_mesh.scale = Vector3(1.0, maxf(basin_level, 0.01), 1.35)
	basin_water_mesh.position.y = 0.8 * basin_level
	ice_mesh.visible = not obsidian_ready
	ice_mesh.position = Vector3(ice_x, ice_y, 0.0)
	obsidian_bridge_mesh.visible = obsidian_ready
	if obsidian_ready:
		fire_pit_mesh.visible = false
		fire_stream_mesh.visible = false
		target_angle = 0.0
	elif trigger_stone_hit:
		target_angle = deg_to_rad(-8.5)
	lock_switch_mesh.position.y = 2.41 if ramp_locked else 2.46
	door_sp.position.x = door_x
	cat.set_loaf(cat_loaf)
	_update_ui()


func _ready() -> void:
	tex_gong = _resolve_tex("gong.png")
	tex_door = _resolve_tex("exit_door.png")
	tex_plank = _resolve_tex("plank.png")
	tex_water = _resolve_tex("water_tile.png")
	tex_stone_tile = _resolve_tex("stone_tile.png")

	sfx = SfxSynth.new()
	add_child(sfx)

	_apply_editor_materials_and_grass()
	_build_dynamic_props()
	_build_actors()
	_build_hud()

	if cam != null:
		cam.current = manage_camera

	reset_puzzle()

	if "--test-boot" in OS.get_cmdline_user_args():
		for i in range(15):
			_process(0.016)
		active_idx = 1
		pebble_nudged = true
		cat.set_loaf(true)
		for i in range(25):
			_process(0.016)
		print("TRIAL4_SUBPUZZLE_OK")
		get_tree().quit()


func _mat(col: Color, rough: float = 0.88, emissive: bool = false, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.5
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _pixel_mat(tex: Texture2D, uv_scale: Vector3 = Vector3.ONE, albedo: Color = Color.WHITE, transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = albedo
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = uv_scale
	m.roughness = 0.92
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _grass_sway_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float h = clamp(VERTEX.y + 0.12, 0.0, 0.35);
	float wpos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x + (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z;
	VERTEX.x += sin(TIME * 2.9 + wpos * 1.6) * 0.095 * (h / 0.28);
	VERTEX.z += cos(TIME * 2.2 + wpos * 1.3) * 0.05 * (h / 0.28);
}
void fragment() {
	ALBEDO = vec3(0.30, 0.82, 0.38);
	ROUGHNESS = 0.80;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


func _water_shader_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
uniform sampler2D water_tex : filter_nearest;
void vertex() {
	VERTEX.y += sin(TIME * 3.4 + VERTEX.x * 2.2 + VERTEX.z * 2.0) * 0.04;
}
void fragment() {
	vec2 uv = UV * vec2(2.0, 1.5) + vec2(TIME * 0.18, sin(TIME * 1.8) * 0.04);
	vec3 tex_col = texture(water_tex, uv).rgb;
	ALBEDO = mix(tex_col, vec3(0.32, 0.82, 1.0), 0.35);
	EMISSION = vec3(0.08, 0.32, 0.55);
	ROUGHNESS = 0.15;
	ALPHA = 0.86;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("water_tex", tex_water)
	return sm


func _fire_shader_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
void vertex() {
	VERTEX.y += sin(TIME * 9.0 + VERTEX.x * 3.5 + VERTEX.z * 3.0) * 0.05;
}
void fragment() {
	float flicker = 0.5 + 0.5 * sin(TIME * 11.0 + UV.x * 14.0 + sin(TIME * 6.0 + UV.y * 8.0));
	vec3 deep_orange = vec3(0.95, 0.25, 0.05);
	vec3 bright_gold = vec3(1.0, 0.78, 0.16);
	vec3 col = mix(deep_orange, bright_gold, flicker);
	ALBEDO = col;
	EMISSION = col * (1.35 + flicker * 0.55);
	ROUGHNESS = 0.35;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


func _ice_shader_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix;
void fragment() {
	float shimmer = 0.5 + 0.5 * sin(TIME * 2.4 + UV.x * 6.0 + UV.y * 6.0);
	ALBEDO = mix(vec3(0.55, 0.90, 1.0), vec3(0.85, 0.98, 1.0), shimmer * 0.5);
	EMISSION = vec3(0.14, 0.52, 0.75) * (0.45 + shimmer * 0.25);
	ROUGHNESS = 0.10;
	ALPHA = 0.88;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	return sm


func _apply_editor_materials_and_grass() -> void:
	# Apply crisp materials to editor-placed meshes in SubPuzzle_SmallBeginnings.tscn
	var needle: MeshInstance3D = world_base.get_node("BalanceNeedle")
	needle.material_override = _mat(Color("#54647a"), 0.45, true)
	sun_orb.material_override = _mat(Color("#ffcf56"), 0.2, true)
	moon_orb.material_override = _mat(Color("#b8d9ff"), 0.2, true)

	var hull: MeshInstance3D = stage_root.get_node("EarthHull")
	hull.material_override = _mat(Color("#2d2a30"), 0.96)

	var rock_mat := _mat(Color("#494440"), 0.94)
	var grass_mat := _mat(Color("#368f40"), 0.86)
	var ice_wall_mat := _ice_shader_mat()

	for m_name in ["LeftMesa", "ChasmMesa", "MidMesa", "PeakMesa"]:
		var mesa: Node3D = stage_root.get_node(m_name)
		(mesa.get_node("Rock") as MeshInstance3D).material_override = rock_mat
		(mesa.get_node("GrassCap") as MeshInstance3D).material_override = grass_mat

	for sp_name in ["IceSpireL1", "IceSpireL2", "IceSpireR1", "IceSpireR2"]:
		var sp: MeshInstance3D = stage_root.get_node(sp_name)
		sp.material_override = ice_wall_mat

	# Starfield
	var star_mesh := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 190
	var box := BoxMesh.new()
	box.size = Vector3(0.13, 0.13, 0.13)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color("#e3f0ff")
	box.material = smat
	mm.mesh = box
	for i in range(190):
		var x: float = fmod(i * 7.31, 52.0) - 26.0
		var y: float = fmod(i * 4.17, 26.0) - 10.0
		var z: float = -10.0 - float(i % 12)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y, z)))
	star_mesh.multimesh = mm
	add_child(star_mesh)

	# Swaying 3D grass + flowers on LeftMesa and PeakMesa
	_spawn_grass_patch(-5.0, 13.0, 0.0, 140)
	_spawn_grass_patch(12.65, 4.4, 2.4, 48)


func _spawn_grass_patch(cx_m: float, w: float, y_top: float, count: int) -> void:
	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.instance_count = count
	var blade := PrismMesh.new()
	blade.size = Vector3(0.075, 0.26, 0.03)
	blade.material = _grass_sway_mat()
	gmm.mesh = blade
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(cx_m) * 113.0) + 29
	for i in range(count):
		var bx: float = rng.randf_range(cx_m - w * 0.44, cx_m + w * 0.44)
		var bz: float = rng.randf_range(-1.7, -0.3)
		var b := Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU))
		b = b.scaled(Vector3(1.0, rng.randf_range(0.75, 1.38), 1.0))
		gmm.set_instance_transform(i, Transform3D(b, Vector3(bx, y_top + 0.12, bz)))
	var grass_mm := MultiMeshInstance3D.new()
	grass_mm.multimesh = gmm
	stage_root.add_child(grass_mm)


func _build_dynamic_props() -> void:
	var water_mat := _water_shader_mat()
	var fire_mat := _fire_shader_mat()
	var ice_mat := _ice_shader_mat()

	waterfall_left = stage_root.get_node("WaterfallLeft")
	waterfall_left.material_override = water_mat
	waterfall_right = stage_root.get_node("WaterfallRight")
	waterfall_right.material_override = water_mat

	basin_water_mesh = stage_root.get_node("BasinWater")
	basin_water_mesh.material_override = water_mat

	gate_mesh = stage_root.get_node("BasinGate")
	gate_mesh.material_override = _pixel_mat(tex_plank, Vector3(1, 2, 1))

	var ped: MeshInstance3D = stage_root.get_node("PebblePedestal")
	ped.material_override = _mat(Color("#6b7482"), 0.85)
	pebble_mesh = stage_root.get_node("TinyPebble")
	pebble_mesh.material_override = _mat(Color("#ffe26a"), 0.25, true)

	var gong_sp: Sprite3D = stage_root.get_node("GongSprite")
	gong_sp.texture = tex_gong

	gong_ring_mesh = stage_root.get_node("GongRing")
	gong_ring_mesh.material_override = _mat(Color("#ffe082"), 0.3, true)

	fire_stream_mesh = stage_root.get_node("FireStream")
	fire_stream_mesh.material_override = fire_mat
	fire_pit_mesh = stage_root.get_node("FirePit")
	fire_pit_mesh.material_override = fire_mat

	ice_mesh = stage_root.get_node("IceBlock")
	ice_mesh.material_override = ice_mat

	obsidian_bridge_mesh = stage_root.get_node("ObsidianBridge")
	obsidian_bridge_mesh.material_override = _mat(Color("#271b36"), 0.28)

	ramp_pivot = stage_root.get_node("RampPivot")
	(ramp_pivot.get_node("RampPlank") as MeshInstance3D).material_override = _pixel_mat(tex_plank, Vector3(3, 1, 1))
	(ramp_pivot.get_node("CatPad") as MeshInstance3D).material_override = _mat(Color("#ffaa3b"), 0.45, true)

	lock_switch_mesh = stage_root.get_node("LockSwitch")
	lock_switch_mesh.material_override = _mat(Color("#6eff89"), 0.4, true)

	door_sp = stage_root.get_node("ExitDoor")
	door_sp.texture = tex_door


func _build_actors() -> void:
	girl = LivelyBot.new()
	world_pivot.add_child(girl)

	cat = LivelyCat.new()
	world_pivot.add_child(cat)

	lbl_context = Label3D.new()
	lbl_context.pixel_size = 0.012
	lbl_context.font_size = 26
	lbl_context.outline_size = 6
	lbl_context.modulate = Color("#ffe599")
	lbl_context.position = Vector3(0.0, 2.55, 0.1)
	lbl_context.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	girl.add_child(lbl_context)


func _build_hud() -> void:
	hud_canvas = CanvasLayer.new()
	hud_canvas.layer = hud_layer
	hud_canvas.visible = standalone_hud
	add_child(hud_canvas)

	lbl_title = _make_label(Vector2(20, 12), Vector2(560, 28), 18, Color("#ffe89e"), hud_canvas)
	lbl_title.text = "SMALL BEGINNINGS — One Tiny Nudge Tilts the Flat Earth"

	lbl_trolls = _make_label(Vector2(900, 12), Vector2(280, 26), 15, Color("#ff9e9e"), hud_canvas)
	lbl_trolls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	btn_close = Button.new()
	btn_close.text = "✕ [Esc]"
	btn_close.position = Vector2(1188, 8)
	btn_close.size = Vector2(78, 30)
	btn_close.visible = show_close_button
	btn_close.pressed.connect(close_puzzle)
	hud_canvas.add_child(btn_close)

	lbl_chain = _make_label(Vector2(60, 40), Vector2(1160, 24), 13, Color("#b8e6ff"), hud_canvas)
	lbl_chain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_active = _make_label(Vector2(260, 66), Vector2(760, 26), 15, Color("#5ce6ff"), hud_canvas)
	lbl_active.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_status = _make_label(Vector2(140, 100), Vector2(1000, 72), 22, Color.WHITE, hud_canvas)
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	lbl_hint = _make_label(Vector2(40, 676), Vector2(1200, 28), 14, Color("#e8effa"), hud_canvas)
	lbl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_hint.text = "Tab/Q: Switch Girl ↔ Cat   •   Move: A/D   •   Jump: Space/W   •   Action (Tap Pebble/Gong/Loaf/Purr): E or Click   •   Cam: C   •   Reset: R"


func _make_label(pos: Vector2, sz: Vector2, fsize: int, col: Color, parent: Node) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.04, 0.05, 0.09, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l


func reset_puzzle() -> void:
	won = false
	consequences = 0
	world_angle = 0.0
	target_angle = 0.0
	gong_dir = 0
	gong_ring_t = 0.0
	gong_ring_mesh.visible = false
	active_idx = 1

	gx = -7.2; gy = 0.0; gvx = 0.0; gvy = 0.0; g_ground = true
	cx = -5.2; cy = 0.0; cvx = 0.0; cvy = 0.0; c_ground = true
	cat_loaf = false
	cat.set_loaf(false)

	pebble_x = -4.3; pebble_vx = 0.0
	pebble_nudged = false
	trigger_stone_hit = false
	pebble_mesh.visible = true
	pebble_mesh.position = Vector3(pebble_x, 0.44, 0.3)

	gate_open = false
	gate_mesh.visible = true
	basin_level = 1.0
	basin_water_mesh.visible = true
	basin_water_mesh.scale = Vector3(1.0, 1.0, 1.35)
	basin_water_mesh.position.y = 0.8
	fire_flow_x = -8.6
	fire_stream_mesh.visible = false
	fire_pit_mesh.visible = false
	fire_pit_h = 0.0
	fire_revealed = false
	waterfall_left.visible = false
	waterfall_right.visible = false

	ice_x = -1.8; ice_y = 0.65; ice_vx = 0.0; ice_vy = 0.0
	ice_in_chasm = false
	grabbing_ice = false
	ice_mesh.visible = true
	ice_mesh.position = Vector3(ice_x, ice_y, 0.0)

	obsidian_ready = false
	obsidian_bridge_mesh.visible = false

	ramp_angle = -0.34
	ramp_pivot.rotation.z = ramp_angle
	ramp_locked = false
	lock_switch_mesh.position.y = 2.46

	door_x = 12.6
	door_charmed = false
	door_sp.position = Vector3(door_x, 2.4 + 18.0 * door_sp.pixel_size, -0.3)

	_update_ui()
	_show_status("Tap the Tiny Glowing Pebble [E] to start the Flat-Earth chain reaction!", 3.2)
	cam_look = Vector3(cx, 0.8, -0.4)
	if cam != null:
		cam.position = Vector3(cx, 4.4, 8.8)
		cam.look_at(cam_look, Vector3.UP)
	puzzle_reset.emit()


func _update_ui() -> void:
	girl.set_active(active_idx == 0)
	cat.set_active(active_idx == 1)
	if active_idx == 0:
		var mode_tag := "Mirrored A/D" if girl_mirrored else "Normal A/D"
		lbl_active.text = "ACTIVE: GIRL (%s  •  2kg)" % mode_tag
		lbl_active.add_theme_color_override("font_color", Color("#5ce6ff"))
	else:
		var w_str := "5.0kg LOAF" if cat_loaf else "0.5kg"
		lbl_active.text = "ACTIVE: CAT (Normal A/D  •  %s  •  E: Tap/Loaf/Purr)" % w_str
		lbl_active.add_theme_color_override("font_color", Color("#ffbe5c"))
	lbl_trolls.text = "Flat-Earth Consequences: %d" % consequences

	var s1 := "[✓] 1. Tiny Pebble" if pebble_nudged else "[•] 1. Tap Tiny Pebble"
	var s2 := "[✓] 2. World Tilts" if trigger_stone_hit else "[ ] 2. World Tilts"
	var s3 := "[✓] 3. Water -> Fire" if fire_revealed else "[ ] 3. Ocean Ignites"
	var s4 := "[✓] 4. Obsidian" if obsidian_ready else "[ ] 4. Ice + Fire"
	var s5 := "[✓] 5. Kitty Saves All" if door_charmed else "[ ] 5. Loaf & Charm"
	lbl_chain.text = "%s   →   %s   →   %s   →   %s   →   %s" % [s1, s2, s3, s4, s5]


func _show_status(msg: String, dur: float = 2.4) -> void:
	lbl_status.text = msg
	status_t = dur
	if not msg.is_empty():
		caption_emitted.emit(msg)


func _unhandled_input(event: InputEvent) -> void:
	if not puzzle_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if show_close_button:
					close_puzzle()
					return
			KEY_TAB, KEY_Q:
				if not won:
					active_idx = 1 - active_idx
					_update_ui()
					if active_idx == 1:
						sfx.play_meow()
						cat.say("Mrow!", 1.1)
					else:
						girl.say("Wait... A/D?", 1.1)
			KEY_SPACE, KEY_W, KEY_UP:
				if active_idx == 0:
					g_jump_buf = 0.13
				else:
					if cat_loaf:
						cat_loaf = false
						cat.set_loaf(false)
						_update_ui()
					c_jump_buf = 0.13
			KEY_C:
				cam_wide = not cam_wide
			KEY_R:
				reset_puzzle()
			KEY_E:
				_trigger_action()

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_trigger_action()


func _trigger_action() -> void:
	if won:
		return

	var ax := gx if active_idx == 0 else cx
	var ay := gy if active_idx == 0 else cy

	if not pebble_nudged and absf(ax - pebble_x) < 1.5 and ay < 1.2:
		pebble_nudged = true
		pebble_vx = 3.2
		consequences += 1
		sfx.play_pebble()
		_host_audio("pebble")
		consequence_triggered.emit("pebble_tapped")
		_update_ui()
		if active_idx == 1:
			cat.trigger_happy()
			cat.say("*paw tap*", 1.4)
		else:
			girl.say("Oops, one pebble...", 1.4)
		_spawn_fx(Vector3(pebble_x, 0.4, 0.3), Color("#ffe26a"), 10)
		_show_status("One tiny pebble rolls...", 1.6)
		return

	if active_idx == 1:
		if absf(cx - door_x) < 2.2 and cy > 2.0 and not door_charmed:
			door_charmed = true
			consequences += 1
			sfx.play_meow()
			_host_audio("win")
			cat.trigger_happy()
			cat.say("Purr~ ♥", 2.0)
			consequence_triggered.emit("door_charmed")
			_update_ui()
			_spawn_fx(Vector3(door_x, 3.6, 0.3), Color("#ff7ab8"), 18)
			_show_status("Door fell in love with the Kitty! ♥", 2.2)
		elif absf(cx - (-6.2)) < 1.7 and cy < 1.2:
			_ring_gong()
		else:
			cat_loaf = not cat_loaf
			cat.set_loaf(cat_loaf)
			_update_ui()
			if cat_loaf:
				sfx.play_meow()
				_host_audio("interact")
				shake_t = 0.1
				_spawn_fx(Vector3(cx, cy + 0.1, 0.3), Color("#ffcf87"), 8)
		return

	if not gate_open and absf(gx - (-8.4)) < 1.8 and gy < 1.5:
		gate_open = true
		gate_mesh.visible = false
		sfx.play_gong()
		_host_audio("gong")
		shake_t = 0.2
		_spawn_fx(Vector3(-8.4, 0.9, 0.2), Color("#ff7029"), 16)
		girl.trigger_surprised()
	elif absf(gx - (-6.2)) < 1.7 and gy < 1.2:
		_ring_gong()


func _ring_gong() -> void:
	gong_dir = -1 if gong_dir != -1 else 1
	target_angle = deg_to_rad(-9.0 if gong_dir == -1 else 9.0)
	gong_ring_t = 1.0
	shake_t = 0.22
	sfx.play_gong()
	_host_audio("gong")
	var dir_txt := "RIGHT" if gong_dir == -1 else "LEFT"
	_show_status("Gong! Flat earth tilts %s!" % dir_txt, 1.8)


func _spawn_fx(pos: Vector3, col: Color, count: int) -> void:
	for _i in range(count):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.1
		sm.height = 0.2
		m.mesh = sm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = col
		pmat.emission_enabled = true
		pmat.emission = col
		pmat.emission_energy_multiplier = 1.2
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = pmat
		m.position = pos
		world_pivot.add_child(m)
		fx_particles.append({
			"node": m,
			"mat": pmat,
			"vx": randf_range(-3.0, 3.0),
			"vy": randf_range(1.5, 5.2),
			"life": randf_range(0.3, 0.65),
		})


func _process(delta: float) -> void:
	if not puzzle_active:
		return
	var dt := minf(delta, 0.05)
	elapsed += dt

	sun_orb.position = Vector3(cos(elapsed * 0.22) * 14.0, 8.2 + sin(elapsed * 0.44) * 0.8, -8.5 + sin(elapsed * 0.22) * 3.0)
	moon_orb.position = Vector3(-cos(elapsed * 0.22) * 14.0, 7.6 - sin(elapsed * 0.44) * 0.8, -8.5 - sin(elapsed * 0.22) * 3.0)

	if status_t > 0.0:
		status_t -= dt
		if status_t <= 0.0 and not won:
			lbl_status.text = ""
	if fire_bounce_cd > 0.0:
		fire_bounce_cd -= dt
	if door_scared_cd > 0.0:
		door_scared_cd -= dt

	if cam != null:
		if shake_t > 0.0:
			shake_t -= dt
			cam.h_offset = randf_range(-0.12, 0.12)
			cam.v_offset = randf_range(-0.12, 0.12)
		else:
			cam.h_offset = 0.0
			cam.v_offset = 0.0

	if gong_ring_t > 0.0:
		gong_ring_t = maxf(gong_ring_t - dt * 1.5, 0.0)
		gong_ring_mesh.visible = gong_ring_t > 0.0
		var sc: float = 0.5 + (1.0 - gong_ring_t) * 2.5
		gong_ring_mesh.scale = Vector3(sc, 1.0, sc)

	waterfall_right.visible = world_angle < -0.05 and fire_revealed
	waterfall_left.visible = world_angle > 0.05 and fire_revealed

	world_angle = lerpf(world_angle, target_angle, 1.0 - exp(-4.5 * dt))
	world_pivot.rotation.z = world_angle

	if not won:
		_step_small_beginning(dt)
		_step_water_to_fire(dt)
		_step_ice_physics(dt)
		_step_girl(dt)
		_step_cat(dt)
		_step_ramp_and_door(dt)

	_update_fx(dt)
	girl.position = Vector3(gx, gy, 0.35)
	cat.position = Vector3(cx, cy, 0.55)

	girl.update_life(dt, gvx, clampf(absf(gvx) / GIRL_SPEED, 0.0, 1.0), g_ground)
	cat.update_life(dt, cvx, clampf(absf(cvx) / CAT_SPEED, 0.0, 1.0), c_ground, gx)
	if manage_camera and cam != null:
		_update_camera(dt)


func _step_small_beginning(dt: float) -> void:
	if not pebble_nudged:
		pebble_mesh.position.y = 0.44 + sin(elapsed * 4.0) * 0.05
		return
	if not trigger_stone_hit:
		pebble_x += pebble_vx * dt
		pebble_mesh.position = Vector3(pebble_x, 0.25, 0.3)
		pebble_mesh.rotation.z -= pebble_vx * dt * 5.0
		if pebble_x >= -2.9:
			trigger_stone_hit = true
			pebble_mesh.visible = false
			gong_dir = -1
			target_angle = deg_to_rad(-8.5)
			gate_open = true
			gate_mesh.visible = false
			consequences += 1
			sfx.play_gong()
			_host_audio("world_tilt")
			shake_t = 0.32
			consequence_triggered.emit("world_tilted")
			_update_ui()
			_spawn_fx(Vector3(-8.4, 1.0, 0.2), Color("#7ad9ff"), 16)
			_show_status("CONSEQUENCE: One pebble tilted the Flat Earth & burst the Ocean!", 3.0)


func _step_water_to_fire(dt: float) -> void:
	if not gate_open or obsidian_ready:
		return

	if world_angle < -0.04 and basin_level > 0.01:
		basin_level = maxf(basin_level - dt * 0.42, 0.0)
		basin_water_mesh.scale = Vector3(1.0, maxf(basin_level, 0.01), 1.35)
		basin_water_mesh.position.y = 0.8 * basin_level
		basin_water_mesh.visible = basin_level > 0.02

		if not fire_revealed:
			fire_revealed = true
			consequences += 1
			sfx.play_fire()
			_host_audio("fire")
			consequence_triggered.emit("water_to_fire")
			_update_ui()
			girl.trigger_surprised()
			girl.say("FIRE OCEAN?!", 1.8)
			_show_status("WATER IGNITED INTO FIRE IN FLAT-EARTH AIR!", 2.8)

		fire_flow_x = minf(fire_flow_x + 12.5 * dt, 1.6)
		var sw: float = fire_flow_x - (-8.6)
		if sw > 0.1:
			fire_stream_mesh.visible = true
			fire_stream_mesh.scale = Vector3(sw, 0.26, 2.5)
			fire_stream_mesh.position = Vector3(-8.6 + sw * 0.5, 0.13, 0.0)

		if fire_flow_x >= 1.5:
			fire_pit_h = minf(fire_pit_h + 2.2 * dt, 2.05)
			fire_pit_mesh.visible = true
			fire_pit_mesh.scale = Vector3(1.0, fire_pit_h, 0.72)
			fire_pit_mesh.position = Vector3(4.0, -2.2 + fire_pit_h * 0.5, 0.0)
	else:
		fire_stream_mesh.visible = false

	if fire_stream_mesh.visible and fire_bounce_cd <= 0.0:
		if gx >= -8.6 and gx <= fire_flow_x and gy < 0.35:
			fire_bounce_cd = 0.5
			gvy = 7.8; g_ground = false
			sfx.play_fire()
			girl.trigger_surprised(); girl.say("HOT HOT!!", 1.2)
		if cx >= -8.6 and cx <= fire_flow_x and cy < 0.35:
			fire_bounce_cd = 0.5
			cvy = 8.4; c_ground = false
			sfx.play_meow()
			cat.say("HISS!!", 1.2)

	if fire_pit_h > 0.35 and fire_bounce_cd <= 0.0:
		if gx > 1.5 and gx < 6.5 and gy <= -2.2 + fire_pit_h + 0.2:
			fire_bounce_cd = 0.55
			gvy = 10.2; gvx = -3.5; g_ground = false
			sfx.play_fire()
			girl.trigger_surprised(); girl.say("MY SNEAKERS!!", 1.4)
		if cx > 1.5 and cx < 6.5 and cy <= -2.2 + fire_pit_h + 0.2:
			fire_bounce_cd = 0.55
			cvy = 10.8; cvx = -3.5; c_ground = false
			sfx.play_meow()
			cat.say("MEOWCH!!", 1.4)


func _step_ice_physics(dt: float) -> void:
	if obsidian_ready:
		return

	if not ice_in_chasm:
		var slope_sin := -sin(world_angle)
		var mu_static := 0.085
		var mu_kinetic := 0.032
		if not grabbing_ice:
			if absf(ice_vx) > 0.05 or absf(slope_sin) > mu_static:
				var acc := slope_sin * GRAVITY * 1.45
				var fric_dir := signf(ice_vx) if absf(ice_vx) > 0.05 else signf(slope_sin)
				acc -= fric_dir * mu_kinetic * GRAVITY * cos(world_angle)
				ice_vx += acc * dt
				ice_vx *= exp(-0.85 * dt)
				if absf(slope_sin) <= mu_static and absf(ice_vx) < 0.12:
					ice_vx = 0.0
			ice_x += ice_vx * dt

		if ice_x < -8.0:
			ice_x = -8.0; ice_vx = 0.0
		if ice_x > 1.35:
			ice_in_chasm = true
			grabbing_ice = false
		elif randf() < 0.35 and absf(ice_vx) > 1.2:
			_spawn_fx(Vector3(ice_x, 0.1, 0.4), Color("#baf2ff"), 1)
	else:
		ice_vy -= GRAVITY * dt
		ice_y += ice_vy * dt
		ice_x = clampf(ice_x + ice_vx * 0.4 * dt, 2.2, 5.8)
		if ice_y <= -1.55:
			ice_y = -1.55; ice_vy = 0.0; ice_vx = 0.0

	ice_mesh.position = Vector3(ice_x, ice_y, 0.0)

	if ice_in_chasm and fire_pit_h > 0.35 and not obsidian_ready:
		obsidian_ready = true
		ice_mesh.visible = false
		fire_pit_mesh.visible = false
		fire_stream_mesh.visible = false
		obsidian_bridge_mesh.visible = true
		target_angle = 0.0
		gong_dir = 0
		consequences += 1
		sfx.play_obsidian()
		_host_audio("obsidian")
		shake_t = 0.25
		consequence_triggered.emit("obsidian_bridge")
		_update_ui()
		_spawn_fx(Vector3(4.0, 0.2, 0.3), Color("#e6f7ff"), 24)
		_spawn_fx(Vector3(4.0, 0.2, -0.3), Color("#b47aff"), 16)
		girl.trigger_happy(); girl.say("OBSIDIAN!!", 1.8)
		_show_status("ICE + FIRE = OBSIDIAN BRIDGE! Now Loaf Cat on the Ramp!", 2.8)


func _step_girl(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	var sign_dir := -1.0 if girl_mirrored else 1.0
	var mv := (r - l) * sign_dir if active_idx == 0 else 0.0

	var hold_grab := (active_idx == 0) and (Input.is_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var sep := ICE_HALF_W + GIRL_HALF_W
	if not ice_in_chasm and g_ground and gy < 0.35 and hold_grab and absf(gx - ice_x) <= sep + 0.4:
		if not grabbing_ice:
			grabbing_ice = true
			grab_side = 1.0 if gx >= ice_x else -1.0
	else:
		grabbing_ice = false

	var spd := 3.8 if grabbing_ice else GIRL_SPEED
	var slope_pull := (-sin(world_angle) * 6.5) if absf(world_angle) > 0.08 else 0.0
	gvx = mv * spd + slope_pull

	g_coyote = 0.11 if g_ground else maxf(g_coyote - dt, 0.0)
	g_jump_buf = maxf(g_jump_buf - dt, 0.0)
	if g_jump_buf > 0.0 and g_coyote > 0.0 and not grabbing_ice:
		gvy = GIRL_JUMP
		g_ground = false; g_coyote = 0.0; g_jump_buf = 0.0
		sfx.play_jump()
		girl.trigger_jump_stretch()
		_spawn_fx(Vector3(gx, gy + 0.1, 0.3), Color("#d0dce6"), 4)

	gvy -= GRAVITY * dt
	var nx := gx + gvx * dt
	var ny := gy + gvy * dt

	if grabbing_ice:
		ice_x = clampf(nx - grab_side * sep, -8.0, 1.5)
		ice_vx = gvx
		nx = ice_x + grab_side * sep
	elif not ice_in_chasm and gy < 1.15 and absf(nx - ice_x) < sep:
		if gx >= ice_x:
			ice_x = clampf(nx - sep, -8.0, 1.5)
			ice_vx = minf(gvx, -1.2)
			nx = ice_x + sep
		else:
			ice_x = clampf(nx + sep, -8.0, 1.5)
			ice_vx = maxf(gvx, 1.2)
			nx = ice_x - sep

	if nx > 10.5 - GIRL_HALF_W and gy < 2.05 and gx <= 10.5 - GIRL_HALF_W:
		nx = 10.5 - GIRL_HALF_W

	var floor_y := _get_floor_y(nx, gy, true)
	gx = nx
	if ny <= floor_y and gvy <= 0.0 and floor_y > -50.0:
		if not g_ground and gvy < -4.0:
			girl.trigger_land_squash()
			_spawn_fx(Vector3(gx, floor_y + 0.1, 0.3), Color("#d0dce6"), 5)
		gy = floor_y; gvy = 0.0; g_ground = true
	else:
		gy = ny; g_ground = false

	if gx < -11.6 or gy < -6.5:
		if gx < -11.6:
			gx = -5.8; gy = 5.4; gvx = 0.0; gvy = -1.0
			consequences += 1; _update_ui()
			sfx.play_jump()
			girl.trigger_surprised(); girl.say("EDGE WRAP?!", 1.5)
			_show_status("FLAT-EARTH EDGE WRAP!", 1.8)
		else:
			gx = -7.0; gy = 1.0; gvx = 0.0; gvy = 0.0
			consequences += 1; _update_ui()
			puzzle_failed.emit("abyss_fall")


func _step_cat(dt: float) -> void:
	var r := 1.0 if (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) else 0.0
	var l := 1.0 if (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) else 0.0
	var mv := (r - l) if active_idx == 1 else 0.0

	if absf(mv) > 0.1 and cat_loaf:
		cat_loaf = false
		cat.set_loaf(false)
		_update_ui()

	cvx = mv * CAT_SPEED - (sin(world_angle) * 5.0 if not cat_loaf else 0.0)

	c_coyote = 0.12 if c_ground else maxf(c_coyote - dt, 0.0)
	c_jump_buf = maxf(c_jump_buf - dt, 0.0)
	if c_jump_buf > 0.0 and c_coyote > 0.0:
		cvy = CAT_JUMP; c_ground = false; c_coyote = 0.0; c_jump_buf = 0.0
		sfx.play_jump()
		cat.trigger_jump_stretch()
		_spawn_fx(Vector3(cx, cy + 0.1, 0.4), Color("#ffe0b2"), 4)

	cvy -= GRAVITY * dt
	var nx := cx + cvx * dt
	var ny := cy + cvy * dt

	if nx > 10.5 - CAT_HALF_W and cy < 2.05 and cx <= 10.5 - CAT_HALF_W:
		nx = 10.5 - CAT_HALF_W

	var floor_y := _get_floor_y(nx, cy, false)
	cx = nx
	if ny <= floor_y and cvy <= 0.0 and floor_y > -50.0:
		if not c_ground and cvy < -4.0:
			cat.trigger_land_squash()
			_spawn_fx(Vector3(cx, floor_y + 0.1, 0.4), Color("#ffe0b2"), 4)
		cy = floor_y; cvy = 0.0; c_ground = true
	else:
		cy = ny; c_ground = false

	if cx < -11.6 or cy < -6.5:
		cx = -5.2; cy = 1.5; cvx = 0.0; cvy = 0.0
		consequences += 1; _update_ui()
		sfx.play_meow()
		cat.say("MROW!", 1.3)


func _get_floor_y(x: float, cur_y: float, is_girl: bool) -> float:
	if x >= -11.5 and x <= 1.5:
		if is_girl and not ice_in_chasm and absf(x - ice_x) < ICE_HALF_W + 0.15 and cur_y >= 1.0:
			return 1.3
		return 0.0
	if x > 1.5 and x < 6.5:
		return 0.0 if obsidian_ready else -2.2
	if x >= 6.5 and x <= 7.6:
		return 0.0
	if x > 6.45 and x < 10.55:
		var ramp_y := 1.15 + (x - 8.5) * tan(ramp_angle) + 0.12
		if cur_y >= ramp_y - 0.85:
			return ramp_y
	if x >= 10.5 and x <= 14.8:
		return 2.4
	return -99.0


func _step_ramp_and_door(dt: float) -> void:
	var cat_on_pad := cx >= 6.5 and cx <= 7.8 and cy >= 0.0 and cy <= 1.5
	var cat_weight := 5.0 if (cat_on_pad and cat_loaf) else (0.5 if cat_on_pad else 0.0)
	var girl_on_pad := gx >= 6.5 and gx <= 7.8 and gy >= 0.0 and gy <= 1.5
	var total_left_w := cat_weight + (2.0 if girl_on_pad else 0.0)

	if not ramp_locked and absf(gx - 11.0) < 0.9 and absf(gy - 2.4) < 0.4:
		ramp_locked = true
		lock_switch_mesh.position.y = 2.41
		sfx.play_pebble()
		_host_audio("interact")
		girl.trigger_happy(); girl.say("RAMP LOCKED!", 1.5)
		_show_status("Ramp locked! Bring the Cat up to charm the Shy Door!", 2.5)

	var target_ramp_angle := 0.56 if (ramp_locked or total_left_w >= 4.0) else -0.35
	ramp_angle = lerpf(ramp_angle, target_ramp_angle, 1.0 - exp(-6.0 * dt))
	ramp_pivot.rotation.z = ramp_angle

	if not door_charmed and gy >= 2.1 and gx > 10.8 and absf(gx - door_x) < 1.8:
		if door_scared_cd <= 0.0:
			door_scared_cd = 1.1
			consequences += 1; _update_ui()
			sfx.play_jump()
			_host_audio("fail")
			puzzle_failed.emit("shy_door_scared")
			girl.trigger_surprised(); girl.say("HEY STOP!", 1.3)
			_show_status("SHY DOOR IS SCARED OF HUMANS! Send the Cat!", 2.4)
		door_x = 14.1 if door_x < 13.3 else 11.4

	door_sp.position.x = lerpf(door_sp.position.x, door_x, 1.0 - exp(-9.0 * dt))

	var ax := gx if active_idx == 0 else cx
	var ay := gy if active_idx == 0 else cy
	lbl_context.position = Vector3(ax - gx, ay - gy + (2.4 if active_idx == 0 else 1.8), 0.2)
	if not pebble_nudged and absf(ax - pebble_x) < 1.5 and ay < 1.2:
		lbl_context.text = "[E / Click] Tap Tiny Pebble"
	elif active_idx == 0:
		if not gate_open and absf(gx - (-8.4)) < 1.8:
			lbl_context.text = "[E / Click] Break Gate"
		elif absf(gx - (-6.2)) < 1.7:
			lbl_context.text = "[E / Click] Tilt Gong"
		elif not ice_in_chasm and absf(gx - ice_x) <= ICE_HALF_W + GIRL_HALF_W + 0.35:
			lbl_context.text = "Grabbing Ice" if grabbing_ice else "Push / Hold [E] Grab"
		else:
			lbl_context.text = ""
	else:
		if absf(cx - door_x) < 2.2 and cy > 2.0 and not door_charmed:
			lbl_context.text = "[E / Click] Purr at Door"
		elif cx >= 6.5 and cx <= 7.8 and not cat_loaf:
			lbl_context.text = "[E / Click] LOAF (5kg)!"
		else:
			lbl_context.text = ""

	if door_charmed and absf(gx - door_sp.position.x) < 1.2 and gy >= 2.1 and absf(cx - door_sp.position.x) < 1.8 and cy >= 2.1:
		won = true
		sfx.play_win()
		_host_audio("win")
		girl.trigger_happy(); cat.trigger_happy()
		girl.say("ONE TINY PEBBLE...", 4.0)
		cat.say("...SAVED US! ♥", 4.0)
		_spawn_fx(Vector3(door_sp.position.x, 3.8, 0.3), Color("#ffe566"), 28)
		_show_status("SMALL BEGINNINGS -> FLAT EARTH CONQUERED!\nConsequences Triggered: %d   •   [R] Replay" % consequences, 99.0)
		puzzle_completed.emit(consequences)


func _update_fx(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for p: Dictionary in fx_particles:
		p["life"] = float(p["life"]) - dt
		var m: MeshInstance3D = p["node"]
		if float(p["life"]) > 0.0:
			p["vy"] = float(p["vy"]) - 12.0 * dt
			m.position.x += float(p["vx"]) * dt
			m.position.y += float(p["vy"]) * dt
			var pm: StandardMaterial3D = p["mat"]
			pm.albedo_color.a = clampf(float(p["life"]) / 0.5, 0.0, 1.0)
			keep.append(p)
		else:
			m.queue_free()
	fx_particles = keep


func _update_camera(dt: float) -> void:
	var target_pos: Vector3
	var target_look: Vector3
	if cam_wide or won:
		target_pos = Vector3(1.6, 7.2, 18.2)
		target_look = Vector3(1.6, 0.6, -0.3)
	else:
		var ax := gx if active_idx == 0 else cx
		var ay := gy if active_idx == 0 else cy
		target_pos = Vector3(ax * 0.85, maxf(ay * 0.65, -0.2) + 4.3, 8.6)
		target_look = Vector3(ax * 0.85, maxf(ay * 0.65, -0.2) + 0.9, -0.5)
	cam.position = cam.position.lerp(target_pos, 1.0 - exp(-5.5 * dt))
	cam_look = cam_look.lerp(target_look, 1.0 - exp(-6.5 * dt))
	cam.look_at(cam_look, Vector3.UP)
