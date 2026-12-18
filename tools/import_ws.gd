extends SceneTree

# 导入饮水槽/遮雨棚：裁透明边界框+降采样
const ITEMS := {
	"water_c": 44, "water_b": 44, "water_a": 44, "water_s": 44,
	"shelter_c": 64, "shelter_b": 64, "shelter_a": 64, "shelter_s": 64,
}

func _initialize():
	for name in ITEMS:
		_proc(name, int(ITEMS[name]))
	print("WS done")
	quit()

func _proc(name: String, h: int) -> void:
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
	var tw: int = maxi(1, int(round(float(h) * float(cw) / float(ch))))
	_down(cropped, tw, h).save_png("res://assets/props/%s.png" % name)
	print("WS ", name, " ", tw, "x", h)

func _down(img: Image, tw: int, th: int) -> Image:
	var sw := img.get_width()
	var sh := img.get_height()
	var o := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	for ty in range(th):
		for tx in range(tw):
			var sx := int(float(tx) * float(sw) / float(tw))
			var sy := int(float(ty) * float(sh) / float(th))
			if sx >= sw: sx = sw - 1
			if sy >= sh: sy = sh - 1
			o.set_pixel(tx, ty, img.get_pixel(sx, sy))
	return o