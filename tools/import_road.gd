extends SceneTree

# 把4种路面贴图降采样32并入 tileset_atlas 第4行
const ROADS := ["road_dirt", "road_stone", "road_brick", "road_marble"]

func _initialize():
	var base := Image.load_from_file("res://assets/tiles/tileset_atlas.png")
	if base == null:
		print("NO base")
		quit()
		return
	var bw := base.get_width()
	var bh := base.get_height()
	var out := Image.create(bw, bh + 32, false, Image.FORMAT_RGBA8)
	for y in range(bh):
		for x in range(bw):
			out.set_pixel(x, y, base.get_pixel(x, y))
	for i in range(ROADS.size()):
		var img := Image.load_from_file("res://raw_assets/%s.png" % ROADS[i])
		if img == null:
			continue
		var d32 := _down(img, 32, 32)
		out.blit_rect(d32, Rect2i(0, 0, 32, 32), Vector2i(i * 32, bh))
	out.save_png("res://assets/tiles/tileset_atlas.png")
	print("ROAD atlas ", bw, "x", bh + 32)
	quit()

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