extends CanvasLayer

# 羊毛图鉴：卡牌风，拥有品种解锁对应卡，趣味介绍（统一羊皮纸风格）
const UI := preload("res://scripts/uikit.gd")
const TIER_NAME := ["普通", "优良", "稀有", "传奇"]
const TIER_COLOR := [Color(0.55, 0.6, 0.55), Color(0.7, 0.5, 0.3), Color(0.6, 0.4, 0.8), Color(0.95, 0.75, 0.2)]

var root: Control
var grid: GridContainer
var prog_l: Label

const NAMES := {
	0: ["白绵羊","灰绵羊","米白绵羊","奶油绵羊","淡黄绵羊","灰白绵羊","浅棕绵羊","脏白绵羊","黑斑绵羊","灰褐绵羊","米黄绵羊","乳白绵羊","烟灰绵羊","浅咖绵羊","白斑绵羊","暖白绵羊"],
	1: ["黑脸羊","黄脸羊","蓝面羊","棕绵羊","灰棕羊","红棕羊","黑白花","黄褐羊","深灰羊","肉桂羊","驼色羊","黑腿羊","棕腿羊","灰脸羊","褐背羊","奶咖羊"],
	2: ["棕卷羊","银灰羊","蓝白绵羊","深褐羊","紫灰羊","金棕羊","黑褐羊","栗色羊","灰蓝羊","深紫羊","红褐羊","墨绿羊","深棕羊","银白绵羊","炭灰羊","酱色羊"],
	3: ["安哥拉长毛","金色羊","大角羊","雪白卷羊","黑紫羊","白弯角羊","黑角金毛","长毛金羊","螺旋角羊","雪盲白羊","黑长毛羊","紫长毛羊","金角羊","白长毛角","黑金羊","银长毛羊"],
}
var FLAVOR := {
	0: ["牧场的老面孔，温吞吞地蹭你的裤脚。","爱睡懒觉，毛里总藏着三叶草。","毛色像刚烤好的面包，闻着就饿了。","据说它的毛可以拿来裱花。","黄昏时分最能伪装成一朵云。","总在换毛季和你玩失踪。","喜欢靠树站着，假装自己是一棵树。","打滚爱好者，干净是别人的事。","身上的斑点像被谁弹了墨汁。","走起路来像一团移动的云灰。","羊毛里混了点麦香。","小羊群里最白的那个，骄傲。","刚剪完毛有点自闭。","爱在咖啡渣堆里打滚（不是）。","白斑位置每次都变，神秘。","冬天抱起来像个小暖炉。"],
	1: ["黑脸是它的保护色，晚上省得找。","脸像抹了柠檬，酸酸甜甜。","蓝面品种，贵族气质（自封的）。","一身棕，像行走的太妃糖。","性格温和，就是有点社恐。","毛色红得发亮，晒过太阳的味道。","穿奶牛配色的羊，串味了。","秋叶色，落叶季最佳伪装。","乌云本云，内心有点闷。","自带肉桂味（心理作用）。","沙漠旅行团荣誉团员。","穿了黑丝袜，时尚单品。","腿部保养得很好。","脸色有点差，没睡好。","背影像披了一件小斗篷。","半糖去冰，它的标准配置。"],
	2: ["卷毛是天赋，不是烫的。","毛色银灰，自带高级滤镜。","蓝白配，清新脱俗。","沉稳，像一杯黑咖啡。","紫色气质，不张扬但特别。","毛色金黄，阳光下会发光。","低调的奢华。","像一颗大栗子。","雾蒙蒙的蓝灰，文艺范。","贵气外露，走路带风。","热情似火（但怕热）。","毛色墨绿，森林系选手。","稳重担当，羊群老大哥。","银白如月，高冷。","烧过一样，硬核。","酱香浓郁，越看越有味道。"],
	3: ["长毛及地，打理费梳子。","传说中的金羊，锦鲤本鲤。","角比头大，防御力拉满。","卷得像云朵，想摸。","黑紫稀有，夜里看不见。","弯角优雅，贵族S。","金毛黑角，反差萌。","金长毛，行走的财宝。","角是螺旋的，像钻头。","白到发光，自带柔光。","黑长毛，酷盖本盖。","紫长毛，梦幻联动。","金角大王（误）。","长毛+角，稀有叠稀有。","黑金配色，全场最贵。","银长毛，月光骑士。"],
}

