extends Node
class_name AtticClutter

const CLUTTER_SEED := 20261212
const FLOOR_RECT := Rect2(20.0, 142.0, 600.0, 198.0)
const CLEAR_RADIUS := 48.0
const MIN_SPACING := 24.0
const GRID_CELL := 12.0

const FLOOR_ITEM_SPECS := [
	{"tex": "res://assets/attic/box_stack.png", "count": 5, "fallback_size": Vector2(52, 50), "fallback_color": Color("#b88a58")},
	{"tex": "res://assets/attic/box_open.png", "count": 3, "fallback_size": Vector2(40, 41), "fallback_color": Color("#c89b66")},
	{"tex": "res://assets/attic/suitcases.png", "count": 2, "fallback_size": Vector2(52, 52), "fallback_color": Color("#7c4b32")},
]

const FRAME_PATHS := [
	"res://assets/attic/frame_0.png",
	"res://assets/attic/frame_1.png",
	"res://assets/attic/frame_2.png",
	"res://assets/attic/frame_3.png",
	"res://assets/attic/frame_4.png",
	"res://assets/attic/frame_5.png",
]

var placed_floor_items: Array[Dictionary] = []
var placed_wall_frames: Array[Node2D] = []
var placed_leaning_frames: Array[Node2D] = []
var missing_assets: Array[String] = []


