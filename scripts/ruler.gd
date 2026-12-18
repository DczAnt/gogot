extends Node2D

# 调试像素尺子：世界坐标网格+坐标标注，F3 或 --ruler 开关
var font: Font
var on := false

func _ready() -> void:
	font = load("res://assets/fonts/kuaile.ttf")
	on = OS.get_cmdline_user_args().has("--ruler")  # 默认关，F3/--ruler 开
	z_index = 100

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_F3:
		on = not on
		queue_redraw()

func _process(_d: float) -> void:
	if on:
		queue_redraw()

func _draw() -> void:
	if not on:
		return
	var vp := get_viewport()
	var inv := vp.get_canvas_transform().affine_inverse()
	var tl := inv * Vector2.ZERO
	var br := inv * Vector2(vp.get_visible_rect().size)
	var step := 32
	var col := Color(1, 0.2, 0.2, 0.5)
	var x := int(tl.x / step) * step
	while x <= br.x:
		draw_line(Vector2(x, tl.y), Vector2(x, br.y), col, 1.0)
		x += step
	var y := int(tl.y / step) * step
	while y <= br.y:
		draw_line(Vector2(tl.x, y), Vector2(br.x, y), col, 1.0)
		y += step
	var lx := int(tl.x / 256) * 256
	while lx <= br.x:
		draw_string(font, Vector2(lx + 2, tl.y + 14), str(lx), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 0, 0.9))
		lx += 256
	var ly := int(tl.y / 256) * 256
	while ly <= br.y:
		draw_string(font, Vector2(tl.x + 2, ly + 12), str(ly), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 0, 0.9))
		ly += 256