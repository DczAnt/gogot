extends RefCounted

# 共享 UI 样式工具（主流农场/治愈系风格：圆润、高对比、动作着色、柔和投影）
const GREEN := Color(0.40, 0.64, 0.28)
const AMBER := Color(0.83, 0.60, 0.22)
const BROWN := Color(0.50, 0.32, 0.15)
const PARCH := Color(0.96, 0.91, 0.79)
const DARK := Color(0.15, 0.10, 0.06)
const CREAM := Color(0.98, 0.93, 0.80)

static func flat(fill: Color, radius: int = 10, shadow: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(radius)
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.25)
		sb.shadow_size = 4
		sb.shadow_offset = Vector2(0, 3)
	return sb

static func btn(fill: Color) -> Dictionary:
	return {
		"normal": flat(fill, 12),
		"hover": flat(fill.lightened(0.12), 12),
		"pressed": flat(fill.darkened(0.15), 12),
	}

static func apply_btn(b: Button, fill: Color, font: Font, size: int, text_color: Color = Color(1, 1, 1)) -> void:
	var st: Dictionary = btn(fill)
	for k in st.keys():
		st[k].border_color = fill.darkened(0.35)
		st[k].set_border_width_all(2)
	b.add_theme_stylebox_override("normal", st.normal)
	b.add_theme_stylebox_override("hover", st.hover)
	b.add_theme_stylebox_override("pressed", st.pressed)
	b.add_theme_stylebox_override("focus", st.normal)
	if font != null:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_color_override("font_focus_color", text_color)

static func panel_sb(fill: Color, border: Color, bw: int = 4, radius: int = 14) -> StyleBoxFlat:
	var sb := flat(fill, radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	return sb