func _ready() -> void:
	_build()
	Economy.breed_unlocked.connect(func(_n): if visible: _refresh())
	Economy.state_loaded.connect(func(): if visible: _refresh())
	if OS.get_cmdline_user_args().has("--codex"):
		root.visible = true
		_refresh()

func _build() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.75)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var panel := PanelContainer.new()
	panel.position = Vector2(190, 120)
	panel.size = Vector2(900, 480)
	var sb0 := UI.panel_sb(UI.PARCH, UI.BROWN, 4, 14)
	sb0.content_margin_left = 20
	sb0.content_margin_right = 20
	sb0.content_margin_top = 14
	sb0.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb0)
	root.add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var title := Label.new()
	title.text = I18n.t("羊毛图鉴")
	title.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UI.BROWN)
	vb.add_child(title)
	prog_l = Label.new()
	prog_l.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
	prog_l.add_theme_font_size_override("font_size", 16)
	prog_l.add_theme_color_override("font_color", UI.DARK)
	vb.add_child(prog_l)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)
	grid = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(96, 36)
	close.pressed.connect(toggle)
	vb.add_child(close)
	_refresh()

func _all_breeds() -> Array:
	var out := []
	for ti in range(4):
		var arr: Array = NAMES[ti]
		for i in range(arr.size()):
			out.append({"ti": ti, "i": i, "name": "%s_%s%d" % ["sheep", "cbas"[ti], i + 1], "cn": arr[i]})
	return out

func _refresh() -> void:
	for c in grid.get_children():
		c.queue_free()
	var breeds := _all_breeds()
	var owned := 0
	for b in breeds:
		var unlocked: bool = Economy.unlocked.has(b.name)
		if unlocked:
			owned += 1
		grid.add_child(_card(b, unlocked))
	prog_l.text = I18n.t("已解锁 %d / %d") % [owned, breeds.size()]

func _card(b: Dictionary, unlocked: bool) -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(130, 170)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.97, 0.9)
	sb.border_color = TIER_COLOR[b.ti]
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(6)
	pc.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	pc.add_child(vb)
	var top_sp := Control.new()
	top_sp.custom_minimum_size = Vector2(0, 10)
	vb.add_child(top_sp)
	var no := Label.new()
	no.text = "#%d" % (b.ti * 16 + b.i + 1)
	no.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
	no.add_theme_font_size_override("font_size", 11)
	no.add_theme_color_override("font_color", UI.BROWN)
	no.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(no)
	var tex := TextureRect.new()
	tex.custom_minimum_size = Vector2(64, 64)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var p := "res://assets/props/%s.png" % b.name
	if ResourceLoader.exists(p):
		tex.texture = load(p)
	if not unlocked:
		tex.modulate = Color(0.12, 0.12, 0.12)
	vb.add_child(tex)
	var mid_sp := Control.new()
	mid_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(mid_sp)
	var nm := Label.new()
	nm.text = I18n.t(b.cn) if unlocked else I18n.t("？？？")
	nm.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
	nm.add_theme_font_size_override("font_size", 14)
	nm.add_theme_color_override("font_color", TIER_COLOR[b.ti])
	vb.add_child(nm)
	var tr := Label.new()
	tr.text = I18n.t(TIER_NAME[b.ti])
	tr.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
	tr.add_theme_font_size_override("font_size", 11)
	tr.add_theme_color_override("font_color", UI.BROWN)
	vb.add_child(tr)
	var fl := Label.new()
	fl.text = I18n.t(FLAVOR[b.ti][b.i]) if unlocked else I18n.t("拥有该品种的羊后解锁介绍。")
	fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fl.add_theme_font_override("font", load("res://assets/fonts/kuaile.ttf"))
	fl.add_theme_font_size_override("font_size", 10)
	fl.add_theme_color_override("font_color", UI.DARK)
	vb.add_child(fl)
	if unlocked:
		var bb := Button.new()
		bb.text = I18n.t("购买")
		bb.custom_minimum_size = Vector2(0, 26)
		var nm2: String = b.name
		bb.pressed.connect(func(): Economy.buy_breed(nm2))
		vb.add_child(bb)
	return pc

func toggle() -> void:
	root.visible = not root.visible
	if root.visible:
		_refresh()