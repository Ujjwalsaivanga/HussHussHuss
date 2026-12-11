class_name PixelArt
extends RefCounted

static var _cache: Dictionary = {}

static func get_tex(id: String) -> ImageTexture:
	if _cache.has(id):
		return _cache[id]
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

static func _from_ascii(rows: Array, palette: Dictionary) -> Image:
	var h := rows.size()
	var w := String(rows[0]).length()
	var img := _new_img(w, h)
	for y in range(h):
		var row := String(rows[y])
		for x in range(mini(w, row.length())):
			var ch := row[x]
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	return img

static func _build_image(id: String) -> Image:
	var out := Color("1c161d")
	match id:
		"player_idle", "player_walk1", "player_walk2", "player_jump":
			return _build_player(id, false)
		"player_carry_idle", "player_carry_walk1", "player_carry_walk2":
			return _build_player(id, true)
		"bed":
			var img := _new_img(84, 38)
			# Headboard & frame
			_box(img, 0, 6, 8, 32, Color("6e442c"), out)
			_box(img, 76, 14, 8, 24, Color("6e442c"), out)
			_box(img, 6, 22, 72, 10, Color("875638"), out)
			# Legs
			_box(img, 2, 32, 6, 6, Color("523120"), out)
			_box(img, 76, 32, 6, 6, Color("523120"), out)
			# Mattress & quilt
			_box(img, 8, 16, 68, 8, Color("efe3d0"), out)
			_box(img, 24, 15, 52, 11, Color("c45b4d"), out)
			_rect(img, 26, 17, 48, 2, Color("d87464"))
			# Pillow
			_box(img, 10, 11, 14, 7, Color("f7efe2"), out)
			return img
		"bookshelf":
			var img := _new_img(54, 86)
			_box(img, 0, 0, 54, 86, Color("6d452c"), out)
			_box(img, 3, 3, 48, 80, Color("3c2419"), out)
			# Shelves
			for sy in [22, 43, 64]:
				_box(img, 2, sy, 50, 4, Color("8a593a"), out)
			# Books row 1 (missing gap at x=33..41)
			_box(img, 5, 6, 6, 16, Color("48788a"), out)
			_box(img, 11, 8, 5, 14, Color("c99142"), out)
			_box(img, 16, 5, 6, 17, Color("5a8755"), out)
			_box(img, 22, 7, 5, 15, Color("7f5278"), out)
			# Leaning book beside gap
			_box(img, 28, 9, 4, 13, Color("607d8b"), out)
			# Row 2
			_box(img, 6, 27, 6, 16, Color("b84a45"), out)
			_box(img, 12, 29, 7, 14, Color("4c6b8a"), out)
			_box(img, 22, 26, 6, 17, Color("d49a45"), out)
			_box(img, 28, 28, 5, 15, Color("527d58"), out)
			_box(img, 36, 30, 8, 13, Color("7d5b49"), out)
			# Row 3
			_box(img, 6, 48, 8, 16, Color("5e6f8c"), out)
			_box(img, 15, 50, 6, 14, Color("a65446"), out)
			_box(img, 24, 49, 7, 15, Color("6d8a55"), out)
			_box(img, 35, 51, 9, 13, Color("c28742"), out)
			# Bottom cubby
			_box(img, 8, 70, 14, 12, Color("8a6244"), out)
			_box(img, 28, 72, 16, 10, Color("5c7285"), out)
			return img
		"book_red":
			var img := _new_img(10, 14)
			_box(img, 1, 1, 8, 12, Color("c9433d"), out)
			_rect(img, 2, 3, 6, 2, Color("f0c05a"))
			_rect(img, 2, 9, 6, 1, Color("f0c05a"))
			_rect(img, 7, 2, 1, 10, Color("f5ecd8"))
			return img
		"stone":
			return _from_ascii([
				"...oooo...",
				"..oSSSSo..",
				".oSSHHSSo.",
				"oSSSHHSSSo",
				"oSSSSSSDDd",
				"oSSSDDDDDd",
				".oDDDDDdo.",
				"..oooooo.."
			], {
				"o": out,
				"S": Color("8f98a6"),
				"H": Color("b8c2cf"),
				"D": Color("697280"),
				"d": Color("4f5663")
			})
		"backpack":
			var img := _new_img(18, 20)
			_box(img, 5, 0, 8, 4, Color("5b6e49"), out)
			_box(img, 2, 3, 14, 16, Color("6c8256"), out)
			_box(img, 4, 4, 10, 6, Color("7f9966"), out)
			_box(img, 4, 11, 10, 6, Color("526341"), out)
			_rect(img, 7, 9, 4, 2, Color("d4a44a"))
			return img
		"book_stack":
			var img := _new_img(18, 16)
			_box(img, 1, 10, 16, 6, Color("4c6f8c"), out)
			_rect(img, 3, 12, 12, 2, Color("f0e4cc"))
			_box(img, 2, 5, 14, 5, Color("b87b3b"), out)
			_rect(img, 4, 7, 10, 1, Color("f0e4cc"))
			_box(img, 3, 0, 12, 5, Color("5d8754"), out)
			return img
		"chair":
			var img := _new_img(20, 28)
			_box(img, 2, 0, 4, 16, Color("8a5738"), out)
			_box(img, 2, 2, 14, 5, Color("a36a46"), out)
			_box(img, 2, 14, 16, 4, Color("a36a46"), out)
			_box(img, 3, 18, 4, 10, Color("70442a"), out)
			_box(img, 13, 18, 4, 10, Color("70442a"), out)
			return img
		"small_table":
			var img := _new_img(28, 24)
			_box(img, 0, 0, 28, 5, Color("9c6542"), out)
			_box(img, 2, 5, 24, 5, Color("7d4e31"), out)
			_rect(img, 11, 7, 6, 2, Color("d4a84f"))
			_box(img, 2, 10, 4, 14, Color("694027"), out)
			_box(img, 22, 10, 4, 14, Color("694027"), out)
			return img
		"flowerpot":
			var img := _new_img(16, 22)
			# Leaves
			_box(img, 5, 1, 6, 6, Color("53914b"), out)
			_box(img, 1, 4, 6, 5, Color("65ab58"), out)
			_box(img, 9, 4, 6, 5, Color("65ab58"), out)
			_rect(img, 7, 6, 2, 5, Color("3c6e37"))
			# Pot
			_box(img, 2, 10, 12, 4, Color("c46945"), out)
			_box(img, 3, 14, 10, 8, Color("a65233"), out)
			return img
		"cardboard_box":
			var img := _new_img(24, 22)
			_box(img, 0, 0, 24, 22, Color("b88b58"), out)
			_rect(img, 2, 2, 20, 4, Color("cfa36e"))
			_rect(img, 10, 1, 4, 10, Color("dfd2b5"))
			_rect(img, 2, 10, 20, 1, Color("8a633b"))
			return img
		"desk":
			var img := _new_img(76, 36)
			_box(img, 0, 0, 76, 6, Color("9e6743"), out)
			_box(img, 4, 6, 5, 30, Color("6b4228"), out)
			_box(img, 67, 6, 5, 30, Color("6b4228"), out)
			_box(img, 49, 6, 20, 22, Color("825234"), out)
			_box(img, 51, 8, 16, 7, Color("94603f"), out)
			_box(img, 51, 17, 16, 7, Color("94603f"), out)
			_rect(img, 57, 11, 4, 2, Color("e0b65c"))
			_rect(img, 57, 20, 4, 2, Color("e0b65c"))
			return img
		"lamp_off", "lamp_on":
			var lit := id == "lamp_on"
			var img := _new_img(22, 24)
			_box(img, 4, 19, 14, 5, Color("4b5263"), out)
			_box(img, 9, 10, 4, 10, Color("778196"), out)
			var shade_col := Color("f2c95c") if lit else Color("a67c3b")
			_box(img, 6, 2, 13, 9, shade_col, out)
			if lit:
				_rect(img, 14, 4, 4, 6, Color("fff6c7"))
			return img
		"wall_switch_off", "wall_switch_on":
			var on := id == "wall_switch_on"
			var img := _new_img(10, 14)
			_box(img, 0, 0, 10, 14, Color("dfd8c8"), out)
			_box(img, 3, 4, 4, 6, Color("b85042") if on else Color("777777"), out)
			return img
		"mirror":
			var img := _new_img(14, 28)
			_box(img, 0, 0, 14, 28, Color("8c5a3c"), out)
			_box(img, 2, 2, 10, 24, Color("9ad8eb"), out)
			_rect(img, 4, 4, 2, 12, Color("e8fbff"))
			_rect(img, 7, 10, 2, 8, Color("c4f0fc"))
			return img
		"clock":
			var img := _new_img(26, 30)
			_box(img, 1, 1, 24, 28, Color("78492e"), out)
			_box(img, 4, 4, 18, 18, Color("f5ecd8"), out)
			_rect(img, 12, 7, 2, 6, out)
			_rect(img, 12, 12, 5, 2, out)
			_box(img, 7, 22, 12, 6, Color("382117"), out)
			return img
		"pendulum":
			var img := _new_img(8, 18)
			_rect(img, 3, 0, 2, 12, Color("d4a44a"))
			_box(img, 1, 11, 6, 6, Color("f0c663"), out)
			return img
		"key":
			return _from_ascii([
				"..oooo....",
				".oGGGGoo..",
				"oGGooGGGoo",
				"oGGooGGGoo",
				".oGGGGoo..",
				"..oooo.o..",
				"......oGo.",
				"......oGG.",
				"......oGo.",
				".......o.."
			], {"o": out, "G": Color("f5cb5c")})
		"symbol_dark", "symbol_lit":
			var lit := id == "symbol_lit"
			var c := Color("ffd966") if lit else Color("5e4e59")
			var bg := Color("45343f") if lit else Color("33262e")
			var img := _new_img(24, 20)
			_box(img, 0, 0, 24, 20, bg, out)
			# Butterfly glyph
			_rect(img, 11, 4, 2, 12, c)
			_rect(img, 5, 5, 5, 5, c)
			_rect(img, 14, 5, 5, 5, c)
			_rect(img, 6, 11, 4, 4, c)
			_rect(img, 14, 11, 4, 4, c)
			return img
		"compartment_closed", "compartment_open":
			var opened := id == "compartment_open"
			var img := _new_img(22, 22)
			_box(img, 0, 0, 22, 22, Color("5c3d2e"), out)
			if opened:
				_box(img, 2, 2, 18, 18, Color("24171a"), out)
			else:
				_box(img, 2, 2, 18, 18, Color("7d5742"), out)
				_rect(img, 15, 9, 2, 4, Color("c9a255"))
			return img
		"magnet":
			return _from_ascii([
				"..oooooo..",
				".oRRRRRRo.",
				"oRRooooRRo",
				"oRRo..oRRo",
				"oRRo..oRRo",
				"oSSo..oSSo",
				"oSSo..oSSo",
				".oo....oo."
			], {"o": out, "R": Color("d94545"), "S": Color("cfd8e3")})
		"paperclip":
			return _from_ascii([
				".ooooo..",
				"oSSSSSo.",
				"oSoooSo.",
				"oSo.oSo.",
				"oSSooSo.",
				".ooooo.."
			], {"o": out, "S": Color("d0dbe8")})
		"metal_pin":
			return _from_ascii([
				"..ooo...",
				".oRRRo..",
				"..ooo...",
				"...S....",
				"...S....",
				"...S...."
			], {"o": out, "R": Color("e0584f"), "S": Color("dce6f2")})
		"washer":
			return _from_ascii([
				".ooooo..",
				"oSSSSSo.",
				"oSoooSo.",
				"oSoooSo.",
				"oSSSSSo.",
				".ooooo.."
			], {"o": out, "S": Color("b8c4d4")})
		"wood_button":
			return _from_ascii([
				".oooo.",
				"oWWWWo",
				"oWwwWo",
				".oooo."
			], {"o": out, "W": Color("9c6a44"), "w": Color("6e472b")})
		"window_closed", "window_open":
			var opened := id == "window_open"
			var img := _new_img(48, 56)
			_box(img, 0, 0, 48, 56, Color("7d5136"), out)
			# Dusk sky
			_box(img, 4, 4, 40, 48, Color("2e3a59"), out)
			_rect(img, 5, 28, 38, 23, Color("44527a"))
			_px(img, 12, 10, Color("f7e8a4"))
			_px(img, 34, 14, Color("f7e8a4"))
			_px(img, 24, 8, Color("f7e8a4"))
			if not opened:
				_rect(img, 23, 4, 2, 48, Color("7d5136"))
				_rect(img, 4, 27, 40, 2, Color("7d5136"))
				_rect(img, 8, 8, 2, 14, Color("9ec5e8"))
			else:
				_box(img, 4, 4, 12, 48, Color("8a5a3d"), out)
			return img
		"curtain_closed", "curtain_open":
			var opened := id == "curtain_open"
			var img := _new_img(52, 60)
			_box(img, 0, 0, 52, 4, Color("4a3228"), out)
			if opened:
				_box(img, 0, 4, 10, 54, Color("b04e4b"), out)
				_box(img, 42, 4, 10, 54, Color("b04e4b"), out)
			else:
				_box(img, 2, 4, 24, 54, Color("b04e4b"), out)
				_box(img, 26, 4, 24, 54, Color("9e4240"), out)
				for x in [8, 16, 34, 42]:
					_rect(img, x, 6, 2, 50, Color("803230"))
			return img
		"fan_off", "fan_on":
			var on := id == "fan_on"
			var img := _new_img(20, 24)
			_box(img, 4, 19, 12, 5, Color("4d5d6e"), out)
			_box(img, 8, 13, 4, 7, Color("6c7f94"), out)
			_box(img, 2, 1, 16, 14, Color("859bb3"), out)
			_box(img, 4, 3, 12, 10, Color("2c3742"), out)
			var blade_col := Color("a6e3e9") if on else Color("cfd8e3")
			_rect(img, 9, 4, 2, 8, blade_col)
			_rect(img, 6, 7, 8, 2, blade_col)
			return img
		"pinwheel":
			var img := _new_img(16, 22)
			_rect(img, 7, 10, 2, 12, Color("8c5b3c"))
			_box(img, 3, 2, 10, 10, Color("f0d55b"), out)
			_rect(img, 4, 3, 4, 4, Color("e05d53"))
			_rect(img, 8, 7, 4, 4, Color("5698c4"))
			_rect(img, 7, 6, 2, 2, out)
			return img
		"paper":
			var img := _new_img(10, 8)
			_box(img, 0, 1, 10, 6, Color("f5efe0"), out)
			_rect(img, 2, 3, 6, 1, Color("9aa4b2"))
			return img
		"latch_off", "latch_on":
			var on := id == "latch_on"
			var img := _new_img(18, 20)
			_box(img, 0, 0, 18, 20, Color("57606f"), out)
			_box(img, 3, 3, 12, 14, Color("373f4a"), out)
			_rect(img, 6, 6, 6, 8, Color("7bed9f") if on else Color("a4b0be"))
			return img
		"door_closed", "door_open":
			var opened := id == "door_open"
			var img := _new_img(40, 82)
			_box(img, 0, 0, 40, 82, Color("5c3924"), out)
			if opened:
				_box(img, 4, 4, 32, 78, Color("ffe7a3"), out)
				_box(img, 4, 4, 10, 78, Color("7a4c30"), out)
			else:
				_box(img, 4, 4, 32, 78, Color("855336"), out)
				_box(img, 8, 10, 24, 26, Color("6e432a"), out)
				_box(img, 8, 42, 24, 30, Color("6e432a"), out)
				_box(img, 8, 37, 6, 6, Color("e8c252"), out)
			return img
	return _new_img(16, 16, Color("ff00ff"))

