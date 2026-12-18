extends SceneTree

# 批量导入64个羊品种：裁透明边界框+降采样到32高，存 assets/props/
const TIERS := ["c", "b", "a", "s"]
const H := 32

func _initialize():
	for t in TIERS:
		for i in range(1, 17):
			_proc("sheep_%s%d" % [t, i])
	print("SHEEP64 done")
	quit()

func _proc(name: String) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		print("MISS ", name)
		return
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
	var th := H
	var tw: int = maxi(1, int(round(float(H) * float(cw) / float(ch))))
	_down(cropped, tw, th).save_png("res://assets/props/%s.png" % name)
	print("SHEEP ", name, " ", tw, "x", th)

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