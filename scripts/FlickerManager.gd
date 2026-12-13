extends Node

## Manages emergency flickering across nodes in the "flickerable" group,
## restoring every element's exact base energy, modulate, color, and position on stop.

const GROUP_NAME := "flickerable"
const FAINT_RED_MODULATE := Color(0.96, 0.90, 0.90, 1.0)
const RED_EMERGENCY_MODULATE := Color(0.56, 0.24, 0.26, 1.0)
const REDUCED_EMERGENCY_MODULATE := Color(0.78, 0.60, 0.60, 1.0)
const MAX_FLASHES_PER_SEC: int = 3

var active: bool = false
var mode: String = ""
var is_blackout: bool = false
var unlock_steady_timer: float = 0.0

var _elapsed: float = 0.0
var _red_blend: float = 0.0
var _blackout_cooldown: float = 3.2
var _blackout_timer: float = 0.0
var _counterpart_world_pos: Vector2 = Vector2(-9999.0, -9999.0)
var _counterpart_room: String = ""
var _current_room_id: String = ""
var _closeness: float = 0.0
var _passed_rooms: Dictionary = {}
var _passed_elapsed: Dictionary = {}
var _flash_times: Array[float] = []
var _reduced_toggle_timer: float = 0.0
var _reduced_step_on: bool = true
var _fade_out_active: bool = false
var _fade_out_duration: float = 0.0
var _fade_out_timer: float = 0.0

var _node_states: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func register_flickerable(node: Node, opts: Dictionary = {}) -> void:
	if node == null or not is_instance_valid(node):
		return
	if not node.is_in_group(GROUP_NAME):
		node.add_to_group(GROUP_NAME)
	if not node.has_meta("_flk_base_saved"):
		node.set_meta("_flk_base_saved", true)
		if node is Light2D:
			node.set_meta("_flk_base_energy", (node as Light2D).energy)
			node.set_meta("_flk_base_color", (node as Light2D).color)
		elif node is CanvasModulate:
			node.set_meta("_flk_base_color", (node as CanvasModulate).color)
		if node is CanvasItem:
			node.set_meta("_flk_base_modulate", (node as CanvasItem).modulate)
		if node is Node2D:
			node.set_meta("_flk_base_pos", (node as Node2D).position)
	for k in opts.keys():
		node.set_meta("_flk_opt_" + String(k), opts[k])


func start_flicker(flicker_mode: String = "red_emergency") -> void:
	mode = flicker_mode
	active = true
	is_blackout = false
	_elapsed = 0.0
	_red_blend = 0.0
	_blackout_cooldown = _rng.randf_range(3.0, 4.0)
	_blackout_timer = 0.0
	_unlock_clear_unlock_steady()
	_passed_rooms.clear()
	_passed_elapsed.clear()
	_flash_times.clear()
	_node_states.clear()
	_fade_out_active = false
	_reduced_toggle_timer = 0.5
	_reduced_step_on = true

	var tree := get_tree()
	if tree != null:
		for node in tree.get_nodes_in_group(GROUP_NAME):
			register_flickerable(node)


func _unlock_clear_unlock_steady() -> void:
	unlock_steady_timer = 0.0


func mark_room_passed(room_id_str: String) -> void:
	if room_id_str.is_empty():
		return
	_passed_rooms[room_id_str] = true
	if not _passed_elapsed.has(room_id_str):
		_passed_elapsed[room_id_str] = 0.0


func set_counterpart_context(room_id_str: String, world_pos: Vector2, current_room_str: String, closeness: float = 0.0) -> void:
	_counterpart_room = room_id_str
	_counterpart_world_pos = world_pos
	_current_room_id = current_room_str
	_closeness = clampf(closeness, 0.0, 1.0)


func trigger_brief_blackout(duration: float = 0.15) -> void:
	if _is_reduced_mode() or not active:
		return
	is_blackout = true
	_blackout_timer = maxf(_blackout_timer, duration)


func lock_steady_for_unlock(duration: float = 0.6) -> void:
	if not active:
		return
	# One hard dip first (unless reduced), then steady warm-red readability for unlock
	if not _is_reduced_mode():
		is_blackout = true
		_blackout_timer = 0.08
	unlock_steady_timer = duration


func can_trigger_flash() -> bool:
	var now := Time.get_ticks_msec() * 0.001
	for i in range(_flash_times.size() - 1, -1, -1):
		if now - _flash_times[i] > 1.0:
			_flash_times.remove_at(i)
	if _flash_times.size() >= MAX_FLASHES_PER_SEC:
		return false
	_flash_times.append(now)
	return true


func stop_flicker(fade_sec: float = 0.0) -> void:
	if not active and _node_states.is_empty():
		_restore_all_registered()
		return
	is_blackout = false
	_blackout_timer = 0.0
	unlock_steady_timer = 0.0
	if fade_sec > 0.02 and active:
		_fade_out_active = true
		_fade_out_duration = fade_sec
		_fade_out_timer = fade_sec
	else:
		active = false
		_fade_out_active = false
		_restore_all_registered()
		_node_states.clear()


