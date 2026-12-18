extends SceneTree

# 处理 UI 图标：抠品红底 -> 裁切 -> 降采样，存 assets/ui/
const ICONS := {
	"icon_coin": 32, "icon_sheep": 32, "icon_arrow": 32, "icon_season": 48, "grass_bar": 48,
}
const NOKEY := {"ui_button": 96, "ui_panel": 96}

func _initialize():
	DirAccess.make_dir_recursive_absolute("res://assets/ui")
	for name in ICONS:
		_proc(name, int(ICONS[name]))
	for name in NOKEY:
		_copy(name, int(NOKEY[name]))
	print("UI done")
	quit()

func _copy(name: String, target: int) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		return
	_downsample(img, target, target).save_png("res://assets/ui/%s.png" % name)
	print("UI copy ", name)

func _proc(name: String, target: int) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		push_warning("UI missing ", name)
		return
	var w := img.get_width()
	var h := img.get_height()
	var bg := _corner_avg(img)
	var keyed := Image.create(w, h, false, Image.FORMAT_RGBA8)
	keyed.fill(Color(0, 0, 0, 0))
	var minx := w
	var miny := h
	var maxx := -1
	var maxy := -1
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if _dist(c, bg) < 0.5:
				continue
			keyed.set_pixel(x, y, c)
			if x < minx: minx = x
			if x > maxx: maxx = x
			if y < miny: miny = y
			if y > maxy: maxy = y
	if maxx < 0:
		return
	var crop := keyed.get_region(Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1))
	var s: float = float(target) / max(float(crop.get_width()), float(crop.get_height()))
	var tw: int = max(1, int(float(crop.get_width()) * s))
	var th: int = max(1, int(float(crop.get_height()) * s))
	var out := _downsample(crop, tw, th)
	out.save_png("res://assets/ui/%s.png" % name)
	print("UI ", name, " ", tw, "x", th)

func _corner_avg(img: Image) -> Color:
	var pts := [Vector2i(2, 2), Vector2i(img.get_width() - 3, 2), Vector2i(2, img.get_height() - 3), Vector2i(img.get_width() - 3, img.get_height() - 3)]
	var acc := Color(0, 0, 0, 0)
	for p in pts:
		acc += img.get_pixel(p.x, p.y)
	return Color(acc.r / 4.0, acc.g / 4.0, acc.b / 4.0, 1.0)

func _dist(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)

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