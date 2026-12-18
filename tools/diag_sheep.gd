extends SceneTree

func _initialize():
	var fn := "sheep_a7.png"
	var img := Image.load_from_file("res://assets/props/" + fn)
	if img == null:
		print("DIAG no img")
		quit()
		return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	print("DIAG ", fn, " size=", w, "x", h)
	# 打印角落与中心
	print("DIAG corner=", img.get_pixel(0, 0))
	print("DIAG midtop=", img.get_pixel(w / 2, 2))
	print("DIAG center=", img.get_pixel(w / 2, h / 2))
	# 统计透明/不透明
	var opaque := 0
	var trans := 0
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.5:
				opaque += 1
			else:
				trans += 1
	print("DIAG opaque=", opaque, " trans=", trans)
	quit()