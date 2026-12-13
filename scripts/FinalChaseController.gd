extends Node
class_name FinalChaseController

const CHASE_TIME: float = 35.0
const ESCAPE_DOOR: String = "kitchen_back" # "front" (Living Room) or "kitchen_back" (Kitchen exit lock)
const CHASE_PLAYER_SPEED_SCALE: float = 0.78 # ~90 px/s -> ~14.5-15.5s optimal run
const COUNTERPART_SPEED_RATIO: float = 0.88
const ASSIST_SLOW_BONUS: float = 0.05 # After 3 fails, counterpart slows 5%
const TIMEOUT_SPEED_RATIO: float = 1.30
const CATCH_DISTANCE_PX: float = 14.0
const STAIRS_TRANSITION_SEC: float = 0.45
const UNLOCK_DURATION_SEC: float = 0.60

# Deterministic route waypoints (used by Debug Key N & counterpart cross-room pursuit)
const BEDROOM_ROUTE: Array[Vector2] = [
	Vector2(276.0, 188.0),
	Vector2(284.0, 298.0),
	Vector2(204.0, 304.0),
	Vector2(148.0, 286.0), # Hop over low book/stool stack
	Vector2(66.0, 286.0),
	Vector2(58.0, 208.0),
	Vector2(76.0, 162.0),  # Bedroom door
]
const LIVING_ROUTE_FRONT: Array[Vector2] = [
	Vector2(76.0, 174.0),  # Stairs arrival
	Vector2(118.0, 264.0),
	Vector2(198.0, 260.0), # Hop over fallen chair
	Vector2(274.0, 194.0),
	Vector2(360.0, 194.0), # Triggers sliding crate
	Vector2(406.0, 290.0),
	Vector2(506.0, 250.0), # Hop over low table
	Vector2(552.0, 210.0),
	Vector2(574.0, 272.0),
	Vector2(566.0, 326.0), # Front Door
]
const LIVING_ROUTE_KITCHEN: Array[Vector2] = [
	Vector2(76.0, 174.0),
	Vector2(118.0, 264.0),
	Vector2(198.0, 260.0),
	Vector2(274.0, 194.0),
	Vector2(360.0, 194.0),
	Vector2(406.0, 290.0),
	Vector2(506.0, 250.0),
	Vector2(586.0, 162.0), # Kitchen Door
]
const KITCHEN_ROUTE_BACK: Array[Vector2] = [
	Vector2(74.0, 174.0),
	Vector2(180.0, 264.0),
	Vector2(296.0, 264.0),
	Vector2(382.0, 224.0),
	Vector2(474.0, 224.0),
	Vector2(576.0, 152.0), # Locked Kitchen Back Door
]

enum State {
	IDLE = 0,
	APPEAR_BEAT = 1,
	RUNNING = 2,
	UNLOCKING = 3,
	FAIL_SEQ = 4,
	ESCAPE_SEQ = 5,
	ENDING_SILENCE = 6,
	ENDING_SEQ = 7,
	THANKS_SCREEN = 8,
}

var _state: int = State.IDLE
var _time_left: float = CHASE_TIME
var _unlock_timer: float = 0.0
var _appear_t: float = 0.0
var _appear_stage: int = 0
var _fail_t: float = 0.0
var _fail_ready_for_retry: bool = false
var _ending_t: float = 0.0
var _ending_stage: int = 0
var _knock_dip_timer: float = 0.0
var _passed_room_sfx_done: bool = false
var _flicker_caption_shown: bool = false
var _stairs_transitioning: bool = false
var _debug_show_route: bool = false

# Checkpoint
var _checkpoint: Dictionary = {}

# Counterpart world state (tracks seamlessly across rooms without teleporting)
var _cp_room: String = "bedroom"
var _cp_pos: Vector2 = Vector2(396.0, 198.0)
var _cp_node: CounterpartChaser = null
var _shadow_drawer: Node2D = null
var _breadcrumbs: Dictionary = {} # room_id -> Array[Vector2]

# Door & obstacle states
var bedroom_door_open: bool = false
var _sliding_triggered: bool = false
var _base_shake_amp: float = 0.0
var _smoothed_closeness: float = 0.0
var _whisper_cd: float = 3.2
var _heartbeat_cd: float = 0.0
var _heartbeat_sec_last: int = -1
var _caption_timer: float = 0.0
var _pause_open: bool = false
var _rng := RandomNumberGenerator.new()

# CanvasLayer Overlays (strictly NOT part of RoomWorld)
var _fx_layer: CanvasLayer
var _fx_shader_rect: ColorRect
var _fx_shader_mat: ShaderMaterial
var _flash_rect: ColorRect
var _debris_ctrl: Control
var _debris_list: Array[Dictionary] = []

var _hud_layer: CanvasLayer
var _timer_panel: PanelContainer
var _timer_lbl: Label
var _timer_bar_fill: ColorRect
var _timer_bar_bg: ColorRect
var _safety_panel: PanelContainer
var _safety_check: CheckBox
var _safety_hide_t: float = 0.0
var _caption_panel: PanelContainer
var _caption_lbl: Label
var _route_overlay: Control

var _modal_layer: CanvasLayer
var _black_rect: ColorRect
var _fail_lbl: Label
var _retry_btn: Button
var _retry_hint_lbl: Label
var _ending_lbl: Label
var _ending_sub_lbl: Label
var _ending_spot_ctrl: Control
var _ending_dlg_panel: PanelContainer
var _ending_dlg_lbl: Label
var _ending_cp_tex: Texture2D
var _ending_bulb_energy: float = 0.0
var _ending_voice_tick_cd: float = 0.0
var _thanks_box: VBoxContainer

var _pause_layer: CanvasLayer
var _pause_reduce_cb: CheckBox


static func get_or_create(tree: SceneTree) -> FinalChaseController:
	if tree == null or tree.root == null:
		return null
	var existing := tree.root.get_node_or_null("FinalChaseController") as FinalChaseController
	if existing != null:
		return existing
	var ctrl := FinalChaseController.new()
	ctrl.name = "FinalChaseController"
	tree.root.call_deferred("add_child", ctrl)
	return ctrl


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_layers()
	var gs := _gs()
	if gs != null and not gs.chase_ready.is_connected(_on_chase_ready):
		gs.chase_ready.connect(_on_chase_ready)


func _gs() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/GameState")
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null("GameState") if ml != null and ml.root != null else null


func _am() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/AudioManager")
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null("AudioManager") if ml != null and ml.root != null else null


func _flk() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/FlickerManager")
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null("FlickerManager") if ml != null and ml.root != null else null


func _get_active_room() -> Node:
	var tree := get_tree()
	return tree.current_scene if tree != null else null


func is_chase_active() -> bool:
	return _state in [State.APPEAR_BEAT, State.RUNNING, State.UNLOCKING]


func is_blocking_sequence() -> bool:
	return _state in [State.FAIL_SEQ, State.ESCAPE_SEQ, State.ENDING_SILENCE, State.ENDING_SEQ, State.THANKS_SCREEN]


