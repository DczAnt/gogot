extends SceneTree

# 给 ui_panel/ui_button 加圆角 + 把面板白色内芯换成羊皮纸纹理
const SIZE := 96
const R := 12

func _initialize():
	_process_ui("ui_panel", true)
	_process_ui("ui_button", false)
	print("ROUND done")
	quit()

func _process_ui(name: String, recolor: bool) -> void:
	var raw := Image.load_from_file("res://raw_assets/%s.png" % name)
	if raw == null:
		return
	var img := _downsample(raw, SIZE, SIZE)
	# 圆角：角外 alpha 置 0
	for y in range(SIZE):
		for x in range(SIZE):
			if _outside_round(x, y, R):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	# 羊皮纸内芯（替换近白）
	if recolor:
		for y in range(SIZE):
			for x in range(SIZE):
				var c := img.get_pixel(x, y)
				if c.a > 0.1 and c.r > 0.85 and c.g > 0.85 and c.b > 0.85:
					var n := _noise01(x, y)
					img.set_pixel(x, y, Color(0.88 + n * 0.06, 0.80 + n * 0.06, 0.62 + n * 0.05, 1.0))
	img.save_png("res://assets/ui/%s.png" % name)
	print("ROUND ", name)

func _outside_round(x: int, y: int, r: int) -> bool:
	# 四角半径 r 的圆角
	var cx := r
	var cy := r
	if x < r and y < r: cx = r - x; cy = r - y
	elif x >= SIZE - r and y < r: cx = x - (SIZE - r - 1); cy = r - y
	elif x < r and y >= SIZE - r: cx = r - x; cy = y - (SIZE - r - 1)
	elif x >= SIZE - r and y >= SIZE - r: cx = x - (SIZE - r - 1); cy = y - (SIZE - r - 1)
	else:
		return false
	return cx * cx + cy * cy > r * r

func _noise01(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) ^ 0x5bf03635
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0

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