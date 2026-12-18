extends SceneTree

# 定向修复带方形背景的羊：全局去除背景色（不只边缘连通）
const NUMS := [7, 17, 23, 25, 31, 33, 37, 39, 40, 42, 45, 53, 60]

func _initialize():
	var fixed := 0
	for n in NUMS:
		var ti: int = (n - 1) / 16
		var i: int = (n - 1) % 16
		var fn := "sheep_%s%d.png" % ["cbas"[ti], i + 1]
		var path := "res://assets/props/" + fn
		var img := Image.load_from_file(path)
		if img == null:
			print("SHEEP2 miss ", fn)
			continue
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		var bg := img.get_pixel(0, 0)
		# 全局清除浅色低饱和背景（方框）
		var rem := 0
		for y in range(h):
			for x in range(w):
				var c := img.get_pixel(x, y)
				var lum := (c.r + c.g + c.b) / 3.0
				var sat := maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
				if lum > 0.7 and sat < 0.25:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
					rem += 1
		if rem > 0:
			img.save_png(path)
			fixed += 1
		print("SHEEP2 ", fn, " removed=", rem)
	print("SHEEP2 fixed=", fixed)
	quit()