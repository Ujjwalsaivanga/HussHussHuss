class_name PixelArt
extends RefCounted

static var _cache: Dictionary = {}

static func get_tex(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	# Seamless asset swap hook: if user places assets/sprites/<id>.png, load it automatically
	var custom_path := "res://assets/sprites/" + id + ".png"
	if ResourceLoader.exists(custom_path):
		var loaded: Texture2D = load(custom_path)
		_cache[id] = loaded
		return loaded
	var img: Image = _build_image(id)
	var tex := ImageTexture.create_from_image(img)
	_cache[id] = tex
	return tex

static func clear_cache() -> void:
	_cache.clear()

static func _new_img(w: int, h: int, fill: Color = Color(0, 0, 0, 0)) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	return img

static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var x0 := maxi(x, 0)
	var y0 := maxi(y, 0)
	var x1 := mini(x + w, img.get_width())
	var y1 := mini(y + h, img.get_height())
	for py in range(y0, y1):
		for px in range(x0, x1):
			img.set_pixel(px, py, c)

static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)

static func _box(img: Image, x: int, y: int, w: int, h: int, fill: Color, border: Color) -> void:
	_rect(img, x, y, w, h, border)
	if w > 2 and h > 2:
		_rect(img, x + 1, y + 1, w - 2, h - 2, fill)