func _is_reduced_mode() -> bool:
	var gs := get_node_or_null("/root/GameState")
	return gs != null and bool(gs.get("reduce_shake_and_flicker"))


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _fade_out_active:
		_fade_out_timer = maxf(0.0, _fade_out_timer - dt)
		var w := _fade_out_timer / maxf(0.01, _fade_out_duration)
		_blend_all_toward_base(w)
		if _fade_out_timer <= 0.0:
			active = false
			_fade_out_active = false
			_restore_all_registered()
			_node_states.clear()
		return

	if not active:
		return

	_elapsed += dt
	_red_blend = clampf(_elapsed / 1.0, 0.0, 1.0)

	var reduced := _is_reduced_mode()
	for r_id in _passed_rooms.keys():
		if bool(_passed_rooms[r_id]):
			_passed_elapsed[r_id] = float(_passed_elapsed.get(r_id, 0.0)) + dt

	if unlock_steady_timer > 0.0:
		unlock_steady_timer = maxf(0.0, unlock_steady_timer - dt)
		if _blackout_timer > 0.0:
			_blackout_timer = maxf(0.0, _blackout_timer - dt)
			if _blackout_timer <= 0.0:
				is_blackout = false
	elif reduced:
		is_blackout = false
		_blackout_timer = 0.0
		_reduced_toggle_timer -= dt
		if _reduced_toggle_timer <= 0.0:
			# Max 2 flicker changes per second when safety toggle is active
			_reduced_toggle_timer = 0.52
			_reduced_step_on = not _reduced_step_on
	else:
		if _blackout_timer > 0.0:
			_blackout_timer -= dt
			if _blackout_timer <= 0.0:
				is_blackout = false
		else:
			_blackout_cooldown -= dt
			if _blackout_cooldown <= 0.0:
				_blackout_cooldown = _rng.randf_range(3.0, 4.0)
				is_blackout = true
				_blackout_timer = 0.10

	var tree := get_tree()
	if tree == null:
		return

	var nodes := tree.get_nodes_in_group(GROUP_NAME)
	for node in nodes:
		if not is_instance_valid(node):
			continue
		register_flickerable(node)
		_update_flickerable_node(node, dt, reduced)


func _get_state(node: Node) -> Dictionary:
	var id := node.get_instance_id()
	if not _node_states.has(id):
		_node_states[id] = {
			"phase": _rng.randf_range(0.0, TAU),
			"burst_timer": _rng.randf_range(0.05, 0.20),
			"burst_mult": 1.0,
			"delayed_mult": 1.0,
			"dead_timer": 0.0,
			"pop_cooldown": 0.0,
		}
	return _node_states[id]