func _build_layers() -> void:
	# Layer 28: Vignette + Chromatic Aberration + Scanline + Falling Debris
	_fx_layer = CanvasLayer.new()
	_fx_layer.name = "ChaseFXLayer"
	_fx_layer.layer = 28
	_fx_layer.visible = false
	add_child(_fx_layer)

	_fx_shader_rect = ColorRect.new()
	_fx_shader_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_shader_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_shader_mat = _build_atmosphere_shader()
	_fx_shader_rect.material = _fx_shader_mat
	_fx_layer.add_child(_fx_shader_rect)

	_debris_ctrl = Control.new()
	_debris_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_debris_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debris_ctrl.draw.connect(_draw_debris)
	_fx_layer.add_child(_debris_ctrl)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(0.85, 0.08, 0.10, 0.0)
	_fx_layer.add_child(_flash_rect)

	# Layer 34: Timer Bar + Captions + Safety Toggle + Debug N Path
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "ChaseHUDLayer"
	_hud_layer.layer = 34
	_hud_layer.visible = false
	add_child(_hud_layer)

	_route_overlay = Control.new()
	_route_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_route_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_route_overlay.draw.connect(_draw_debug_route)
	_hud_layer.add_child(_route_overlay)

	_timer_panel = PanelContainer.new()
	_timer_panel.position = Vector2(180.0, 6.0)
	_timer_panel.size = Vector2(280.0, 30.0)
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.08, 0.04, 0.06, 0.84)
	tsb.border_color = Color(0.85, 0.25, 0.22, 0.90)
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(4)
	tsb.content_margin_left = 8
	tsb.content_margin_right = 8
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 4
	_timer_panel.add_theme_stylebox_override("panel", tsb)
	_hud_layer.add_child(_timer_panel)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 3)
	_timer_panel.add_child(tvb)

	_timer_lbl = Label.new()
	_timer_lbl.text = "ESCAPE! — %d seconds remaining" % int(CHASE_TIME)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.add_theme_font_size_override("font_size", 9)
	_timer_lbl.add_theme_color_override("font_color", Color("#ffbe78"))
	tvb.add_child(_timer_lbl)

	_timer_bar_bg = ColorRect.new()
	_timer_bar_bg.custom_minimum_size = Vector2(260.0, 6.0)
	_timer_bar_bg.color = Color(0.18, 0.08, 0.10, 0.92)
	tvb.add_child(_timer_bar_bg)

	_timer_bar_fill = ColorRect.new()
	_timer_bar_fill.position = Vector2(1.0, 1.0)
	_timer_bar_fill.size = Vector2(258.0, 4.0)
	_timer_bar_fill.color = Color("#f28c28")
	_timer_bar_bg.add_child(_timer_bar_fill)

	_safety_panel = PanelContainer.new()
	_safety_panel.position = Vector2(10.0, 64.0)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.08, 0.06, 0.10, 0.82)
	ssb.border_color = Color(0.55, 0.45, 0.48, 0.8)
	ssb.set_border_width_all(1)
	ssb.set_corner_radius_all(4)
	ssb.content_margin_left = 6
	ssb.content_margin_right = 6
	ssb.content_margin_top = 2
	ssb.content_margin_bottom = 2
	_safety_panel.add_theme_stylebox_override("panel", ssb)
	_hud_layer.add_child(_safety_panel)

	_safety_check = CheckBox.new()
	_safety_check.text = "Reduce shake and flicker"
	_safety_check.add_theme_font_size_override("font_size", 8)
	_safety_check.focus_mode = Control.FOCUS_NONE
	_safety_check.toggled.connect(_on_safety_toggled)
	_safety_panel.add_child(_safety_check)

	_caption_panel = PanelContainer.new()
	_caption_panel.position = Vector2(180.0, 42.0)
	_caption_panel.size = Vector2(280.0, 22.0)
	_caption_panel.visible = false
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.02, 0.04, 0.82)
	csb.border_color = Color(0.75, 0.22, 0.24, 0.85)
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(4)
	csb.set_content_margin_all(4)
	_caption_panel.add_theme_stylebox_override("panel", csb)
	_hud_layer.add_child(_caption_panel)

	_caption_lbl = Label.new()
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.add_theme_font_size_override("font_size", 9)
	_caption_lbl.add_theme_color_override("font_color", Color("#ffd6d6"))
	_caption_panel.add_child(_caption_lbl)

	# Layer 44: Fail / Ending / Thanks Screen
	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "ChaseModalLayer"
	_modal_layer.layer = 44
	_modal_layer.visible = false
	add_child(_modal_layer)

	_black_rect = ColorRect.new()
	_black_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_modal_layer.add_child(_black_rect)

	_ending_cp_tex = Player._load_tex("res://assets/characters/counterpart.png")
	_ending_spot_ctrl = Control.new()
	_ending_spot_ctrl.name = "EndingSingleLightSpot"
	_ending_spot_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_spot_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ending_spot_ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ending_spot_ctrl.visible = false
	_ending_spot_ctrl.draw.connect(_draw_ending_single_light_spot)
	_modal_layer.add_child(_ending_spot_ctrl)

	_fail_lbl = Label.new()
	_fail_lbl.text = "SHE FOUND YOU."
	_fail_lbl.position = Vector2(120.0, 130.0)
	_fail_lbl.size = Vector2(400.0, 42.0)
	_fail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fail_lbl.add_theme_font_size_override("font_size", 22)
	_fail_lbl.add_theme_color_override("font_color", Color("#e83838"))
	_fail_lbl.visible = false
	_modal_layer.add_child(_fail_lbl)

	_retry_btn = Button.new()
	_retry_btn.text = "Try again"
	_retry_btn.position = Vector2(264.0, 198.0)
	_retry_btn.size = Vector2(112.0, 28.0)
	_retry_btn.focus_mode = Control.FOCUS_NONE
	_retry_btn.visible = false
	_retry_btn.pressed.connect(retry_from_checkpoint)
	_modal_layer.add_child(_retry_btn)

	_retry_hint_lbl = Label.new()
	_retry_hint_lbl.text = "Press any key or click Try again"
	_retry_hint_lbl.position = Vector2(160.0, 232.0)
	_retry_hint_lbl.size = Vector2(320.0, 18.0)
	_retry_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_retry_hint_lbl.add_theme_font_size_override("font_size", 8)
	_retry_hint_lbl.add_theme_color_override("font_color", Color(0.85, 0.72, 0.72, 0.8))
	_retry_hint_lbl.visible = false
	_modal_layer.add_child(_retry_hint_lbl)

	_ending_lbl = Label.new()
	_ending_lbl.text = "THIS IS NOT OVER."
	_ending_lbl.position = Vector2(110.0, 74.0)
	_ending_lbl.size = Vector2(420.0, 42.0)
	_ending_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_lbl.add_theme_font_size_override("font_size", 22)
	_ending_lbl.add_theme_color_override("font_color", Color("#f5d6d6"))
	_ending_lbl.visible = false
	_modal_layer.add_child(_ending_lbl)

	_ending_sub_lbl = Label.new()
	_ending_sub_lbl.text = ""
	_ending_sub_lbl.position = Vector2(120.0, 224.0)
	_ending_sub_lbl.size = Vector2(400.0, 22.0)
	_ending_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_sub_lbl.add_theme_font_size_override("font_size", 10)
	_ending_sub_lbl.add_theme_color_override("font_color", Color("#dcb8b8"))
	_ending_sub_lbl.visible = false
	_modal_layer.add_child(_ending_sub_lbl)

	_ending_dlg_panel = PanelContainer.new()
	_ending_dlg_panel.position = Vector2(110.0, 258.0)
	_ending_dlg_panel.size = Vector2(420.0, 66.0)
	_ending_dlg_panel.visible = false
	var edsb := StyleBoxFlat.new()
	edsb.bg_color = Color(0.03, 0.01, 0.02, 0.94)
	edsb.border_color = Color(0.75, 0.14, 0.18, 0.92)
	edsb.set_border_width_all(2)
	edsb.set_corner_radius_all(6)
	edsb.set_content_margin_all(10)
	_ending_dlg_panel.add_theme_stylebox_override("panel", edsb)
	_modal_layer.add_child(_ending_dlg_panel)

	var edvb := VBoxContainer.new()
	edvb.add_theme_constant_override("separation", 4)
	_ending_dlg_panel.add_child(edvb)

	var edspk := Label.new()
	edspk.text = "Counterpart"
	edspk.add_theme_font_size_override("font_size", 9)
	edspk.add_theme_color_override("font_color", Color("#ff4d58"))
	edvb.add_child(edspk)

	_ending_dlg_lbl = Label.new()
	_ending_dlg_lbl.text = ""
	_ending_dlg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_dlg_lbl.add_theme_font_size_override("font_size", 11)
	_ending_dlg_lbl.add_theme_color_override("font_color", Color("#f2d8d8"))
	edvb.add_child(_ending_dlg_lbl)

	_thanks_box = VBoxContainer.new()
	_thanks_box.position = Vector2(160.0, 128.0)
	_thanks_box.size = Vector2(320.0, 110.0)
	_thanks_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_thanks_box.add_theme_constant_override("separation", 12)
	_thanks_box.visible = false
	_modal_layer.add_child(_thanks_box)

	var th_lbl := Label.new()
	th_lbl.text = "Thanks for playing"
	th_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th_lbl.add_theme_font_size_override("font_size", 18)
	th_lbl.add_theme_color_override("font_color", Color("#f2e4cc"))
	_thanks_box.add_child(th_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "The Butterfly Effect"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 10)
	sub_lbl.add_theme_color_override("font_color", Color("#bda892"))
	_thanks_box.add_child(sub_lbl)

	var play_again := Button.new()
	play_again.text = "Play again"
	play_again.custom_minimum_size = Vector2(120.0, 28.0)
	play_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_again.focus_mode = Control.FOCUS_NONE
	play_again.pressed.connect(_on_play_again_pressed)
	_thanks_box.add_child(play_again)

	# Layer 48: Pause Menu (Esc)
	_pause_layer = CanvasLayer.new()
	_pause_layer.name = "ChasePauseLayer"
	_pause_layer.layer = 48
	_pause_layer.visible = false
	add_child(_pause_layer)

	var pdim := ColorRect.new()
	pdim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pdim.color = Color(0.02, 0.02, 0.04, 0.72)
	_pause_layer.add_child(pdim)

	var ppanel := PanelContainer.new()
	ppanel.position = Vector2(190.0, 96.0)
	ppanel.size = Vector2(260.0, 168.0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("#16131c")
	psb.border_color = Color("#8c7355")
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	psb.set_content_margin_all(12)
	ppanel.add_theme_stylebox_override("panel", psb)
	_pause_layer.add_child(ppanel)

	var pvb := VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 8)
	ppanel.add_child(pvb)

	var ptitle := Label.new()
	ptitle.text = "Paused"
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_font_size_override("font_size", 14)
	ptitle.add_theme_color_override("font_color", Color("#f2d9a0"))
	pvb.add_child(ptitle)

	_pause_reduce_cb = CheckBox.new()
	_pause_reduce_cb.text = "Reduce shake and flicker"
	_pause_reduce_cb.add_theme_font_size_override("font_size", 10)
	_pause_reduce_cb.focus_mode = Control.FOCUS_NONE
	_pause_reduce_cb.toggled.connect(_on_safety_toggled)
	pvb.add_child(_pause_reduce_cb)

	var res_btn := Button.new()
	res_btn.text = "Resume"
	res_btn.focus_mode = Control.FOCUS_NONE
	res_btn.pressed.connect(func() -> void: set_pause_menu(false))
	pvb.add_child(res_btn)


