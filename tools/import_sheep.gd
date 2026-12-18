extends SceneTree

# 抠品红底(#FF00FF) -> 裁切 -> 归一化到 32x24 居中，存 assets/anim/
const W := 32
const H := 24

const FRAMES := ["sheep_walk_1", "sheep_walk_2", "sheep_walk_3", "sheep_walk_4",
	"sheep_graze_1", "sheep_graze_2", "sheep_wool_1", "sheep_wool_2", "sheep_wool_3"]

func _initialize():
	DirAccess.make_dir_recursive_absolute("res://assets/anim")
	for name in FRAMES:
		_proc(name)
	print("SHEEP done")
	quit()

func _proc(name: String) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		push_warning("SHEEP missing ", name)
		return
	var w := img.get_width()
	var h := img.get_height()
	var keyed := Image.create(w, h, false, Image.FORMAT_RGBA8)
	keyed.fill(Color(0, 0, 0, 0))
	var minx := w
	var miny := h
	var maxx := -1
	var maxy := -1
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			if _is_magenta(c):
				continue
			keyed.set_pixel(x, y, c)
			if x < minx: minx = x
			if x > maxx: maxx = x
			if y < miny: miny = y
			if y > maxy: maxy = y
	if maxx < 0:
		return
	var crop := keyed.get_region(Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1))
	var s: float = min(float(W) / float(crop.get_width()), float(H) / float(crop.get_height()))
	var tw: int = max(1, int(float(crop.get_width()) * s))
	var th: int = max(1, int(float(crop.get_height()) * s))
	var small := _downsample(crop, tw, th)
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	_blit_center(out, small)
	out.save_png("res://assets/anim/%s.png" % name)
	print("SHEEP ", name, " ", tw, "x", th)

func _is_magenta(c: Color) -> bool:
	return c.r > 0.7 and c.b > 0.7 and c.g < 0.4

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