func _update_flickerable_node(node: Node, dt: float, reduced: bool) -> void:
	var st := _get_state(node)
	var kind := String(node.get_meta("_flk_opt_kind", "light"))
	var owner_room := String(node.get_meta("_flk_opt_room", ""))
	var is_passed: bool = not owner_room.is_empty() and bool(_passed_rooms.get(owner_room, false)) and owner_room != _current_room_id
	var passed_t := float(_passed_elapsed.get(owner_room, 0.0))

	st["pop_cooldown"] = maxf(0.0, float(st["pop_cooldown"]) - dt)
	if float(st["dead_timer"]) > 0.0:
		st["dead_timer"] = maxf(0.0, float(st["dead_timer"]) - dt)

	var dist_to_cp := 9999.0
	if node is Node2D and _counterpart_room == _current_room_id and (owner_room.is_empty() or owner_room == _current_room_id):
		dist_to_cp = (node as Node2D).global_position.distance_to(_counterpart_world_pos)
	var near_factor := clampf(1.0 - dist_to_cp / 200.0, 0.0, 1.0)

	# Counterpart proximity kills nearby ceiling/lamp lights (< 80 px) then recovers with bulb_pop
	if not reduced and unlock_steady_timer <= 0.0 and kind in ["light", "ceiling_lamp", "lamp"] and dist_to_cp <= 80.0 and float(st["dead_timer"]) <= 0.0 and float(st["pop_cooldown"]) <= 0.0:
		st["dead_timer"] = _rng.randf_range(0.28, 0.45)
		st["pop_cooldown"] = 1.8
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("PlayNamedSFX"):
			am.PlayNamedSFX("bulb_pop", "world", -2.0)

	# Out-of-sync burst updates (0.05 - 0.2 s)
	st["burst_timer"] = float(st["burst_timer"]) - dt
	if float(st["burst_timer"]) <= 0.0:
		var delay_beat := bool(node.get_meta("_flk_opt_delay_beat", false))
		var base_min := 0.05 if not is_passed else 0.14
		var base_max := lerpf(0.20, 0.09, near_factor) if not is_passed else 0.34
		st["burst_timer"] = _rng.randf_range(base_min, base_max)
		var next_mult := 1.0
		if unlock_steady_timer > 0.0 and _blackout_timer <= 0.0:
			next_mult = 0.92
		elif is_passed and passed_t >= 2.6:
			next_mult = 0.0
		elif reduced:
			next_mult = 0.78 if _reduced_step_on else 1.0
		elif float(st["dead_timer"]) > 0.0:
			next_mult = 0.04
		else:
			next_mult = _rng.randf_range(0.32 - 0.16 * near_factor, 1.0)
		if delay_beat:
			var prev_d := float(st["delayed_mult"])
			st["delayed_mult"] = next_mult
			st["burst_mult"] = prev_d
		else:
			st["burst_mult"] = next_mult

	var mult := float(st["burst_mult"])
	if is_blackout and unlock_steady_timer <= 0.0:
		if kind == "exit_glow":
			mult = 0.42
		elif kind == "outline":
			mult = 0.38
		else:
			mult = 0.05
	elif reduced:
		mult = clampf(0.84 if _reduced_step_on else 0.72, 0.70, 1.0)
	if is_passed and passed_t >= 2.6 and kind != "exit_glow":
		mult = 0.0

	if node is Light2D:
		var l := node as Light2D
		var base_e := float(node.get_meta("_flk_base_energy", 1.0))
		l.energy = base_e * mult
	elif node is CanvasModulate:
		var cm := node as CanvasModulate
		var base_c: Color = node.get_meta("_flk_base_color", Color.WHITE)
		var deep_tint := REDUCED_EMERGENCY_MODULATE if reduced else RED_EMERGENCY_MODULATE
		var red_curve := pow(_closeness, 1.55)
		var target_tint := FAINT_RED_MODULATE.lerp(deep_tint, red_curve)
		var mixed := base_c.lerp(target_tint, _red_blend)
		if is_blackout and not reduced:
			cm.color = mixed * 0.22
		else:
			var lum_min := lerpf(0.92, 0.74, red_curve)
			var mod_lum := clampf(lerpf(lum_min, 1.02, mult), 0.70 if reduced else 0.48, 1.04)
			cm.color = mixed * mod_lum
	elif node is CanvasItem:
		var ci := node as CanvasItem
		var base_mod: Color = node.get_meta("_flk_base_modulate", Color.WHITE)
		if kind == "twitch" and not reduced and not is_blackout and mult < 0.50 and node is Node2D:
			var base_pos: Vector2 = node.get_meta("_flk_base_pos", (node as Node2D).position)
			(node as Node2D).position = base_pos + Vector2(roundf(sin(_elapsed * 47.0 + float(st["phase"]))), 0.0)
		elif kind == "ceiling_lamp" and node is Node2D:
			var base_pos2: Vector2 = node.get_meta("_flk_base_pos", (node as Node2D).position)
			var swing_amp := 1.8 if (is_passed and not reduced) else 0.8
			if reduced:
				swing_amp = 0.0
			(node as Node2D).position = base_pos2 + Vector2(roundf(sin(_elapsed * 5.2 + float(st["phase"])) * swing_amp), 0.0)
		ci.modulate = base_mod * clampf(0.45 + 0.55 * mult if kind != "outline" else maxf(0.35, mult), 0.15 if kind != "exit_glow" else 0.45, 1.15)


func _blend_all_toward_base(weight: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group(GROUP_NAME):
		if not is_instance_valid(node) or not node.has_meta("_flk_base_saved"):
			continue
		if node is Light2D:
			var base_e := float(node.get_meta("_flk_base_energy", 1.0))
			(node as Light2D).energy = lerpf(base_e, (node as Light2D).energy, weight)
		elif node is CanvasModulate:
			var base_c: Color = node.get_meta("_flk_base_color", Color.WHITE)
			(node as CanvasModulate).color = base_c.lerp((node as CanvasModulate).color, weight)
		elif node is CanvasItem:
			var base_m: Color = node.get_meta("_flk_base_modulate", Color.WHITE)
			(node as CanvasItem).modulate = base_m.lerp((node as CanvasItem).modulate, weight)
		if node is Node2D and node.has_meta("_flk_base_pos"):
			var base_p: Vector2 = node.get_meta("_flk_base_pos", Vector2.ZERO)
			(node as Node2D).position = base_p.lerp((node as Node2D).position, weight)


func _restore_all_registered() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group(GROUP_NAME):
		if not is_instance_valid(node) or not node.has_meta("_flk_base_saved"):
			continue
		if node is Light2D:
			(node as Light2D).energy = float(node.get_meta("_flk_base_energy", 1.0))
			(node as Light2D).color = node.get_meta("_flk_base_color", Color.WHITE)
		elif node is CanvasModulate:
			(node as CanvasModulate).color = node.get_meta("_flk_base_color", Color.WHITE)
		if node is CanvasItem:
			(node as CanvasItem).modulate = node.get_meta("_flk_base_modulate", Color.WHITE)
		if node is Node2D and node.has_meta("_flk_base_pos"):
			(node as Node2D).position = node.get_meta("_flk_base_pos", Vector2.ZERO)
