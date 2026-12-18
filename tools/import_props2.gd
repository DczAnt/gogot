extends SceneTree

# 处理新围栏/饮水/树/花/标识牌：抠白底+绿点，降采样进 assets/props
const JOBS := {
	"fence_ring": 512,
	"fence_ring_stone": 512,
	"fence_ring_iron": 512,
	"water_trough": 256,
	"tree_pixel": 128,
	"flower_pixel": 96,
	"sign_board": 128,
}

func _initialize():
	for name in JOBS:
		_proc(name, int(JOBS[name]))
	print("PROPS2 done")
	quit()

func _proc(name: String, target: int) -> void:
	var img := Image.load_from_file("res://raw_assets/%s.png" % name)
	if img == null:
		print("MISS ", name)
		return
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if _is_white(c) or _is_green(c):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	_downsample(img, target, target).save_png("res://assets/props/%s.png" % name)
	print("PROPS2 ", name)

func _is_white(c: Color) -> bool:
	return c.r > 0.88 and c.g > 0.88 and c.b > 0.88

func _is_green(c: Color) -> bool:
	return c.g > 0.5 and c.g > c.r + 0.15 and c.g > c.b + 0.15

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