extends SceneTree

# 全面排查羊素材：以角落为背景色，flood-fill 去除连通背景（容差）
func _initialize():
	var dir := DirAccess.open("res://assets/props")
	if dir == null:
		print("SHEEP no dir")
		quit()
		return
	dir.list_dir_begin()
	var names := []
	while true:
		var f := dir.get_next()
		if f == "":
			break
		if f.begins_with("sheep_") and f.ends_with(".png"):
			names.append(f)
	dir.list_dir_end()
	names.sort()
	var checked := 0
	var fixed := 0
	for f in names:
		checked += 1
		var img := Image.load_from_file("res://assets/props/" + f)
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		var c0 := img.get_pixel(0, 0)
		# 背景色：角落不透明用角落色，否则用白
		var bg := Color(1, 1, 1, 1)
		if c0.a > 0.3:
			bg = c0
		var seen := {}
		var stack: Array = []
		for x in range(w):
			stack.append(Vector2i(x, 0))
			stack.append(Vector2i(x, h - 1))
		for y in range(h):
			stack.append(Vector2i(0, y))
			stack.append(Vector2i(w - 1, y))
		var removed := 0
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			var key := p.y * w + p.x
			if seen.has(key):
				continue
			seen[key] = true
			var c := img.get_pixel(p.x, p.y)
			var d := maxf(absf(c.r - bg.r), maxf(absf(c.g - bg.g), absf(c.b - bg.b)))
			if not (d < 0.2 and c.a > 0.25):
				continue
			img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
			removed += 1
			if p.x > 0: stack.append(p + Vector2i(-1, 0))
			if p.x < w - 1: stack.append(p + Vector2i(1, 0))
			if p.y > 0: stack.append(p + Vector2i(0, -1))
			if p.y < h - 1: stack.append(p + Vector2i(0, 1))
		# 边缘白毛清理（邻接透明的近白像素）
		for _pass in range(2):
			var to_clear := []
			for y in range(h):
				for x in range(w):
					var c := img.get_pixel(x, y)
					if c.a < 0.1:
						continue
					var lum := (c.r + c.g + c.b) / 3.0
					var sat := maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
					if lum > 0.8 and sat < 0.15:
						var touch := false
						for dd in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
							var nx := x + dd.x
							var ny := y + dd.y
							if nx < 0 or ny < 0 or nx >= w or ny >= h:
								continue
							if img.get_pixel(nx, ny).a < 0.1:
								touch = true
								break
						if touch:
							to_clear.append(Vector2i(x, y))
			for p in to_clear:
				img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
				removed += 1
			if to_clear.is_empty():
				break
		if removed > 0:
			img.save_png("res://assets/props/" + f)
			fixed += 1
	print("SHEEP checked=", checked, " fixed=", fixed)
	quit()