static func _build_player(id: String, carrying: bool) -> Image:
	var out := Color("1c161d")
	var img := _new_img(18, 28)
	# Hair & head
	_box(img, 4, 1, 10, 9, Color("f2c7a5"), out)
	_box(img, 4, 0, 10, 4, Color("4a312c"), out)
	_px(img, 4, 4, Color("4a312c"))
	_px(img, 11, 5, out) # eye
	_px(img, 11, 6, out)
	# Scarf / collar
	_rect(img, 5, 9, 8, 2, Color("d45b4e"))
	# Torso (cozy sweater)
	_box(img, 4, 10, 10, 9, Color("4f7fa3"), out)
	# Arms
	if carrying:
		_box(img, 2, 5, 3, 7, Color("4f7fa3"), out)
		_box(img, 13, 5, 3, 7, Color("4f7fa3"), out)
	else:
		_box(img, 2, 11, 3, 6, Color("4f7fa3"), out)
		_box(img, 13, 11, 3, 6, Color("4f7fa3"), out)
	# Legs
	if id.ends_with("walk1"):
		_box(img, 3, 19, 4, 9, Color("3b3d54"), out)
		_box(img, 11, 19, 4, 7, Color("3b3d54"), out)
	elif id.ends_with("walk2"):
		_box(img, 5, 19, 4, 7, Color("3b3d54"), out)
		_box(img, 9, 19, 4, 9, Color("3b3d54"), out)
	elif id == "player_jump":
		_box(img, 4, 19, 4, 6, Color("3b3d54"), out)
		_box(img, 10, 19, 4, 6, Color("3b3d54"), out)
	else:
		_box(img, 4, 19, 4, 9, Color("3b3d54"), out)
		_box(img, 10, 19, 4, 9, Color("3b3d54"), out)
	return img
