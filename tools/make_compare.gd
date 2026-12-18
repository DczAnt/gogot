extends SceneTree

# 把下载的 Kenney 单块图块拼成对比 contact sheet（放大 3 倍 + 棋盘格底）
const PACKS := ["Tiny Farm", "Tiny Dungeon"]
const COLS := 8
const SCALE := 3
const COUNT := 48

func _initialize():
	for pack in PACKS:
		_make_sheet(pack)
	print("CMP done")
	quit()

func _make_sheet(pack: String) -> void:
	var dir := "res://compare/" + pack
	var files: Array = []
	for i in range(COUNT):
		var path := dir + "/tile_%04d.png" % i
		if FileAccess.file_exists(path):
			files.append(path)
	if files.is_empty():
		print("CMP no files ", pack)
		return
	var first := Image.load_from_file(files[0])
	var tw := first.get_width()
	var th := first.get_height()
	var rows := int(ceil(float(files.size()) / float(COLS)))
	var sheet := Image.create(COLS * tw * SCALE, rows * th * SCALE, false, Image.FORMAT_RGBA8)
	for y in range(sheet.get_height()):
		for x in range(sheet.get_width()):
			var bg := Color(0.45, 0.45, 0.45) if ((x / 8) + (y / 8)) % 2 == 0 else Color(0.55, 0.55, 0.55)
			sheet.set_pixel(x, y, bg)
	for idx in range(files.size()):
		var img := Image.load_from_file(files[idx])
		var cx := idx % COLS
		var cy := int(idx / COLS)
		for ty in range(th):
			for tx in range(tw):
				var col := img.get_pixel(tx, ty)
				if col.a < 0.05:
					continue
				for sy in range(SCALE):
					for sx in range(SCALE):
						sheet.set_pixel(cx * tw * SCALE + tx * SCALE + sx, cy * th * SCALE + ty * SCALE + sy, col)
	var out := "res://compare/" + pack.replace(" ", "_") + "_sheet.png"
	sheet.save_png(out)
	print("CMP saved ", out, " size=", sheet.get_width(), "x", sheet.get_height())