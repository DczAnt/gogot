extends SceneTree

# 生成按钮贴图的 hover(亮)/pressed(暗) 调色变体，用于控件颜色变迁
func _initialize():
	_tint("ui_button", "ui_button_hover", 1.16)
	_tint("ui_button", "ui_button_press", 0.80)
	print("TINT done")
	quit()

func _tint(src: String, dst: String, f: float) -> void:
	var img := Image.load_from_file("res://assets/ui/%s.png" % src)
	if img == null:
		return
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			c.r = clampf(c.r * f, 0.0, 1.0)
			c.g = clampf(c.g * f, 0.0, 1.0)
			c.b = clampf(c.b * f, 0.0, 1.0)
			img.set_pixel(x, y, c)
	img.save_png("res://assets/ui/%s.png" % dst)
	print("TINT ", dst)