static func _build_image(id: String) -> Image:
	var out := Color("1c161d")
	match id:
		"girl_idle", "girl_blink", "girl_walk1", "girl_walk2", "girl_jump":
			return _build_girl(id, false)
		"counterpart_idle", "counterpart_walk1", "counterpart_walk2":
			return _build_girl(id, true)
		"cat_idle", "cat_tail", "cat_walk1", "cat_walk2":
			return _build_cat(id)
		"bed_cozy":
			var img := _new_img(88, 40)
			_box(img, 0, 4, 8, 36, Color("70452e"), out)
			_box(img, 80, 14, 8, 26, Color("70452e"), out)
			_box(img, 6, 24, 76, 10, Color("8a573a"), out)
			_box(img, 8, 16, 72, 9, Color("f5ebd8"), out)
			_box(img, 24, 15, 56, 12, Color("cf6a5b"), out)
			_rect(img, 26, 18, 52, 2, Color("e38474"))
			_box(img, 10, 10, 15, 7, Color("fbf3e6"), out)
			return img
		"showcase_intact", "showcase_shattered":
			var shattered := id == "showcase_shattered"
			var img := _new_img(48, 56)
			# Wooden pedestal & cabinet
			_box(img, 2, 26, 44, 30, Color("70462e"), out)
			_box(img, 5, 29, 38, 22, Color("573522"), out)
			_rect(img, 20, 38, 8, 2, Color("d4a44a"))
			# Glass display hood
			_box(img, 4, 2, 40, 25, Color("261d29"), out)
			if not shattered:
				_rect(img, 6, 4, 36, 21, Color(0.55, 0.78, 0.88, 0.25))
				_rect(img, 8, 6, 3, 14, Color(0.85, 0.96, 1.0, 0.45))
			else:
				# Jagged broken glass edges
				_rect(img, 6, 4, 8, 5, Color(0.7, 0.9, 0.98, 0.4))
				_rect(img, 34, 4, 8, 7, Color(0.7, 0.9, 0.98, 0.4))
				_rect(img, 10, 22, 6, 3, Color(0.7, 0.9, 0.98, 0.5))
				_rect(img, 30, 21, 9, 4, Color(0.7, 0.9, 0.98, 0.5))
			return img
		"miniature_room":
			var img := _new_img(34, 20)
			_box(img, 0, 0, 34, 20, Color("5c3e32"), out)
			_rect(img, 2, 2, 30, 14, Color("483847"))
			_rect(img, 2, 16, 30, 2, Color("8a5a3c"))
			# Tiny bed, lamp glow & shelf inside miniature
			_box(img, 4, 10, 10, 6, Color("d46b5c"), out)
			_box(img, 16, 5, 6, 11, Color("7d5238"), out)
			_rect(img, 25, 9, 5, 7, Color("f0c663"))
			return img
		"glass_intact", "glass_shards":
			if id == "glass_intact":
				var img := _new_img(10, 12)
				_box(img, 2, 2, 6, 10, Color("a9dff0"), out)
				_rect(img, 3, 5, 4, 5, Color("7ec4db"))
				return img
			else:
				var img := _new_img(20, 8)
				_box(img, 2, 4, 4, 3, Color("bceaf7"), out)
				_box(img, 8, 5, 5, 3, Color("8fd0e6"), out)
				_box(img, 15, 4, 3, 3, Color("bceaf7"), out)
				return img
		"notice_board":
			var img := _new_img(38, 28)
			_box(img, 0, 0, 38, 28, Color("8a5738"), out)
			_box(img, 3, 3, 32, 22, Color("b88858"), out)
			_box(img, 6, 6, 11, 12, Color("f5ebd8"), out)
			_box(img, 20, 7, 12, 11, Color("f5ebd8"), out)
			_rect(img, 10, 5, 3, 2, Color("d94545"))
			_rect(img, 25, 6, 3, 2, Color("4f80b8"))
			_box(img, 12, 17, 14, 6, Color("f0d878"), out)
			return img
		"drawer_closed", "drawer_open":
			var opened := id == "drawer_open"
			var img := _new_img(30, 30)
			_box(img, 0, 0, 30, 30, Color("7d4f32"), out)
			_box(img, 3, 4, 24, 10, Color("966240"), out)
			_rect(img, 12, 8, 6, 2, Color("e6bd5c"))
			if opened:
				_box(img, 1, 14, 28, 12, Color("ad754f"), out)
				_rect(img, 5, 16, 20, 6, Color("472b1c"))
				_rect(img, 12, 18, 6, 3, Color("f5cb5c"))
			else:
				_box(img, 3, 16, 24, 10, Color("966240"), out)
				_rect(img, 12, 20, 6, 2, Color("e6bd5c"))
			return img
		"wall_hook":
			var img := _new_img(10, 12)
			_box(img, 3, 2, 4, 8, Color("c9a255"), out)
			return img
		"attic_fireplace_off", "attic_fireplace_on":
			var lit := id == "attic_fireplace_on"
			var img := _new_img(44, 48)
			_box(img, 2, 0, 40, 48, Color("665a5e"), out)
			_box(img, 0, 8, 44, 6, Color("7d6e73"), out)
			_box(img, 10, 22, 24, 26, Color("241a1d"), out)
			_box(img, 14, 40, 16, 6, Color("694028"), out)
			if lit:
				_box(img, 15, 28, 14, 13, Color("f08a35"), out)
				_rect(img, 18, 30, 8, 10, Color("ffd966"))
			return img
		"broom":
			var img := _new_img(14, 34)
			_rect(img, 6, 0, 2, 22, Color("9e6b43"))
			_box(img, 2, 21, 10, 12, Color("d4aa57"), out)
			_rect(img, 4, 25, 6, 2, Color("a67a32"))
			return img
		"dust_mess":
			var img := _new_img(44, 18)
			_box(img, 2, 8, 16, 10, Color("8a7c70"), out)
			_box(img, 14, 4, 18, 14, Color("75685d"), out)
			_box(img, 28, 9, 14, 9, Color("96887b"), out)
			return img
		"glowing_chit":
			var img := _new_img(16, 12)
			_box(img, 1, 1, 14, 10, Color("ffeaa7"), Color("f0c663"))
			_rect(img, 4, 4, 8, 1, Color("a87732"))
			_rect(img, 4, 7, 6, 1, Color("a87732"))
			return img
		"hatch":
			var img := _new_img(36, 12)
			_box(img, 0, 2, 36, 10, Color("6b4228"), out)
			_rect(img, 14, 5, 8, 2, Color("d4a44a"))
			return img
		"cupboard_with_box":
			var img := _new_img(48, 72)
			_box(img, 0, 20, 48, 52, Color("784b30"), out)
			_box(img, 4, 24, 19, 44, Color("8f5c3d"), out)
			_box(img, 25, 24, 19, 44, Color("8f5c3d"), out)
			# Storage box "Mom's Stuff" perched on top
			_box(img, 8, 0, 32, 20, Color("c49762"), out)
			_box(img, 6, 0, 36, 5, Color("d6aa74"), out)
			_rect(img, 15, 9, 18, 6, Color("f5ecd8"))
			return img
		"sofa":
			var img := _new_img(72, 34)
			_box(img, 0, 6, 72, 28, Color("6b8068"), out)
			_box(img, 4, 18, 64, 10, Color("81997d"), out)
			_box(img, 0, 12, 8, 18, Color("5a6e57"), out)
			_box(img, 64, 12, 8, 18, Color("5a6e57"), out)
			return img
		"suitcase_locked", "suitcase_open":
			var opened := id == "suitcase_open"
			var img := _new_img(30, 22)
			_box(img, 10, 0, 10, 4, Color("523120"), out)
			_box(img, 1, 4, 28, 18, Color("9e543b"), out)
			_rect(img, 6, 4, 3, 18, Color("6e3725"))
			_rect(img, 21, 4, 3, 18, Color("6e3725"))
			_rect(img, 12, 10, 6, 4, Color("7bed9f") if opened else Color("e6bd5c"))
			return img
		"ui_suitcase_locked", "ui_suitcase_open":
			var opened := id == "ui_suitcase_open"
			var img := _new_img(160, 120)
			_box(img, 58, 10, 44, 14, Color("6e3725"), out)
			_box(img, 16, 24, 128, 84, Color("9e543b"), out)
			_rect(img, 36, 26, 12, 80, Color("6e3725"))
			_rect(img, 112, 26, 12, 80, Color("6e3725"))
			if opened:
				_box(img, 24, 32, 112, 46, Color("f0e2c8"), out)
				_box(img, 64, 48, 32, 18, Color("e66e65"), out)
			else:
				_box(img, 68, 56, 24, 18, Color("e6bd5c"), out)
			return img
		"ui_suitcase_lock":
			var img := _new_img(140, 120)
			_box(img, 10, 10, 120, 100, Color("7d462e"), out)
			_box(img, 24, 22, 92, 76, Color("d4a450"), out)
			_box(img, 42, 44, 56, 26, Color("4a2e22"), out)
			return img
		"ui_missing_tassel":
			var img := _new_img(120, 120)
			_box(img, 50, 10, 20, 18, Color("c98b59"), out)
			_box(img, 46, 28, 28, 16, Color("f0c663"), out)
			_box(img, 38, 44, 44, 64, Color("c9433d"), out)
			return img
		"sink_leaking", "sink_fixed":
			var leak := id == "sink_leaking"
			var img := _new_img(44, 40)
			_box(img, 0, 14, 44, 26, Color("d8d2c5"), out)
			_box(img, 4, 18, 36, 18, Color("b8b0a0"), out)
			_box(img, 8, 10, 28, 6, Color("eef2f5"), out)
			_box(img, 18, 2, 8, 10, Color("90a4b8"), out)
			if leak:
				_rect(img, 21, 12, 2, 12, Color("63b8ff"))
				_rect(img, 12, 36, 20, 4, Color("54a0ff"))
			return img
		"kitchen_counter":
			var img := _new_img(60, 36)
			_box(img, 0, 0, 60, 6, Color("ebe3d5"), out)
			_box(img, 2, 6, 56, 30, Color("915c3d"), out)
			_box(img, 6, 10, 22, 22, Color("a66c49"), out)
			_box(img, 32, 10, 22, 22, Color("a66c49"), out)
			return img
		"dining_cloth", "dining_cloth_lifted":
			var lifted := id == "dining_cloth_lifted"
			var img := _new_img(34, 16)
			if lifted:
				_box(img, 0, 0, 18, 12, Color("d96b66"), out)
				_rect(img, 3, 0, 3, 12, Color("f5ebd8"))
				_rect(img, 10, 0, 3, 12, Color("f5ebd8"))
				_box(img, 19, 6, 12, 8, Color("f5ebd8"), out)
			else:
				_box(img, 0, 0, 34, 14, Color("d96b66"), out)
				_rect(img, 4, 0, 4, 14, Color("f5ebd8"))
				_rect(img, 16, 0, 4, 14, Color("f5ebd8"))
				_rect(img, 28, 0, 4, 14, Color("f5ebd8"))
			return img
		"ui_dining_cloth", "ui_dining_cloth_lifted":
			var lifted := id == "ui_dining_cloth_lifted"
			var img := _new_img(160, 104)
			var w := 88 if lifted else 148
			_box(img, 6, 10, w, 84, Color("c4544e"), out)
			for stripe_x in range(14, 6 + w - 8, 22):
				_rect(img, stripe_x, 12, 10, 80, Color("f5ebd8"))
			for stripe_y in range(18, 86, 22):
				_rect(img, 8, stripe_y, w - 4, 8, Color(0.96, 0.92, 0.85, 0.55))
			if lifted:
				_box(img, 96, 34, 54, 52, Color("f5ebd8"), out)
				_rect(img, 104, 46, 38, 4, Color("9c8672"))
				_rect(img, 104, 68, 30, 4, Color("9c8672"))
			return img
		"ui_code_paper":
			var img := _new_img(140, 110)
			_box(img, 10, 8, 120, 94, Color("f5ebd8"), out)
			_rect(img, 14, 12, 112, 86, Color("efe0c4"))
			_rect(img, 14, 54, 112, 2, Color("c9b18f"))
			_rect(img, 69, 12, 2, 86, Color("c9b18f"))
			return img
		"fridge":
			var img := _new_img(38, 76)
			_box(img, 0, 0, 38, 76, Color("d9e4ec"), out)
			_rect(img, 2, 26, 34, 2, out)
			_rect(img, 30, 10, 3, 10, Color("8a9aa8"))
			_rect(img, 30, 34, 3, 14, Color("8a9aa8"))
			return img
		"kitchen_chair", "fallen_chair":
			var img := _new_img(22, 28)
			if id == "fallen_chair":
				img = _new_img(28, 18)
				_box(img, 0, 8, 26, 5, Color("9e6542"), out)
				_box(img, 18, 2, 6, 14, Color("825133"), out)
				_box(img, 2, 12, 4, 6, Color("704328"), out)
			else:
				_box(img, 2, 0, 4, 16, Color("8a5738"), out)
				_box(img, 2, 2, 14, 5, Color("a36a46"), out)
				_box(img, 2, 14, 18, 4, Color("a36a46"), out)
				_box(img, 3, 18, 4, 10, Color("70442a"), out)
				_box(img, 15, 18, 4, 10, Color("70442a"), out)
			return img
		"kitchen_crate", "scattered_box":
			var img := _new_img(24, 22)
			_box(img, 0, 0, 24, 22, Color("b88b58"), out)
			_rect(img, 2, 4, 20, 2, Color("8a633b"))
			_rect(img, 2, 16, 20, 2, Color("8a633b"))
			return img
		"bedroom_door_open", "bedroom_door_closed", "kitchen_door_open", "kitchen_door_closed", "front_door_closed", "front_door_open":
			var is_front := id.begins_with("front")
			var opened := id.ends_with("open")
			var img := _new_img(36, 82)
			_box(img, 0, 0, 36, 82, Color("543320"), out)
			if opened:
				_box(img, 4, 4, 28, 78, Color("ffe7a3") if is_front else Color("2a2028"), out)
				_box(img, 4, 4, 8, 78, Color("7a4c30"), out)
			else:
				var fill := Color("5e3629") if is_front else Color("855336")
				_box(img, 4, 4, 28, 78, fill, out)
				_box(img, 8, 10, 20, 26, fill.darkened(0.18), out)
				_box(img, 8, 42, 20, 30, fill.darkened(0.18), out)
				_box(img, 8, 38, 6, 5, Color("f5cb5c") if is_front else Color("c9a255"), out)
			return img
		"icon_dreamcatcher_inc", "icon_dreamcatcher_full":
			var full := id == "icon_dreamcatcher_full"
			var img := _new_img(18, 24)
			_box(img, 2, 1, 14, 14, Color("c98b59"), out)
			_rect(img, 4, 3, 10, 10, Color("382936"))
			_rect(img, 8, 3, 2, 10, Color("e8d8c3"))
			_rect(img, 4, 7, 10, 2, Color("e8d8c3"))
			_box(img, 3, 15, 3, 7, Color("75b8c8"), out)
			_box(img, 12, 15, 3, 7, Color("75b8c8"), out)
			if full:
				_box(img, 7, 15, 4, 9, Color("e66e65"), out)
			return img
		"icon_code_paper":
			var img := _new_img(16, 18)
			_box(img, 1, 1, 14, 16, Color("f5ebd8"), out)
			_rect(img, 4, 5, 8, 2, Color("4a424d"))
			_rect(img, 4, 9, 8, 2, Color("c9433d"))
			_rect(img, 4, 13, 6, 2, Color("4a424d"))
			return img
		"icon_tassel":
			var img := _new_img(12, 18)
			_box(img, 4, 1, 4, 4, Color("f0c663"), out)
			_box(img, 2, 5, 8, 12, Color("e66e65"), out)
			return img
		"icon_golden_key":
			var img := _new_img(18, 12)
			_box(img, 1, 2, 7, 8, Color("f5cb5c"), out)
			_rect(img, 3, 4, 3, 4, Color("996e22"))
			_box(img, 7, 4, 10, 3, Color("f5cb5c"), out)
			_rect(img, 13, 7, 2, 3, Color("f5cb5c"))
			_rect(img, 16, 7, 2, 2, Color("f5cb5c"))
			return img
	return _new_img(16, 16, Color("ff00ff"))

