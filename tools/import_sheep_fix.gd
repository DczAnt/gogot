extends SceneTree

# 导入修复羊素材：先降采样到96再抠白裁切，快速
const FILES := ["sheep_c1", "sheep_c7", "sheep_b1", "sheep_b7", "sheep_b15", "sheep_a7", "sheep_s10"]

func _initialize():
	for nm in FILES:
		var src := "res://raw_assets/%s.png" % nm
		var img := Image.load_from_file(src)
		if img == null:
			print("IMP miss ", nm)
			continue
		img.convert(Image.FORMAT_RGBA8)
		# 先降采样到<=96加速
		var w0 := img.get_width()
		var h0 := img.get_height()
		var s0: float = minf(1.0, 96.0 / float(maxi(w0, h0)))
		if s0 < 1.0:
			img.resize(int(w0 * s0), int(h0 * s0), Image.INTERPOLATE_NEAREST)
		var w := img.get_width()
		var h := img.get_height()
		var minx := w
		var miny := h
		var maxx := 0
		var maxy := 0
		for y in range(h):
			for x in range(w):
				var c := img.get_pixel(x, y)
				if c.r > 0.9 and c.g > 0.9 and c.b > 0.9:
					continue
				if x < minx: minx = x
				if x > maxx: maxx = x
				if y < miny: miny = y
				if y > maxy: maxy = y
		if maxx <= minx or maxy <= miny:
			print("IMP empty ", nm)
			continue
		var bw: int = maxx - minx + 1
		var bh: int = maxy - miny + 1
		var cropped: Image = img.get_region(Rect2i(minx, miny, bw, bh))
		for y in range(cropped.get_height()):
			for x in range(cropped.get_width()):
				var c: Color = cropped.get_pixel(x, y)
				if c.r > 0.9 and c.g > 0.9 and c.b > 0.9:
					cropped.set_pixel(x, y, Color(0, 0, 0, 0))
		var sc: float = minf(1.0, 64.0 / float(maxi(bw, bh)))
		if sc < 1.0:
			cropped.resize(int(bw * sc), int(bh * sc), Image.INTERPOLATE_NEAREST)
		cropped.save_png("res://assets/props/%s.png" % nm)
		print("IMP ok ", nm)
	print("IMP DONE")
	quit()