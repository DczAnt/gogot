extends SceneTree

# 装饰素材降采样到小尺寸（尺寸层级：草<花<丛<树，参考羊32x24）
const DECOR := {
	"decor_grass": 24,
	"decor_flower": 28,
	"decor_bush": 40,
	"decor_tree": 64,
}

func _initialize():
	for name in DECOR:
		_proc(name, int(DECOR[name]))
	print("DECOR done")
	quit()

func _proc(name: String, target: int) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		print("MISS ", name)
		return
	# 抠白底
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.r > 0.9 and c.g > 0.9 and c.b > 0.9:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	# 裁到内容边界框（去留白）
	var minx := 1e9
	var miny := 1e9
	var maxx := -1e9
	var maxy := -1e9
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.1:
				if x < minx: minx = x
				if x > maxx: maxx = x
				if y < miny: miny = y
				if y > maxy: maxy = y
	if maxx < 0:
		return
	var cropped := img.get_region(Rect2i(int(minx), int(miny), int(maxx - minx) + 1, int(maxy - miny) + 1))
	var cw := cropped.get_width()
	var ch := cropped.get_height()
	var tw := target
	var th: int = maxi(1, int(round(float(target) * float(ch) / float(cw))))
	_downsample(cropped, tw, th).save_png("res://assets/props/%s.png" % name)
	print("DECOR ", name, " ", tw, "x", th)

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