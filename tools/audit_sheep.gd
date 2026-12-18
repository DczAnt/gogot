extends SceneTree

# 审计所有羊素材：统计不透明像素，识别形状丢失/不合格的
func _initialize():
	var dir := DirAccess.open("res://assets/props")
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
	var bad := []
	for f in names:
		var img := Image.load_from_file("res://assets/props/" + f)
		if img == null:
			bad.append(f + ":null")
			continue
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		var op := 0
		for y in range(h):
			for x in range(w):
				if img.get_pixel(x, y).a > 0.5:
					op += 1
		var total := w * h
		# 健康羊应占一定比例；过少=形状丢失
		var ratio := float(op) / float(total)
		if ratio < 0.06:
			bad.append("%s op=%d ratio=%.2f" % [f, op, ratio])
	print("AUDIT total=", names.size(), " bad=", bad.size())
	for b in bad:
		print("AUDIT bad ", b)
	quit()