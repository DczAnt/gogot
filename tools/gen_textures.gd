extends SceneTree

# 程序化生成占位像素素材（验证用，无需外部图片）
# 输出：
#   assets/tiles/tileset_atlas.png  32px 图块图集（4 列 x 3 行）
#   assets/player/player.png        32x48 玩家
#   assets/bg/mountains.png         远景山脉（视差用）

const T := 32

func _initialize():
	_ensure("res://assets/tiles")
	_make_tileset()
	_make_player()
	_make_background()
	print("GEN done")
	quit()

func _ensure(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path)

func _atlas_index(name: String) -> Vector2i:
	var order := ["grass", "grass2", "dirt", "sand", "water", "path", "stone", "tree", "rock", "house", "flower", "bush"]
	var i := order.find(name)
	return Vector2i(i % 4, int(i / 4))

func _cell_origin(name: String) -> Vector2i:
	var c := _atlas_index(name)
	return Vector2i(c.x * T, c.y * T)

# 手动按系数缩放 RGB 制造明暗（Color.lightened 是向白色插值，不能当亮度乘数用）
func _mul(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0), clampf(c.b * f, 0.0, 1.0), c.a)

func _noise01(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) ^ 0x5bf03635
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0

func _make_tileset() -> void:
	var cols := 4
	var rows := 3
	var img := Image.create(cols * T, rows * T, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw_tile(img, "grass", Color(0.36, 0.62, 0.28))
	_draw_tile(img, "grass2", Color(0.30, 0.55, 0.24))
	_draw_tile(img, "dirt", Color(0.55, 0.40, 0.26))
	_draw_tile(img, "sand", Color(0.86, 0.78, 0.55))
	_draw_tile(img, "water", Color(0.25, 0.50, 0.85))
	_draw_tile(img, "path", Color(0.72, 0.62, 0.45))
	_draw_tile(img, "stone", Color(0.55, 0.55, 0.58))
	_draw_tree(img)
	_draw_rock(img)
	_draw_house(img)
	_draw_flower(img)
	_draw_bush(img)
	var err := img.save_png("res://assets/tiles/tileset_atlas.png")
	print("tileset save err=", err)

func _draw_tile(img: Image, name: String, base: Color) -> void:
	var o := _cell_origin(name)
	for y in range(T):
		for x in range(T):
			var n := _noise01(o.x + x, o.y + y)
			var c := _mul(base, 1.0 + (n - 0.5) * 0.25)
			img.set_pixel(o.x + x, o.y + y, c)
	if name == "water":
		for x in range(T):
			if (x / 4) % 2 == 0:
				img.set_pixel(o.x + x, o.y + 8, _mul(base, 1.6))
				img.set_pixel(o.x + x, o.y + 20, _mul(base, 1.4))

func _draw_tree(img: Image) -> void:
	var o := _cell_origin("tree")
	for y in range(T):
		for x in range(T):
			var cx := x - 16
			var cy := y - 12
			if cx * cx + (cy + 2) * (cy + 2) < 100:
				img.set_pixel(o.x + x, o.y + y, Color(0.20, 0.45, 0.20))
	for y in range(18, 30):
		img.set_pixel(o.x + 15, o.y + y, Color(0.45, 0.30, 0.18))
		img.set_pixel(o.x + 16, o.y + y, Color(0.40, 0.26, 0.15))

func _draw_rock(img: Image) -> void:
	var o := _cell_origin("rock")
	for y in range(T):
		for x in range(T):
			var cx := x - 16
			var cy := y - 20
			if cx * cx + cy * cy < 90:
				img.set_pixel(o.x + x, o.y + y, Color(0.5, 0.5, 0.53))

func _draw_house(img: Image) -> void:
	var o := _cell_origin("house")
	for y in range(12, 30):
		for x in range(4, 28):
			img.set_pixel(o.x + x, o.y + y, Color(0.80, 0.70, 0.55))
	for y in range(4, 13):
		var half := int((y - 4) * 1.6) + 2
		for x in range(16 - half, 16 + half):
			img.set_pixel(o.x + x, o.y + y, Color(0.65, 0.25, 0.20))
	for y in range(20, 30):
		for x in range(13, 19):
			img.set_pixel(o.x + x, o.y + y, Color(0.40, 0.26, 0.15))

func _draw_flower(img: Image) -> void:
	var o := _cell_origin("flower")
	for y in range(16, 30):
		img.set_pixel(o.x + 16, o.y + y, Color(0.25, 0.5, 0.2))
	for y in range(10, 17):
		for x in range(12, 21):
			var cx := x - 16
			var cy := y - 13
			if cx * cx + cy * cy < 12:
				img.set_pixel(o.x + x, o.y + y, Color(0.95, 0.75, 0.30))

func _draw_bush(img: Image) -> void:
	var o := _cell_origin("bush")
	for y in range(T):
		for x in range(T):
			var cx := x - 16
			var cy := y - 22
			if cx * cx + (cy + 4) * (cy + 4) < 80:
				img.set_pixel(o.x + x, o.y + y, Color(0.22, 0.50, 0.22))

func _make_player() -> void:
	_ensure("res://assets/player")
	var img := Image.create(32, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(4, 16):
		for x in range(10, 22):
			img.set_pixel(x, y, Color(0.95, 0.80, 0.65))
	for y in range(16, 34):
		for x in range(8, 24):
			img.set_pixel(x, y, Color(0.30, 0.45, 0.80))
	for y in range(34, 46):
		for x in range(10, 15):
			img.set_pixel(x, y, Color(0.25, 0.25, 0.30))
		for x in range(17, 22):
			img.set_pixel(x, y, Color(0.25, 0.25, 0.30))
	img.set_pixel(13, 9, Color(0.1, 0.1, 0.1))
	img.set_pixel(19, 9, Color(0.1, 0.1, 0.1))
	var err := img.save_png("res://assets/player/player.png")
	print("player save err=", err)

func _make_background() -> void:
	_ensure("res://assets/bg")
	var w := 512
	var h := 160
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(w):
		var ridge1 := int(60 + 30.0 * sin(x * 0.02) + 15.0 * sin(x * 0.05))
		var ridge2 := int(100 + 20.0 * sin(x * 0.03 + 1.0))
		for y in range(ridge1, h):
			img.set_pixel(x, y, Color(0.45, 0.50, 0.62, 0.9))
		for y in range(ridge2, h):
			img.set_pixel(x, y, Color(0.35, 0.40, 0.52, 0.9))
	var err := img.save_png("res://assets/bg/mountains.png")
	print("bg save err=", err)