static func _build_girl(id: String, counterpart: bool) -> Image:
	var out := Color("1c161d")
	var img := _new_img(20, 32)
	var skin := Color("3b3142") if counterpart else Color("f2c7a5")
	var hair := Color("1a141f") if counterpart else Color("4a2e2b")
	var shirt := Color("5c324a") if counterpart else Color("d47164")
	var skirt := Color("271c2b") if counterpart else Color("3b425c")
	var eye := Color("ff6b81") if counterpart else out

	# Hair & head
	_box(img, 5, 2, 10, 10, skin, out)
	_box(img, 4, 0, 12, 5, hair, out)
	_rect(img, 4, 4, 3, 6, hair)
	if id != "girl_blink":
		_px(img, 12, 7, eye)
		_px(img, 12, 8, eye)
		if counterpart:
			_px(img, 9, 7, eye)
	else:
		_rect(img, 11, 8, 3, 1, out)

	# Sweater & skirt
	_box(img, 5, 12, 10, 9, shirt, out)
	_box(img, 3, 13, 2, 6, shirt, out)
	_box(img, 15, 13, 2, 6, shirt, out)
	_box(img, 4, 20, 12, 4, skirt, out)

	# Legs
	if id.ends_with("walk1"):
		_box(img, 4, 24, 4, 8, out, out)
		_box(img, 12, 24, 4, 6, out, out)
	elif id.ends_with("walk2"):
		_box(img, 6, 24, 4, 6, out, out)
		_box(img, 10, 24, 4, 8, out, out)
	elif id == "girl_jump":
		_box(img, 5, 24, 4, 5, out, out)
		_box(img, 11, 24, 4, 5, out, out)
	else:
		_box(img, 5, 24, 4, 8, out, out)
		_box(img, 11, 24, 4, 8, out, out)
	return img

static func _build_cat(id: String) -> Image:
	var out := Color("1c161d")
	var fur := Color("e69d55")
	var belly := Color("f7dfb5")
	var img := _new_img(18, 14)
	# Body
	_box(img, 4, 6, 10, 6, fur, out)
	_rect(img, 6, 9, 6, 2, belly)
	# Head & ears
	_box(img, 10, 2, 7, 6, fur, out)
	_px(img, 11, 1, out)
	_px(img, 15, 1, out)
	_px(img, 14, 4, out)
	# Tail (idle vs tail flick)
	if id == "cat_tail":
		_box(img, 1, 2, 3, 6, fur, out)
	else:
		_box(img, 0, 5, 4, 3, fur, out)
	# Paws
	if id == "cat_walk1":
		_box(img, 4, 11, 3, 3, fur, out)
		_box(img, 11, 11, 3, 2, fur, out)
	elif id == "cat_walk2":
		_box(img, 5, 11, 3, 2, fur, out)
		_box(img, 10, 11, 3, 3, fur, out)
	else:
		_box(img, 5, 11, 2, 3, fur, out)
		_box(img, 11, 11, 2, 3, fur, out)
	return img
