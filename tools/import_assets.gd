extends SceneTree

# 把 raw_assets 的 AI 图块处理成 4x3 图集（与 build_world 的 ATLAS 顺序一致）
# 地面类：直接降采样到 32；道具类：抠米白底 -> 裁切 -> 适配 32 -> 居中
const T := 32
const ORDER := ["grass","grass2","dirt","sand","water","path","stone","tree","rock","house","flower","bush"]
const GROUND := ["grass","grass2","dirt","sand","water","path","stone"]
const KEY_THRESHOLD := 0.16

func _initialize():
	var atlas := Image.create(T * 4, T * 3, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))
	for i in range(ORDER.size()):
		var name: String = ORDER[i]
		var tile := _load_tile(name)
		var cell := Vector2i(i % 4, int(i / 4))
		_blit(atlas, tile, Vector2i(cell.x * T, cell.y * T))
	var err := atlas.save_png("res://assets/tiles/tileset_atlas.png")
	print("IMPORT atlas err=", err)
	_make_player()
	quit()

func _make_player() -> void:
	var img := Image.load_from_file("res://raw_assets/player.png")
	if img == null:
		push_warning("IMPORT player missing")
		return
	var keyed := _key(img)
	var crop := _crop(keyed)
	if crop == null:
		return
	# 缩放到高 48、宽不超过 32，保持比例
	var s: float = 48.0 / float(crop.get_height())
	var tw: int = max(1, int(float(crop.get_width()) * s))
	if tw > T:
		s = float(T) / float(crop.get_width())
		tw = T
	var th: int = max(1, int(float(crop.get_height()) * s))
	var small := _downsample(crop, tw, th)
	var out := Image.create(T, 48, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	_blit_center(out, small)
	var perr := out.save_png("res://assets/player/player.png")
	print("IMPORT player err=", perr, " size=", tw, "x", th)

func _load_tile(name: String) -> Image:
	var img := Image.load_from_file("res://raw_assets/tile_%s.png" % name)
	if img == null:
		push_warning("IMPORT missing ", name)
		var blank := Image.create(T, T, false, Image.FORMAT_RGBA8)
		blank.fill(Color.MAGENTA)
		return blank
	if GROUND.has(name):
		return _downsample(img, T, T)
	var keyed := _key(img)
	var crop := _crop(keyed)
	if crop == null:
		return _downsample(img, T, T)
	var s: float = min(float(T) / float(crop.get_width()), float(T) / float(crop.get_height()))
	var tw: int = max(1, int(crop.get_width() * s))
	var th: int = max(1, int(crop.get_height() * s))
	var small := _downsample(crop, tw, th)
	var out := Image.create(T, T, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	_blit_center(out, small)
	return out

func _key(img: Image) -> Image:
	var bg := _corner_avg(img)
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if _dist(c, bg) < KEY_THRESHOLD:
				continue
			out.set_pixel(x, y, c)
	return out

func _corner_avg(img: Image) -> Color:
	var pts := [Vector2i(2, 2), Vector2i(img.get_width() - 3, 2), Vector2i(2, img.get_height() - 3), Vector2i(img.get_width() - 3, img.get_height() - 3)]
	var acc := Color(0, 0, 0, 0)
	for p in pts:
		acc += img.get_pixel(p.x, p.y)
	return Color(acc.r / 4.0, acc.g / 4.0, acc.b / 4.0, 1.0)

func _dist(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)

func _crop(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var minx := w
	var miny := h
	var maxx := -1
	var maxy := -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.05:
				if x < minx: minx = x
				if x > maxx: maxx = x
				if y < miny: miny = y
				if y > maxy: maxy = y
	if maxx < 0:
		return null
	return img.get_region(Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1))

func _downsample(img: Image, tw: int, th: int) -> Image:
	var sw := img.get_width()
	var sh := img.get_height()
	var out := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	for ty in range(th):
		for tx in range(tw):
			var sx := int(float(tx) * float(sw) / float(tw))
			var sy := int(float(ty) * float(sh) / float(th))
			if sx >= sw: sx = sw - 1
			if sy >= sh: sy = sh - 1
			out.set_pixel(tx, ty, img.get_pixel(sx, sy))
	return out

func _blit(dst: Image, src: Image, at: Vector2i) -> void:
	for y in range(src.get_height()):
		for x in range(src.get_width()):
			dst.set_pixel(at.x + x, at.y + y, src.get_pixel(x, y))

func _blit_center(dst: Image, src: Image) -> void:
	var ox := int((dst.get_width() - src.get_width()) / 2)
	var oy := int((dst.get_height() - src.get_height()) / 2)
	_blit(dst, src, Vector2i(ox, oy))