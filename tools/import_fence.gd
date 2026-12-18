extends SceneTree

# 重新处理围栏：抠品红底、裁剪到内容、降采样，生成可用横栏贴图
const NAMES := ["fence_wood", "fence_stone", "fence_iron"]

func _initialize():
	for name in NAMES:
		_proc(name)
	print("FENCE done")
	quit()

func _proc(name: String) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		print("MISS ", name)
		return
	# 抠品红
	var minx := 1e9
	var miny := 1e9
	var maxx := -1e9
	var maxy := -1e9
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.r > 0.6 and c.b > 0.6 and c.g < 0.35:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				if x < minx: minx = x
				if x > maxx: maxx = x
				if y < miny: miny = y
				if y > maxy: maxy = y
	if maxx < 0:
		return
	var cropped := img.get_region(Rect2i(int(minx), int(miny), int(maxx - minx) + 1, int(maxy - miny) + 1))
	var tw := 128
	var th: int = max(1, int(float(tw) * float(cropped.get_height()) / float(cropped.get_width())))
	var out := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	for ty in range(th):
		for tx in range(tw):
			var sx := int(float(tx) * float(cropped.get_width()) / float(tw))
			var sy := int(float(ty) * float(cropped.get_height()) / float(th))
			if sx >= cropped.get_width(): sx = cropped.get_width() - 1
			if sy >= cropped.get_height(): sy = cropped.get_height() - 1
			out.set_pixel(tx, ty, cropped.get_pixel(sx, sy))
	out.save_png("res://assets/props/%s.png" % name)
	print("FENCE ", name, " ", tw, "x", th)