func _build_atmosphere_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float closeness : hint_range(0.0, 1.0) = 0.0;
uniform float red_strength : hint_range(0.0, 1.0) = 0.0;
uniform float reduced : hint_range(0.0, 1.0) = 0.0;
uniform float time_val = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float shift = (1.0 - reduced) * (0.0008 + 0.0042 * closeness);
	float jx = (1.0 - reduced) * closeness * 0.0014 * sin(floor(uv.y * 180.0) * 1.7 + time_val * 26.0);
	vec2 uvr = clamp(uv + vec2(shift + jx, 0.0), vec2(0.0), vec2(1.0));
	vec2 uvb = clamp(uv - vec2(shift - jx, 0.0), vec2(0.0), vec2(1.0));

	float r = texture(screen_tex, uvr).r;
	float g = texture(screen_tex, uv + vec2(jx, 0.0)).g;
	float b = texture(screen_tex, uvb).b;
	vec3 col = vec3(r, g, b);

	float scan = sin(uv.y * 360.0 * 3.14159);
	float scan_amt = (1.0 - reduced) * (0.03 + 0.11 * closeness);
	col *= 1.0 - scan_amt * (0.5 + 0.5 * scan);

	float d = distance(uv, vec2(0.5, 0.5));
	float pulse = 0.85 + 0.15 * sin(time_val * (3.5 + 5.0 * closeness));
	float vig_inner = mix(0.64, 0.24, closeness);
	float vig_outer = mix(1.02, 0.82, closeness);
	float vig = smoothstep(vig_inner, vig_outer, d) * mix(0.08, 0.82, closeness) * red_strength * pulse;
	col = mix(col, vec3(0.58, 0.03, 0.05), clamp(vig, 0.0, 0.82));

	COLOR = vec4(col, red_strength > 0.01 ? 1.0 : 0.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _on_safety_toggled(enabled: bool) -> void:
	var gs := _gs()
	if gs != null and gs.has_method("set_reduce_shake_and_flicker"):
		gs.call("set_reduce_shake_and_flicker", enabled)
	if _safety_check != null and _safety_check.button_pressed != enabled:
		_safety_check.set_pressed_no_signal(enabled)
	if _pause_reduce_cb != null and _pause_reduce_cb.button_pressed != enabled:
		_pause_reduce_cb.set_pressed_no_signal(enabled)


func set_pause_menu(show_menu: bool) -> void:
	_pause_open = show_menu
	if _pause_layer != null:
		_pause_layer.visible = show_menu
	var gs := _gs()
	var red_on := gs != null and bool(gs.get("reduce_shake_and_flicker"))
	if _pause_reduce_cb != null:
		_pause_reduce_cb.set_pressed_no_signal(red_on)
	var tree := get_tree()
	if tree != null:
		tree.paused = show_menu


func trigger_debug_b_chase() -> void:
	_prepare_debug_chase_state("bedroom", "chase_debug_b")


func trigger_debug_l_last_escape() -> void:
	_prepare_debug_chase_state("kitchen", "chase_debug_last_escape")


func force_reset_for_stage_skip() -> void:
	var flk := _flk()
	if flk != null and flk.has_method("stop_flicker"):
		flk.call("stop_flicker", 0.0)
	_reset_all_overlays()
	_state = State.IDLE
	_time_left = CHASE_TIME
	_unlock_timer = 0.0
	_stairs_transitioning = false
	_debris_list.clear()
	_breadcrumbs.clear()


func _prepare_debug_chase_state(target_room: String, tag: String) -> void:
	var gs := _gs()
	if gs == null:
		return
	var flk := _flk()
	if flk != null and flk.has_method("stop_flicker"):
		flk.call("stop_flicker", 0.0)
	_reset_all_overlays()
	_state = State.IDLE

	gs.lamp_puzzle_solved = true
	gs.sink_fixed = true
	gs.sink_puzzle_solved = true
	gs.sink_leak_active = false
	gs.wet_note_found = true
	gs.board_solved = true
	gs.dreamcatcher_collected = true
	gs.cloth_pulled = true
	gs.code_paper_found = true
	gs.suitcase_unlocked = true
	gs.tassel_collected = true
	gs.dreamcatcher_restored = true
	gs.dreamcatcher_hung = true
	gs.drawer_opened = true
	gs.golden_key_collected = true
	gs.hide_seek_done = true
	gs.hide_seek_active = false
	gs.chase_done = false
	gs.game_complete = false
	gs.chase_active = false
	gs.set_story_step(11)
	gs.add_item("golden_key")
	gs.set_held_item("golden_key")
	gs.change_room(target_room, tag)


func _on_chase_ready() -> void:
	var gs := _gs()
	if gs == null or bool(gs.chase_done) or bool(gs.chase_active):
		return
	call_deferred("_begin_chase_from_ready")


func _begin_chase_from_ready() -> void:
	var gs := _gs()
	if gs == null or bool(gs.chase_done) or _state != State.IDLE:
		return
	var room := _get_active_room()
	if room == null:
		return

	# Ensure drawer/other modals close cleanly
	if room.has_method("_close_open_panels_for_cutscene"):
		room.call("_close_open_panels_for_cutscene")
	room.set("_modal_open", false)

	var p := room.get("player") as Node2D
	var start_pos := Vector2(276.0, 188.0)
	if p != null:
		start_pos = p.global_position

	# Save ChaseCheckpoint
	_checkpoint = {
		"room_id": String(room.get("room_id")),
		"player_pos": start_pos,
		"story_step": int(gs.story_step),
		"inventory": gs.inventory.duplicate(),
		"held_item": String(gs.held_item),
	}

	_start_chase_run_state(room, start_pos, true)


func _start_chase_run_state(room: Node, player_pos: Vector2, with_appear_beat: bool) -> void:
	var gs := _gs()
	if gs == null:
		return
	gs.chase_active = true
	gs.set_objective("ESCAPE! Get to the front door!" if ESCAPE_DOOR == "front" else "ESCAPE! Reach the locked kitchen door!")
	_time_left = CHASE_TIME
	_unlock_timer = 0.0
	_smoothed_closeness = 0.05
	_passed_room_sfx_done = false
	_flicker_caption_shown = false
	_stairs_transitioning = false
	bedroom_door_open = false
	_sliding_triggered = false
	_heartbeat_sec_last = -1
	_whisper_cd = 2.6
	_debris_list.clear()

	# Spawn counterpart 120 px behind player (toward empty showcase/floor shadow)
	_cp_room = String(room.get("room_id"))
	var rear_x := clampf(player_pos.x + 120.0, 36.0, 604.0)
	if absf(rear_x - player_pos.x) < 88.0:
		rear_x = clampf(player_pos.x - 120.0, 36.0, 604.0)
	_cp_pos = Vector2(rear_x, clampf(player_pos.y + 8.0, 158.0, 326.0))
	_breadcrumbs.clear()
	_breadcrumbs[_cp_room] = [_cp_pos, player_pos]

	var p := room.get("player") as Player
	if p != null:
		p.global_position = player_pos
		p.movement_speed_scale = CHASE_PLAYER_SPEED_SCALE
		p.movement_locked = false
		p.set_emotion(Player.Emotion.FEARED)

	_fx_layer.visible = true
	_hud_layer.visible = true
	_safety_panel.visible = true
	_safety_hide_t = 6.0
	var red_on := bool(gs.get("reduce_shake_and_flicker"))
	_safety_check.set_pressed_no_signal(red_on)
	_pause_reduce_cb.set_pressed_no_signal(red_on)

	_attach_chase_to_current_room(room)
	if room.has_method("refresh_objective_layout"):
		room.call_deferred("refresh_objective_layout")
	var flk := _flk()
	if flk != null and flk.has_method("start_flicker"):
		flk.call("start_flicker", "red_emergency")

	var am := _am()
	if am != null:
		if am.has_method("start_chase_music"):
			am.call("start_chase_music", 0.5)
		if am.has_method("PlayNamedLoopSFX"):
			am.call("PlayNamedLoopSFX", "light_buzz", "world", -10.0, 1.0)
			am.call("PlayNamedLoopSFX", "house_rumble", "story", -8.0, 1.0)

	if with_appear_beat:
		_state = State.APPEAR_BEAT
		_appear_t = 0.0
		_appear_stage = 0
		if flk != null and flk.has_method("trigger_brief_blackout"):
			flk.call("trigger_brief_blackout", 0.15)
		if _cp_node != null:
			_cp_node.play_emerge_animation()
	else:
		_state = State.RUNNING


func on_room_entered(room: Node) -> void:
	var gs := _gs()
	if gs == null or room == null:
		return
	if String(gs.spawn_tag) == "chase_debug_b" and String(room.get("room_id")) == "bedroom":
		gs.spawn_tag = ""
		var pl := room.get("player") as Node2D
		if pl != null:
			pl.global_position = Vector2(276.0, 188.0)
		if room.get("cat") != null:
			(room.get("cat") as Node2D).global_position = Vector2(246.0, 200.0)
		call_deferred("_trigger_chase_signal_after_enter")
		return
	if String(gs.spawn_tag) == "chase_debug_last_escape" and String(room.get("room_id")) == "kitchen":
		gs.spawn_tag = ""
		var start_k := Vector2(544.0, 158.0)
		if room.get("cat") != null:
			(room.get("cat") as Node2D).global_position = Vector2(512.0, 168.0)
		_checkpoint = {
			"room_id": "kitchen",
			"player_pos": start_k,
			"story_step": int(gs.story_step),
			"inventory": gs.inventory.duplicate(),
			"held_item": String(gs.held_item),
		}
		_start_chase_run_state(room, start_k, false)
		_cp_pos = Vector2(220.0, 194.0)
		_breadcrumbs["kitchen"] = [Vector2(382.0, 224.0), Vector2(474.0, 224.0), Vector2(544.0, 158.0)]
		if _cp_node != null and is_instance_valid(_cp_node):
			_cp_node.global_position = _cp_pos
		gs.set_objective("ESCAPE! Unlock the kitchen door with the Golden Key!")
		return
	if String(gs.spawn_tag) == "chase_retry" and String(room.get("room_id")) == String(_checkpoint.get("room_id", "bedroom")):
		gs.spawn_tag = ""
		var start_p: Vector2 = _checkpoint.get("player_pos", Vector2(276.0, 188.0))
		_start_chase_run_state(room, start_p, false)
		return
	if is_chase_active():
		var rid := String(room.get("room_id"))
		if rid == "living":
			var flk := _flk()
			if flk != null and flk.has_method("mark_room_passed"):
				flk.call("mark_room_passed", "bedroom")
		elif rid == "kitchen":
			var flk2 := _flk()
			if flk2 != null and flk2.has_method("mark_room_passed"):
				flk2.call("mark_room_passed", "living")
			if gs != null and ESCAPE_DOOR == "kitchen_back":
				gs.set_objective("ESCAPE! Unlock the kitchen door with the Golden Key!")
		_attach_chase_to_current_room(room)
		if room.has_method("refresh_objective_layout"):
			room.call_deferred("refresh_objective_layout")
		var p := room.get("player") as Player
		if p != null:
			p.movement_speed_scale = CHASE_PLAYER_SPEED_SCALE
			p.set_emotion(Player.Emotion.FEARED)
			if not _breadcrumbs.has(rid):
				_breadcrumbs[rid] = [p.global_position]


func _trigger_chase_signal_after_enter() -> void:
	var gs := _gs()
	if gs != null:
		gs.chase_ready.emit()


func _attach_chase_to_current_room(room: Node) -> void:
	if room == null:
		return
	if room.has_method("setup_chase_room_props"):
		room.call("setup_chase_room_props")
	var rw := room.get("room_world") as Node2D
	if rw == null:
		return

	# Ensure player obstacle bump callback connects
	var p := room.get("player") as Player
	if p != null and not p.obstacle_bumped.is_connected(_on_player_obstacle_bumped):
		p.obstacle_bumped.connect(_on_player_obstacle_bumped)

	# Stretched furniture shadow layer under props
	if rw.get_node_or_null("CounterpartLongShadows") == null:
		_shadow_drawer = Node2D.new()
		_shadow_drawer.name = "CounterpartLongShadows"
		_shadow_drawer.z_as_relative = false
		_shadow_drawer.z_index = 4
		_shadow_drawer.draw.connect(_draw_counterpart_long_shadows)
		rw.add_child(_shadow_drawer)
	else:
		_shadow_drawer = rw.get_node_or_null("CounterpartLongShadows") as Node2D

	var rid := String(room.get("room_id"))
	if _cp_room == rid:
		_spawn_counterpart_node(room)


func _spawn_counterpart_node(room: Node) -> void:
	var rw := room.get("room_world") as Node2D
	if rw == null:
		return
	if _cp_node != null and is_instance_valid(_cp_node):
		_cp_node.queue_free()
	_cp_node = CounterpartChaser.new()
	_cp_node.name = "CounterpartChaser"
	_cp_node.global_position = _cp_pos
	rw.add_child(_cp_node)
	if room.has_method("register_sort_entity"):
		room.call("register_sort_entity", _cp_node)


func _on_player_obstacle_bumped() -> void:
	if not is_chase_active():
		return
	var room := _get_active_room()
	if room != null and room.has_method("trigger_camera_shake"):
		room.call("trigger_camera_shake", 0.30, _cap_shake(6.0))


func trigger_impact_shake(amp: float = 6.0, dur: float = 0.30) -> void:
	var room := _get_active_room()
	if room != null and room.has_method("trigger_camera_shake"):
		room.call("trigger_camera_shake", dur, _cap_shake(amp))


func _cap_shake(amp: float) -> float:
	var gs := _gs()
	if gs != null and bool(gs.get("reduce_shake_and_flicker")):
		return minf(1.0, amp)
	return amp


func _show_caption(txt: String, dur: float = 2.0) -> void:
	if _caption_panel == null or _caption_lbl == null:
		return
	_caption_lbl.text = txt
	_caption_panel.visible = true
	_caption_timer = dur


func _trigger_red_flash(alpha: float = 0.34, dur: float = 0.18) -> void:
	var flk := _flk()
	if flk != null and flk.has_method("can_trigger_flash") and not bool(flk.call("can_trigger_flash")):
		return
	var gs := _gs()
	if gs != null and bool(gs.get("reduce_shake_and_flicker")):
		alpha *= 0.45
	_flash_rect.color = Color(0.86, 0.06, 0.08, clampf(alpha, 0.0, 0.55))
	var tw := create_tween()
	tw.tween_property(_flash_rect, "color:a", 0.0, dur).set_trans(Tween.TRANS_SINE)


func open_bedroom_door_chase(room: Node) -> void:
	if bedroom_door_open or not is_chase_active():
		return
	bedroom_door_open = true
	var am := _am()
	if am != null and am.has_method("PlayNamedSFX"):
		am.call("PlayNamedSFX", "door_open", "world")
	trigger_impact_shake(6.0, 0.30)
	if room != null and room.has_method("animate_chase_bedroom_door"):
		room.call("animate_chase_bedroom_door")
	# Counterpart gains slightly on door animation (0.3s small boost)
	_advance_counterpart_along_trail(0.28, 1.35)


func enter_stairs_to_living(room: Node) -> void:
	if _stairs_transitioning or not is_chase_active():
		return
	_stairs_transitioning = true
	var am := _am()
	if am != null and am.has_method("PlayNamedSFX"):
		am.call("PlayNamedSFX", "door_open", "world")
	var p := room.get("player") as Player if room != null else null
	if p != null:
		p.movement_locked = true
		p.velocity = Vector2.ZERO
		var tw := create_tween()
		tw.tween_property(p, "modulate:a", 0.35, STAIRS_TRANSITION_SEC * 0.5)
	var gs := _gs()
	get_tree().create_timer(STAIRS_TRANSITION_SEC).timeout.connect(func() -> void:
		_stairs_transitioning = false
		if not is_chase_active():
			return
		if gs != null:
			gs.change_room("living", "from_bedroom")
	)


func begin_escape_door_unlock(room: Node) -> void:
	var gs := _gs()
	if gs == null or not is_chase_active() or _state == State.UNLOCKING:
		return
	if not bool(gs.has_item("golden_key")):
		gs.say("Girl", "Locked!")
		trigger_impact_shake(4.0, 0.20)
		return
	_state = State.UNLOCKING
	_unlock_timer = UNLOCK_DURATION_SEC
	if room != null:
		var plbl := room.get("_prompt_label") as Control
		if plbl != null:
			plbl.visible = false
	var p := room.get("player") as Player if room != null else null
	if p != null:
		p.movement_locked = true
		p.velocity = Vector2.ZERO
	var flk := _flk()
	if flk != null and flk.has_method("lock_steady_for_unlock"):
		flk.call("lock_steady_for_unlock", UNLOCK_DURATION_SEC)
	var am := _am()
	if am != null and am.has_method("PlayNamedSFX"):
		am.call("PlayNamedSFX", "key_unlock", "world")
	if room != null and room.has_method("play_front_door_unlock_anim"):
		room.call("play_front_door_unlock_anim", UNLOCK_DURATION_SEC)
	trigger_impact_shake(6.0, 0.30)


func toggle_debug_route_overlay() -> void:
	_debug_show_route = not _debug_show_route
	if _route_overlay != null:
		_route_overlay.visible = _debug_show_route
		_route_overlay.queue_redraw()
	if _debug_show_route:
		var est := compute_route_time_estimate()
		_show_caption("Shortest Route: ~%.1f s / %.0f s limit" % [est, CHASE_TIME], 3.2)


func compute_route_time_estimate() -> float:
	var speed := Player.MOVE_SPEED * CHASE_PLAYER_SPEED_SCALE
	var bed_dist := _polyline_len(BEDROOM_ROUTE)
	var living_route := LIVING_ROUTE_FRONT if ESCAPE_DOOR == "front" else LIVING_ROUTE_KITCHEN
	var liv_dist := _polyline_len(living_route)
	var extra_dist := _polyline_len(KITCHEN_ROUTE_BACK) if ESCAPE_DOOR == "kitchen_back" else 0.0
	var move_time := (bed_dist + liv_dist + extra_dist) / speed
	var door_overhead := 0.30 + STAIRS_TRANSITION_SEC
	return move_time + door_overhead


func _polyline_len(pts: Array[Vector2]) -> float:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	return total


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _caption_timer > 0.0:
		_caption_timer -= dt
		if _caption_timer <= 0.0 and _caption_panel != null:
			_caption_panel.visible = false

	if _pause_open:
		return

	match _state:
		State.APPEAR_BEAT:
			_process_appear_beat(dt)
		State.RUNNING:
			_process_running(dt)
		State.UNLOCKING:
			_process_unlocking(dt)
		State.FAIL_SEQ:
			_process_fail(dt)
		State.ESCAPE_SEQ:
			pass
		State.ENDING_SILENCE:
			_process_ending_silence(dt)
		State.ENDING_SEQ:
			_process_ending(dt)

	if _debris_ctrl != null and _fx_layer != null and _fx_layer.visible and _state in [State.APPEAR_BEAT, State.RUNNING, State.UNLOCKING]:
		_update_debris(dt)
	if _route_overlay != null and _route_overlay.visible and _debug_show_route:
		_route_overlay.queue_redraw()


func _process_appear_beat(dt: float) -> void:
	_appear_t += dt
	var room := _get_active_room()
	if _appear_stage == 0 and _appear_t >= 0.15:
		_appear_stage = 1
		_trigger_red_flash(0.36, 0.22)
		var am := _am()
		if am != null and am.has_method("PlayNamedSFX"):
			am.call("PlayNamedSFX", "evil_laugh", "story")
		_show_caption("[A distorted laugh echoes through the house]", 2.4)
		_state = State.RUNNING
	_update_visual_atmosphere(dt, room, 0.3)


func _process_running(dt: float) -> void:
	var gs := _gs()
	var room := _get_active_room()
	if gs == null or room == null:
		return

	_time_left = maxf(0.0, _time_left - dt)
	var time_ratio := 1.0 - (_time_left / CHASE_TIME)

	var am := _am()
	if am != null and am.has_method("SetChaseMusicUrgency"):
		am.call("SetChaseMusicUrgency", time_ratio)

	# Passed room event once in Living Room
	if not _passed_room_sfx_done and String(room.get("room_id")) == "living" and _time_left < CHASE_TIME - 1.5:
		_passed_room_sfx_done = true
		if am != null and am.has_method("PlayNamedSFX"):
			am.call("PlayNamedSFX", "door_open", "world", -2.0)
			am.call("PlayNamedSFX", "clang", "story", -4.0)
		trigger_impact_shake(4.0, 0.28)
		_show_caption("[A door slams behind you upstairs]", 2.0)

	if not _flicker_caption_shown and _time_left < CHASE_TIME - 2.6:
		_flicker_caption_shown = true
		_show_caption("[Lights flickering]", 2.0)

	# Record player path breadcrumb in current room
	var p := room.get("player") as Player
	var rid := String(room.get("room_id"))
	if p != null:
		if not _breadcrumbs.has(rid):
			_breadcrumbs[rid] = [p.global_position]
		var arr: Array = _breadcrumbs[rid]
		if arr.is_empty() or (arr[-1] as Vector2).distance_to(p.global_position) >= 6.0:
			arr.append(p.global_position)
		# Trigger sliding object in LivingRoom when passing nearby
		if rid == "living" and not _sliding_triggered and p.global_position.x >= 300.0 and room.has_method("trigger_chase_sliding_prop"):
			_sliding_triggered = true
			room.call("trigger_chase_sliding_prop")
			trigger_impact_shake(6.0, 0.30)

	# Advance Counterpart along path continuously (88% speed, 5% slower after 3rd fail, 130% on timeout)
	var speed_mult := 1.0
	if _time_left <= 0.0:
		speed_mult = TIMEOUT_SPEED_RATIO / COUNTERPART_SPEED_RATIO
	_advance_counterpart_along_trail(dt, speed_mult)

	# Compute closeness (ultra-faint red when far/fast, deep red only as Counterpart gets close)
	var dist := 999.0
	if _cp_room == rid and p != null:
		dist = _cp_pos.distance_to(p.global_position)
	elif _cp_room == "bedroom" and rid == "living":
		dist = _cp_pos.distance_to(Vector2(76.0, 162.0)) + (p.global_position.distance_to(Vector2(76.0, 174.0)) if p != null else 100.0)
	elif _cp_room == "living" and rid == "kitchen":
		dist = _cp_pos.distance_to(Vector2(586.0, 162.0)) + (p.global_position.distance_to(Vector2(74.0, 174.0)) if p != null else 100.0)
	var target_closeness := 1.0 - clampf(dist / 175.0, 0.0, 1.0)
	_smoothed_closeness = lerpf(_smoothed_closeness, target_closeness, minf(1.0, dt * 5.0))
	var closeness := _smoothed_closeness

	# Catch check
	if _cp_room == rid and p != null and dist < CATCH_DISTANCE_PX:
		_trigger_fail(room)
		return

	# Continuous shake + sound urgency + captions
	_base_shake_amp = lerpf(1.4, 4.8, closeness)
	if room.get("_shake_timer") != null and float(room.get("_shake_timer")) <= 0.0 and room.get("cam") != null:
		var capped := _cap_shake(_base_shake_amp)
		var cam_node := room.get("cam") as Camera2D
		var t_ms := Time.get_ticks_msec() * 0.055
		cam_node.offset = Vector2(roundf(sin(t_ms * 1.9) * capped), roundf(cos(t_ms * 2.4) * capped))

	if am != null:
		if am.has_method("SetChaseMusicUrgency"):
			var time_urgency := clampf(1.0 - (_time_left / CHASE_TIME), 0.0, 1.0)
			am.call("SetChaseMusicUrgency", maxf(closeness, time_urgency * 0.85))
		if am.has_method("SetNamedLoopSFXParams"):
			am.call("SetNamedLoopSFXParams", "light_buzz", lerpf(-12.0, -3.0, closeness), 1.0)
			am.call("SetNamedLoopSFXParams", "house_rumble", lerpf(-10.0, -2.0, closeness), 1.0)
		if (_time_left < 8.0 or closeness > 0.55) and am.has_method("PlayNamedLoopSFX"):
			am.call("PlayNamedLoopSFX", "breath_heavy", "story", lerpf(-8.0, -2.0, closeness), 1.0)
		_heartbeat_cd = maxf(0.0, _heartbeat_cd - dt)
		var danger := maxf(closeness, clampf((18.0 - _time_left) / 18.0, 0.0, 1.0))
		if (closeness > 0.38 or _time_left < 18.0) and _heartbeat_cd <= 0.0:
			_heartbeat_cd = lerpf(0.95, 0.42, danger)
			if am.has_method("PlayNamedSFX"):
				am.call("PlayNamedSFX", "heartbeat", "story", lerpf(-5.0, 0.5, danger), lerpf(1.0, 1.18, danger))

	_whisper_cd -= dt
	if _whisper_cd <= 0.0:
		_whisper_cd = _rng.randf_range(3.2, 5.4)
		if am != null and am.has_method("PlaySpatialNamedSFX") and p != null:
			var pan := clampf((_cp_pos.x - p.global_position.x) / 220.0, -1.0, 1.0)
			am.call("PlaySpatialNamedSFX", "whispers", pan, lerpf(-6.0, 0.0, closeness))
		if randf() < 0.5:
			_show_caption("[Footsteps approaching rapidly]" if randf() < 0.5 else "[A whisper behind you]", 1.9)

	_update_timer_ui(dt)
	_update_visual_atmosphere(dt, room, closeness)


func _advance_counterpart_along_trail(dt: float, speed_mult: float) -> void:
	var gs := _gs()
	var fails := int(gs.get("chase_fail_count")) if gs != null else 0
	var ratio := COUNTERPART_SPEED_RATIO - (ASSIST_SLOW_BONUS if fails >= 3 else 0.0)
	var base_speed := Player.MOVE_SPEED * CHASE_PLAYER_SPEED_SCALE * ratio * speed_mult
	var step := base_speed * dt

	var room := _get_active_room()
	var rid_active := String(room.get("room_id")) if room != null else _cp_room

	# Traverse breadcrumbs inside _cp_room
	if not _breadcrumbs.has(_cp_room):
		_breadcrumbs[_cp_room] = []
	var arr: Array = _breadcrumbs[_cp_room]
	var move_dir := Vector2.ZERO

	while step > 0.0 and not arr.is_empty():
		var target_pt: Vector2 = arr[0]
		var diff := target_pt - _cp_pos
		var d := diff.length()
		if d <= step + 1.0:
			_cp_pos = target_pt
			if d > 0.01:
				move_dir = diff / d
			step -= d
			arr.pop_front()
		else:
			move_dir = diff / d
			_cp_pos += move_dir * step
			step = 0.0

	# Cross doorways cleanly along player's path (bedroom -> living -> kitchen)
	if arr.is_empty() and _cp_room != rid_active:
		if _cp_room == "bedroom" and rid_active in ["living", "kitchen"]:
			_cp_room = "living"
			_cp_pos = Vector2(76.0, 174.0)
			if rid_active == "living":
				_spawn_counterpart_node(room)
				_trigger_red_flash(0.28, 0.16)
				trigger_impact_shake(4.0, 0.25)
				_show_caption("[Footsteps approaching rapidly]", 1.8)
		elif _cp_room == "living" and rid_active == "kitchen":
			_cp_room = "kitchen"
			_cp_pos = Vector2(74.0, 174.0)
			_spawn_counterpart_node(room)
			_trigger_red_flash(0.28, 0.16)
			trigger_impact_shake(4.0, 0.25)
			_show_caption("[Footsteps crashing into the kitchen!]", 1.8)

	if _cp_node != null and is_instance_valid(_cp_node) and _cp_room == rid_active:
		_cp_node.global_position = _cp_pos
		_cp_node.set_motion(move_dir * base_speed, dt)
		var flk := _flk()
		var in_blk := flk != null and bool(flk.get("is_blackout"))
		var red_mode := gs != null and bool(gs.get("reduce_shake_and_flicker"))
		_cp_node.update_visual_fx(dt, in_blk, 0.85, red_mode, _smoothed_closeness)
		if move_dir.length_squared() > 0.01:
			var am := _am()
			if am != null and randf() < dt * 3.6 and am.has_method("PlayNamedSFX"):
				am.call("PlayNamedSFX", "counterpart_footsteps", "footsteps")


func _update_visual_atmosphere(dt: float, room: Node, closeness: float) -> void:
	var flk := _flk()
	var gs := _gs()
	var reduced := gs != null and bool(gs.get("reduce_shake_and_flicker"))
	var red_curve := pow(closeness, 1.55)
	if flk != null and flk.has_method("set_counterpart_context"):
		var rid := String(room.get("room_id")) if room != null else ""
		flk.call("set_counterpart_context", _cp_room, _cp_pos, rid, closeness)
	if _fx_shader_mat != null:
		_fx_shader_mat.set_shader_parameter("closeness", red_curve)
		_fx_shader_mat.set_shader_parameter("red_strength", lerpf(0.06, 1.0, red_curve))
		_fx_shader_mat.set_shader_parameter("reduced", 1.0 if reduced else 0.0)
		_fx_shader_mat.set_shader_parameter("time_val", Time.get_ticks_msec() * 0.001)
	if _shadow_drawer != null and is_instance_valid(_shadow_drawer):
		_shadow_drawer.queue_redraw()
	if _safety_hide_t > 0.0:
		_safety_hide_t -= dt
		if _safety_hide_t <= 0.0 and _safety_panel != null:
			_safety_panel.visible = false


func _update_timer_ui(dt: float) -> void:
	if _timer_lbl == null or _timer_bar_fill == null:
		return
	var secs := int(ceilf(_time_left))
	_timer_lbl.text = "ESCAPE! — %d seconds remaining" % secs
	var pct := clampf(_time_left / CHASE_TIME, 0.0, 1.0)
	_timer_bar_fill.size.x = 258.0 * pct
	_timer_bar_fill.color = Color("#f28c28").lerp(Color("#d61c22"), 1.0 - pct)

	var gs := _gs()
	var reduced := gs != null and bool(gs.get("reduce_shake_and_flicker"))
	if reduced:
		_timer_panel.modulate.a = 1.0
		_timer_panel.position = Vector2(180.0, 6.0)
	elif _time_left < 5.0:
		var f := 0.60 + 0.40 * absf(sin(Time.get_ticks_msec() * 0.028))
		_timer_panel.modulate.a = f
		_timer_panel.position = Vector2(180.0 + _rng.randi_range(-1, 1), 6.0 + _rng.randi_range(-1, 1))
	elif _time_left < 10.0:
		var f2 := 0.60 + 0.40 * absf(sin(Time.get_ticks_msec() * 0.015))
		_timer_panel.modulate.a = f2
		_timer_panel.position = Vector2(180.0, 6.0)
	else:
		_timer_panel.modulate.a = 1.0
		_timer_panel.position = Vector2(180.0, 6.0)


func _process_unlocking(dt: float) -> void:
	# Timer strictly PAUSES during the 0.6s front-door unlock animation
	_unlock_timer -= dt
	var room := _get_active_room()
	# Slight counterpart creep during unlock
	_advance_counterpart_along_trail(dt, 0.65)
	_update_visual_atmosphere(dt, room, 0.72)
	if _unlock_timer <= 0.0:
		_begin_escape_sequence(room)


func _trigger_fail(room: Node) -> void:
	_state = State.FAIL_SEQ
	_fail_t = 0.0
	_fail_ready_for_retry = false
	var gs := _gs()
	if gs != null:
		gs.chase_active = false
		gs.chase_fail_count = int(gs.get("chase_fail_count")) + 1

	if room != null:
		var p := room.get("player") as Player
		if p != null:
			p.movement_locked = true
			p.velocity = Vector2.ZERO
		if room.has_method("trigger_camera_shake"):
			room.call("trigger_camera_shake", 0.45, _cap_shake(10.0))

	var flk := _flk()
	if flk != null and flk.has_method("stop_flicker"):
		flk.call("stop_flicker", 0.0)

	var am := _am()
	if am != null:
		if am.has_method("stop_all_audio_for_ending"):
			am.call("stop_all_audio_for_ending")
		if am.has_method("PlayNamedSFX"):
			am.call("PlayNamedSFX", "caught_sting", "story")

	_trigger_red_flash(0.55, 0.20)
	_hud_layer.visible = false
	_fx_layer.visible = false
	_modal_layer.visible = true
	_black_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_fail_lbl.visible = true
	_retry_btn.visible = false
	_retry_hint_lbl.visible = false
	_ending_lbl.visible = false
	_thanks_box.visible = false


func _process_fail(dt: float) -> void:
	_fail_t += dt
	# Flicker & 1 px glitch on "SHE FOUND YOU."
	_fail_lbl.position = Vector2(120.0 + _rng.randi_range(-1, 1), 130.0 + _rng.randi_range(-1, 1))
	_fail_lbl.modulate.a = 0.65 + 0.35 * absf(sin(_fail_t * 24.0))
	if not _fail_ready_for_retry and _fail_t >= 1.5:
		_fail_ready_for_retry = true
		_retry_btn.visible = true
		_retry_hint_lbl.visible = true


func retry_from_checkpoint() -> void:
	if _state != State.FAIL_SEQ or _checkpoint.is_empty():
		return
	var gs := _gs()
	var flk := _flk()
	if flk != null and flk.has_method("stop_flicker"):
		flk.call("stop_flicker", 0.0)
	_reset_all_overlays()
	_state = State.IDLE
	if gs != null:
		gs.chase_active = false
		gs.change_room(String(_checkpoint.get("room_id", "bedroom")), "chase_retry")


func _begin_escape_sequence(room: Node) -> void:
	_state = State.ESCAPE_SEQ
	var gs := _gs()
	if gs != null:
		gs.chase_active = false
		gs.chase_done = true
		gs.game_complete = true
		gs.remove_item("golden_key")
		gs.set_story_step(13)
	if room != null:
		var rhud := room.get("_hud_layer") as CanvasLayer
		if rhud != null:
			rhud.visible = false
		var rplbl := room.get("_prompt_label") as Control
		if rplbl != null:
			rplbl.visible = false

	var flk := _flk()
	if flk != null and flk.has_method("stop_flicker"):
		flk.call("stop_flicker", 0.3)

	if room != null and room.has_method("play_escape_door_light_and_shake"):
		room.call("play_escape_door_light_and_shake")
	trigger_impact_shake(8.0, 0.42)

	var p := room.get("player") as Player if room != null else null
	var cat_node := room.get("cat") as Node2D if room != null else null
	var exit_pos := Vector2(566.0, 326.0) if ESCAPE_DOOR == "front" else Vector2(576.0, 148.0)

	if _cp_node != null and is_instance_valid(_cp_node):
		var reach_dir := exit_pos - _cp_node.global_position
		_cp_node.play_escape_dissolve(reach_dir)

	if p != null:
		p.movement_locked = true
		var ptw := create_tween().set_parallel(true)
		ptw.tween_property(p, "global_position", exit_pos + Vector2(0.0, 12.0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ptw.tween_property(p, "modulate:a", 0.0, 0.55).set_delay(0.15)
	if cat_node != null:
		cat_node.set_process(false)
		var ctw := create_tween().set_parallel(true)
		ctw.tween_property(cat_node, "global_position", exit_pos + Vector2(8.0, 14.0), 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ctw.tween_property(cat_node, "modulate:a", 0.0, 0.50).set_delay(0.15)

	_hud_layer.visible = false
	_modal_layer.visible = true
	_black_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fail_lbl.visible = false
	_retry_btn.visible = false
	_retry_hint_lbl.visible = false
	_ending_lbl.visible = false
	_ending_sub_lbl.visible = false
	if _ending_spot_ctrl != null:
		_ending_spot_ctrl.visible = false
	if _ending_dlg_panel != null:
		_ending_dlg_panel.visible = false
	_thanks_box.visible = false

	var fade_tw := create_tween()
	fade_tw.tween_interval(0.55)
	fade_tw.tween_property(_black_rect, "color:a", 1.0, 0.40)
	fade_tw.tween_callback(_start_ending_silence)


func _start_ending_silence() -> void:
	_fx_layer.visible = false
	var am := _am()
	if am != null and am.has_method("stop_all_audio_for_ending"):
		am.call("stop_all_audio_for_ending")
	var flk := _flk()
	if flk != null and flk.has_method("stop_flicker"):
		flk.call("stop_flicker", 0.0)
	_state = State.ENDING_SILENCE
	_ending_t = 0.0


func _process_ending_silence(dt: float) -> void:
	_ending_t += dt
	if _ending_t >= 3.0:
		_state = State.ENDING_SEQ
		_ending_t = 0.0
		_ending_stage = 0
		_knock_dip_timer = 0.0
		_ending_bulb_energy = 0.0
		_ending_voice_tick_cd = 0.0
		if _ending_spot_ctrl != null:
			_ending_spot_ctrl.visible = true
			_ending_spot_ctrl.queue_redraw()
		if _ending_dlg_panel != null:
			_ending_dlg_panel.visible = false
			_ending_dlg_lbl.text = ""
		_ending_lbl.visible = true
		_ending_lbl.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_ending_lbl, "modulate:a", 1.0, 1.0)


func _process_ending(dt: float) -> void:
	_ending_t += dt
	if _knock_dip_timer > 0.0:
		_knock_dip_timer -= dt

	# Single flickering light overhead in total darkness (sputters unpredictably, dips hard on knocks)
	var sputter := 0.58 + 0.42 * sin(_ending_t * 17.0) * cos(_ending_t * 29.0)
	if fmod(_ending_t, 1.7) < 0.09:
		sputter *= 0.25
	if _knock_dip_timer > 0.0:
		sputter = 0.16
	_ending_bulb_energy = clampf(sputter * clampf(_ending_t / 0.8, 0.0, 1.0), 0.12, 1.0)
	if _ending_spot_ctrl != null and _ending_spot_ctrl.visible:
		_ending_spot_ctrl.queue_redraw()

	# Slow irregular flicker on "THIS IS NOT OVER."
	if _ending_t >= 1.0:
		var a := 0.70 + 0.30 * absf(sin(_ending_t * 3.1))
		if _knock_dip_timer > 0.0:
			a = 0.40
		_ending_lbl.modulate.a = a
		if fmod(_ending_t, 2.4) < 0.08:
			_ending_lbl.position = Vector2(110.0 + _rng.randi_range(-1, 1), 74.0 + _rng.randi_range(-1, 1))
		elif _knock_dip_timer <= 0.0:
			_ending_lbl.position = Vector2(110.0, 74.0)

	var am := _am()
	if _ending_stage == 0 and _ending_t >= 1.3:
		_ending_stage = 1
		if am != null:
			if am.has_method("PlayCreepyVoiceEffect"):
				am.call("PlayCreepyVoiceEffect", 0.72, -3.0)
			elif am.has_method("PlayNamedSFX"):
				am.call("PlayNamedSFX", "ending_whisper", "voice")
		if _ending_dlg_panel != null:
			_ending_dlg_panel.visible = true
			_ending_dlg_lbl.text = ""
	elif _ending_stage == 1:
		var full_line := "It's not over..."
		var chars := clampi(int(floor((_ending_t - 1.3) * 10.0)), 0, full_line.length())
		if _ending_dlg_lbl != null:
			var next_sub := full_line.substr(0, chars)
			if next_sub != _ending_dlg_lbl.text:
				_ending_dlg_lbl.text = next_sub
				if am != null and chars < full_line.length() and _ending_voice_tick_cd <= 0.0:
					_ending_voice_tick_cd = 0.16
					if am.has_method("PlayNamedSFX"):
						am.call("PlayNamedSFX", "tick", "ui", -14.0, 0.52)
			_ending_voice_tick_cd = maxf(0.0, _ending_voice_tick_cd - dt)
		if _ending_t >= 3.8:
			_ending_stage = 2
			if _ending_dlg_panel != null:
				_ending_dlg_panel.visible = false
			if am != null and am.has_method("PlayNamedSFXFadeOut"):
				am.call("PlayNamedSFXFadeOut", "evil_laugh", "story", 1.2, -4.0)
	elif _ending_stage == 2 and _ending_t >= 5.0:
		_ending_stage = 3
		_trigger_ending_knock("knock_1", "[KNOCK.]")
	elif _ending_stage == 3 and _ending_t >= 6.0:
		_ending_stage = 4
		_trigger_ending_knock("knock_2", "[KNOCK. KNOCK.]")
	elif _ending_stage == 4 and _ending_t >= 7.0:
		_ending_stage = 5
		_trigger_ending_knock("knock_3", "[KNOCK. KNOCK. KNOCK.]")
	elif _ending_stage == 5 and _ending_t >= 8.4:
		_ending_stage = 6
		_ending_lbl.visible = false
		_ending_sub_lbl.visible = false
		if _ending_spot_ctrl != null:
			_ending_spot_ctrl.visible = false
	elif _ending_stage == 6 and _ending_t >= 9.3:
		_state = State.THANKS_SCREEN
		_thanks_box.visible = true


func _draw_ending_single_light_spot() -> void:
	if _ending_spot_ctrl == null:
		return
	var e := _ending_bulb_energy
	var bulb := Vector2(320.0, 22.0)
	# Overhead cord & single bare flickering bulb
	_ending_spot_ctrl.draw_line(Vector2(320.0, 0.0), bulb, Color(0.24, 0.22, 0.26, 0.9), 1.5)
	_ending_spot_ctrl.draw_circle(bulb, 12.0, Color(0.95, 0.78, 0.55, 0.12 * e))
	_ending_spot_ctrl.draw_circle(bulb, 3.0, Color(1.0, 0.90, 0.72, 0.45 + 0.55 * e))
	# Flickering spotlight cone onto the dark floor
	var cone := PackedVector2Array([
		Vector2(314.0, 26.0),
		Vector2(326.0, 26.0),
		Vector2(416.0, 242.0),
		Vector2(224.0, 242.0),
	])
	_ending_spot_ctrl.draw_colored_polygon(cone, Color(0.88, 0.74, 0.62, 0.14 * e))
	_ending_spot_ctrl.draw_circle(Vector2(320.0, 226.0), 58.0, Color(0.82, 0.68, 0.56, 0.16 * e))

	# Counterpart standing under the single flickering bulb in the dark
	if _ending_cp_tex != null:
		var cp_sz := Vector2(31.0, 80.0) * 1.12
		var cp_rect := Rect2(Vector2(320.0 - cp_sz.x * 0.5, 228.0 - cp_sz.y), cp_sz)
		_ending_spot_ctrl.draw_texture_rect(_ending_cp_tex, cp_rect, false, Color(0.32 + 0.55 * e, 0.26 + 0.35 * e, 0.32 + 0.38 * e, 0.35 + 0.60 * e))
		# Glowing red eyes stay visible even when bulb sputters near dark
		_ending_spot_ctrl.draw_circle(Vector2(315.0, 166.0), 3.2, Color(1.0, 0.12, 0.18, 0.35))
		_ending_spot_ctrl.draw_circle(Vector2(325.0, 166.0), 3.2, Color(1.0, 0.12, 0.18, 0.35))
		_ending_spot_ctrl.draw_rect(Rect2(314.0, 165.0, 2.0, 2.0), Color(1.0, 0.22, 0.26, 0.96))
		_ending_spot_ctrl.draw_rect(Rect2(324.0, 165.0, 2.0, 2.0), Color(1.0, 0.22, 0.26, 0.96))


func _trigger_ending_knock(slot: String, caption_txt: String) -> void:
	_knock_dip_timer = 0.10
	_ending_sub_lbl.visible = true
	_ending_sub_lbl.text = caption_txt
	var am := _am()
	if am != null and am.has_method("PlayNamedSFX"):
		am.call("PlayNamedSFX", slot, "world")
	_ending_lbl.position = Vector2(110.0 + float(_rng.randi_range(-2, 2)), 74.0 + float(_rng.randi_range(-2, 2)))
	trigger_impact_shake(2.0, 0.14)


func _on_play_again_pressed() -> void:
	_reset_all_overlays()
	_state = State.IDLE
	var gs := _gs()
	if gs != null and gs.has_method("reset_all_for_replay"):
		gs.call("reset_all_for_replay")
	var main_sc := String(ProjectSettings.get_setting("application/run/main_scene", "res://scenes/Attic.tscn"))
	get_tree().change_scene_to_file(main_sc)


func _reset_all_overlays() -> void:
	_pause_open = false
	var tree := get_tree() if is_inside_tree() else (Engine.get_main_loop() as SceneTree)
	if tree != null:
		tree.paused = false
	if _pause_layer != null:
		_pause_layer.visible = false
	if _fx_layer != null:
		_fx_layer.visible = false
	if _hud_layer != null:
		_hud_layer.visible = false
	if _modal_layer != null:
		_modal_layer.visible = false
	if _caption_panel != null:
		_caption_panel.visible = false
	_cp_node = null
	_shadow_drawer = null


func _unhandled_input(event: InputEvent) -> void:
	if _state == State.FAIL_SEQ and _fail_ready_for_retry:
		if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
			retry_from_checkpoint()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_ESCAPE and is_chase_active():
			set_pause_menu(not _pause_open)
			get_viewport().set_input_as_handled()
			return
		if kev.keycode == KEY_N and is_chase_active():
			toggle_debug_route_overlay()
			get_viewport().set_input_as_handled()
			return


func _draw_counterpart_long_shadows() -> void:
	if _shadow_drawer == null or not is_chase_active():
		return
	var room := _get_active_room()
	if room == null or _cp_room != String(room.get("room_id")):
		return
	var rw := room.get("room_world") as Node2D
	if rw == null:
		return
	var cp_local := rw.to_local(_cp_pos)
	var flk := _flk()
	var dip := flk != null and bool(flk.get("is_blackout"))
	var stretch := 1.45 if dip else 1.0
	var jitter := Vector2(sin(Time.get_ticks_msec() * 0.04) * 2.5, 0.0) if dip else Vector2.ZERO

	for node in rw.get_children():
		if not (node is Node2D):
			continue
		var n2 := node as Node2D
		if not (n2.name.begins_with("Prop_") or n2.is_in_group("chase_obstacle")):
			continue
		var to_obj := n2.position - cp_local
		var d := to_obj.length()
		if d < 12.0 or d > 280.0:
			continue
		var dir := to_obj / d
		var len_px := clampf((280.0 - d) * 0.22 * stretch, 14.0, 56.0)
		var perp := Vector2(-dir.y, dir.x) * 14.0
		var end_pt := n2.position + dir * len_px + jitter
		var poly := PackedVector2Array([
			n2.position - perp,
			n2.position + perp,
			end_pt + perp * 0.65,
			end_pt - perp * 0.65,
		])
		_shadow_drawer.draw_colored_polygon(poly, Color(0.03, 0.01, 0.02, 0.42 if not dip else 0.56))


func _draw_debug_route() -> void:
	if _route_overlay == null or not _debug_show_route or not is_chase_active():
		return
	var room := _get_active_room()
	if room == null:
		return
	var rid := String(room.get("room_id"))
	var pts: Array[Vector2] = []
	if rid == "bedroom":
		pts = BEDROOM_ROUTE
	elif rid == "living":
		pts = LIVING_ROUTE_FRONT if ESCAPE_DOOR == "front" else LIVING_ROUTE_KITCHEN
	elif rid == "kitchen":
		pts = KITCHEN_ROUTE_BACK
	if pts.size() < 2:
		return
	for i in range(pts.size() - 1):
		_route_overlay.draw_line(pts[i], pts[i + 1], Color(0.30, 0.95, 0.55, 0.85), 2.0)
	for pt in pts:
		_route_overlay.draw_circle(pt, 3.5, Color("#aaff88"))
	var font := ThemeDB.fallback_font
	if font != null:
		var est := compute_route_time_estimate()
		_route_overlay.draw_string(font, Vector2(180.0, 74.0), "Shortest Path: ~%.1fs (%.1fs Chase)" % [est, CHASE_TIME], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#aaff99"))


func _update_debris(dt: float) -> void:
	var gs := _gs()
	var reduced := gs != null and bool(gs.get("reduce_shake_and_flicker"))
	if _debris_list.size() < (6 if reduced else 22) and randf() < dt * (4.0 if reduced else 18.0):
		_debris_list.append({
			"pos": Vector2(_rng.randf_range(16.0, 624.0), -6.0),
			"vy": _rng.randf_range(42.0, 96.0),
			"vx": _rng.randf_range(-10.0, 10.0),
			"sz": _rng.randf_range(1.2, 2.6),
			"life": 3.5,
		})
	for i in range(_debris_list.size() - 1, -1, -1):
		var d := _debris_list[i]
		d["life"] = float(d["life"]) - dt
		d["pos"] = (d["pos"] as Vector2) + Vector2(float(d["vx"]), float(d["vy"])) * dt
		if float(d["life"]) <= 0.0 or (d["pos"] as Vector2).y > 364.0:
			_debris_list.remove_at(i)
	if _debris_ctrl != null:
		_debris_ctrl.queue_redraw()


func _draw_debris() -> void:
	if _debris_ctrl == null:
		return
	for d in _debris_list:
		var p: Vector2 = d["pos"]
		var s := float(d["sz"])
		_debris_ctrl.draw_rect(Rect2(p.x, p.y, s, s), Color(0.86, 0.72, 0.68, 0.55))
