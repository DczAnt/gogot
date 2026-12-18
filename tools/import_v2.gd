extends SceneTree

# 处理 V2 新素材：抠米白底 -> 裁切 -> 降采样到目标尺寸，存 assets/props/
# 另从 sheep_walk 4x4 网格中取第一只羊做静态精灵 sheep_static。
const KEY_THRESHOLD := 0.16

const PROPS := {
	"fence_wood": 32, "fence_stone": 32, "fence_iron": 32, "gate": 32,
	"sign_post": 32, "scarecrow": 32,
	"barn": 96, "market_stall": 64, "hay_shed": 64, "well": 48, "water_tower": 64,
}

func _initialize():
	DirAccess.make_dir_recursive_absolute("res://assets/props")
	for name in PROPS:
		_proc_one(name, int(PROPS[name]))
	_make_sheep_static()
	print("V2 done")
	quit()

func _proc_one(name: String, target: int) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		push_warning("V2 missing ", name)
		return
	var keyed := _key(img)
	var crop := _crop(keyed)
	if crop == null:
		return
	var s: float = min(float(target) / float(crop.get_width()), float(target) / float(crop.get_height()))
	var tw: int = max(1, int(float(crop.get_width()) * s))
	var th: int = max(1, int(float(crop.get_height()) * s))
	var small := _downsample(crop, tw, th)
	var out := Image.create(target, target, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	_blit_center(out, small)
	out.save_png("res://assets/props/%s.png" % name)
	print("V2 prop ", name, " ", tw, "x", th)

func _make_sheep_static() -> void:
	var img := Image.load_from_file("res://raw_assets/sheep_walk.png")
	if img == null:
		return
	# 取左上第一只羊：第一行第一列单元格中心区域
	var cell := 256
	var region := img.get_region(Rect2i(0, 0, cell, cell))
	var keyed := _key(region)
	var crop := _crop(keyed)
	if crop == null:
		return
	var s: float = 32.0 / max(float(crop.get_width()), float(crop.get_height()))
	var tw: int = max(1, int(float(crop.get_width()) * s))
	var th: int = max(1, int(float(crop.get_height()) * s))
	var small := _downsample(crop, tw, th)
	var out := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	_blit_center(out, small)
	out.save_png("res://assets/props/sheep_static.png")
	print("V2 sheep_static ", tw, "x", th)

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

func _blit_center(dst: Image, src: Image) -> void:
	var ox := int((dst.get_width() - src.get_width()) / 2)
	var oy := int((dst.get_height() - src.get_height()) / 2)
	for y in range(src.get_height()):
		for x in range(src.get_width()):
			dst.set_pixel(ox + x, oy + y, src.get_pixel(x, y))