func generate(
	ysort_parent: Node2D,
	wall_parent: Node2D,
	spawn_pos: Vector2,
	ladder_pos: Vector2,
	reserved_spots: Array[Vector2] = []
) -> void:
	for item in placed_floor_items:
		var n: Node = item.get("node", null)
		if n != null and is_instance_valid(n):
			n.queue_free()
	for wf in placed_wall_frames:
		if is_instance_valid(wf):
			wf.queue_free()
	for lf in placed_leaning_frames:
		if is_instance_valid(lf):
			lf.queue_free()

	placed_floor_items.clear()
	placed_wall_frames.clear()
	placed_leaning_frames.clear()
	missing_assets.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = CLUTTER_SEED

	var textures: Dictionary = {}
	for spec in FLOOR_ITEM_SPECS:
		var path := String(spec["tex"])
		var t := Player._load_tex(path)
		if t == null and not missing_assets.has(path):
			missing_assets.append(path)
		textures[path] = t

	var frame_textures: Array[Texture2D] = []
	for fp in FRAME_PATHS:
		var ft := Player._load_tex(fp)
		if ft == null and not missing_assets.has(fp):
			missing_assets.append(fp)
		frame_textures.append(ft)

	# Build flat list of 10 floor clutter items (5 box stacks, 3 open boxes, 2 suitcases)
	var queue: Array[Dictionary] = []
	for spec in FLOOR_ITEM_SPECS:
		for _i in range(int(spec["count"])):
			queue.append(spec)

	# Place first 2 items in mid-right beam zone so the player sees clutter right away
	# while respecting 48 px clear radius around spawn & ladder and walkable path.
	var placed_rects: Array[Rect2] = []

	for idx in range(queue.size()):
		var spec: Dictionary = queue[idx]
		var path := String(spec["tex"])
		var tex: Texture2D = textures[path]
		var sz: Vector2 = Vector2(tex.get_width(), tex.get_height()) if tex != null else Vector2(spec["fallback_size"])
		var base_col_size := Vector2(roundf(sz.x * 0.72), 14.0)
		var item_radius := maxf(sz.x, base_col_size.y) * 0.5

		var placed := false
		for attempt in range(280):
			var cx: float
			var base_y: float
			if idx < 3 and attempt < 160:
				# Bias 3 pieces directly into the 120 px spawn flashlight cone (left of spawn)
				cx = rng.randf_range(318.0, 382.0)
				base_y = rng.randf_range(162.0, 242.0)
			else:
				cx = rng.randf_range(FLOOR_RECT.position.x + sz.x * 0.5 + 10.0, FLOOR_RECT.end.x - sz.x * 0.5 - 10.0)
				base_y = rng.randf_range(FLOOR_RECT.position.y + 18.0, FLOOR_RECT.end.y - 10.0)

			var pos := Vector2(roundf(cx), roundf(base_y))
			if pos.distance_to(spawn_pos) < CLEAR_RADIUS + item_radius:
				continue
			if pos.distance_to(ladder_pos) < CLEAR_RADIUS + item_radius:
				continue

			var too_close_reserved := false
			for rs in reserved_spots:
				if pos.distance_to(rs) < CLEAR_RADIUS * 0.65 + item_radius:
					too_close_reserved = true
					break
			if too_close_reserved:
				continue

			var cand_rect := Rect2(pos.x - base_col_size.x * 0.5, pos.y - base_col_size.y, base_col_size.x, base_col_size.y)
			var spacing_ok := true
			for existing in placed_rects:
				if _rect_distance(cand_rect, existing) < MIN_SPACING:
					spacing_ok = false
					break
			if not spacing_ok:
				continue

			var test_rects := placed_rects.duplicate()
			test_rects.append(cand_rect)
			if not _has_walkable_path(test_rects, spawn_pos, ladder_pos):
				continue

			var body := _create_floor_clutter_node(tex, sz, spec["fallback_color"], base_col_size, pos)
			ysort_parent.add_child(body)
			placed_rects.append(cand_rect)
			placed_floor_items.append({
				"node": body,
				"pos": pos,
				"size": sz,
				"rect": cand_rect,
			})
			placed = true
			break

		if not placed:
			push_warning("AtticClutter: Could not place item %d (%s) cleanly; skipped." % [idx, path])

	# Place frames: mostly on the back wall at random heights and angles (5 frames)
	var wall_xs := [126.0, 212.0, 304.0, 408.0, 528.0]
	for wi in range(wall_xs.size()):
		var f_idx := wi % frame_textures.size()
		var ft: Texture2D = frame_textures[f_idx]
		var wx: float = wall_xs[wi] + rng.randf_range(-14.0, 14.0)
		var wy: float = rng.randf_range(58.0, 108.0)
		var angle := rng.randf_range(deg_to_rad(-11.0), deg_to_rad(11.0))

		var frame_node := _create_frame_node(ft, Vector2(24.0, 24.0), Vector2(wx, wy), angle, false)
		wall_parent.add_child(frame_node)
		placed_wall_frames.append(frame_node)

	# Place 2-3 frames leaning on floor clutter (3 frames)
	var lean_count := mini(3, placed_floor_items.size())
	if lean_count > 0:
		var chosen_indices: Array[int] = []
		for i in range(placed_floor_items.size()):
			chosen_indices.append(i)
		# Deterministic shuffle using rng
		for i in range(chosen_indices.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := chosen_indices[i]
			chosen_indices[i] = chosen_indices[j]
			chosen_indices[j] = tmp

		for li in range(lean_count):
			var target_item: Dictionary = placed_floor_items[chosen_indices[li]]
			var item_pos: Vector2 = target_item["pos"]
			var item_sz: Vector2 = target_item["size"]
			var ft: Texture2D = frame_textures[(li + 2) % frame_textures.size()]
			var side := -1.0 if li % 2 == 0 else 1.0
			var lean_pos := Vector2(
				roundf(item_pos.x + side * (item_sz.x * 0.34)),
				roundf(item_pos.y + 3.0)
			)
			var lean_angle := side * rng.randf_range(deg_to_rad(10.0), deg_to_rad(18.0))
			var frame_node := _create_frame_node(ft, Vector2(22.0, 24.0), lean_pos, lean_angle, true)
			ysort_parent.add_child(frame_node)
			placed_leaning_frames.append(frame_node)


func get_sortable_nodes() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for item in placed_floor_items:
		var n := item.get("node", null) as Node2D
		if n != null and is_instance_valid(n):
			out.append(n)
	for lf in placed_leaning_frames:
		if is_instance_valid(lf):
			out.append(lf)
	return out


func _create_floor_clutter_node(
	tex: Texture2D,
	sz: Vector2,
	fallback_col: Color,
	col_size: Vector2,
	pos: Vector2
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 1

	var shadow := Sprite2D.new()
	shadow.z_as_relative = false
	shadow.z_index = -5
	shadow.texture = Player._create_oval_shadow_tex(int(roundf(sz.x * 0.86)), 10, 0.32)
	shadow.position = Vector2(0.0, 0.0)
	body.add_child(shadow)

	var spr := Sprite2D.new()
	spr.texture = tex if tex != null else Player._create_placeholder_tex(int(sz.x), int(sz.y), fallback_col)
	spr.position = Vector2(0.0, -sz.y * 0.5)
	body.add_child(spr)

	var shape := RectangleShape2D.new()
	shape.size = col_size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0.0, -col_size.y * 0.5)
	body.add_child(col)

	return body


func _create_frame_node(
	tex: Texture2D,
	fallback_sz: Vector2,
	pos: Vector2,
	angle_rad: float,
	with_shadow: bool
) -> Node2D:
	var holder := Node2D.new()
	holder.position = pos

	var w := float(tex.get_width()) if tex != null else fallback_sz.x
	var h := float(tex.get_height()) if tex != null else fallback_sz.y

	if with_shadow:
		var shadow := Sprite2D.new()
		shadow.z_as_relative = false
		shadow.z_index = -5
		shadow.texture = Player._create_oval_shadow_tex(int(roundf(w * 0.9)), 6, 0.28)
		holder.add_child(shadow)

	var spr := Sprite2D.new()
	spr.texture = tex if tex != null else Player._create_placeholder_tex(int(w), int(h), Color("#9d794b"))
	spr.rotation = angle_rad
	if with_shadow:
		spr.position = Vector2(0.0, -h * 0.5)
	holder.add_child(spr)

	return holder


static func _rect_distance(a: Rect2, b: Rect2) -> float:
	var dx := 0.0
	if a.end.x < b.position.x:
		dx = b.position.x - a.end.x
	elif b.end.x < a.position.x:
		dx = a.position.x - b.end.x

	var dy := 0.0
	if a.end.y < b.position.y:
		dy = b.position.y - a.end.y
	elif b.end.y < a.position.y:
		dy = a.position.y - b.end.y

	return sqrt(dx * dx + dy * dy)


func _has_walkable_path(rects: Array[Rect2], spawn_pos: Vector2, ladder_pos: Vector2) -> bool:
	var cols := int(floor(FLOOR_RECT.size.x / GRID_CELL))
	var rows := int(floor(FLOOR_RECT.size.y / GRID_CELL))
	var player_pad := Vector2(10.0, 7.0)

	var blocked := PackedByteArray()
	blocked.resize(cols * rows)

	for r in range(rows):
		for c in range(cols):
			var cell_center := Vector2(
				FLOOR_RECT.position.x + (float(c) + 0.5) * GRID_CELL,
				FLOOR_RECT.position.y + (float(r) + 0.5) * GRID_CELL
			)
			var cell_box := Rect2(cell_center - player_pad, player_pad * 2.0)
			var is_blocked := false
			for rect in rects:
				if cell_box.intersects(rect):
					is_blocked = true
					break
			blocked[r * cols + c] = 1 if is_blocked else 0

	var start_c := clampi(int((spawn_pos.x - FLOOR_RECT.position.x) / GRID_CELL), 0, cols - 1)
	var start_r := clampi(int((spawn_pos.y - FLOOR_RECT.position.y) / GRID_CELL), 0, rows - 1)
	if blocked[start_r * cols + start_c] == 1:
		return false

	var ladder_c := clampi(int((ladder_pos.x - FLOOR_RECT.position.x) / GRID_CELL), 0, cols - 1)
	var ladder_r := clampi(int((ladder_pos.y - FLOOR_RECT.position.y) / GRID_CELL), 0, rows - 1)

	var visited := PackedByteArray()
	visited.resize(cols * rows)
	var queue: Array[Vector2i] = [Vector2i(start_c, start_r)]
	visited[start_r * cols + start_c] = 1

	var reached_ladder := false
	var reached_far_left := false
	var head := 0

	while head < queue.size():
		var cur := queue[head]
		head += 1

		if absi(cur.x - ladder_c) <= 2 and absi(cur.y - ladder_r) <= 2:
			reached_ladder = true
		if cur.x <= 3:
			reached_far_left = true
		if reached_ladder and reached_far_left:
			return true

		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = cur.x + dir.x
			var ny: int = cur.y + dir.y
			if nx < 0 or nx >= cols or ny < 0 or ny >= rows:
				continue
			var idx := ny * cols + nx
			if visited[idx] == 0 and blocked[idx] == 0:
				visited[idx] = 1
				queue.append(Vector2i(nx, ny))

	return reached_ladder and reached_far_left
