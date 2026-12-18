extends CanvasLayer

# 重做版 HUD（unslop 原则）：安静深色顶条+图标数值成组+动作着色圆角按钮
const UI := preload("res://scripts/uikit.gd")
var uifont: Font
var money_l: Label
var day_l: Label
var buy_pop: PanelContainer
var event_l: Label
var popup: PanelContainer
var popup_l: Label
var popup_timer: SceneTreeTimer
var nav_vb: VBoxContainer
var enc_list: Array = []
var nav_filter := "全"
var nav_search := ""

func _ready() -> void:
	layer = 30  # 买羊弹窗等盖在市场面板之上
	uifont = load("res://assets/fonts/kuaile.ttf")
	_build_topbar()
	event_l = Label.new()
	event_l.position = Vector2(16, 684)
	_text(event_l, 20, UI.CREAM)
	add_child(event_l)
	_make_popup()
	_build_nav()
	_build_help()
	# 首次进入（无存档）自动弹一次引导
	if not FileAccess.file_exists("user://gogot_save.json") and not FileAccess.file_exists("user://help_seen.txt"):
		help.visible = true
		var hf := FileAccess.open("user://help_seen.txt", FileAccess.WRITE)
		if hf != null:
			hf.store_string("1")
			hf.close()
	Economy.event_happened.connect(_show_event)
	Economy.sheep_bought.connect(_show_bought)
	Economy.money_changed.connect(func(_m): _refresh())
	Economy.day_passed.connect(func(_d): _refresh())
	Economy.price_changed.connect(func(): _refresh())
	Economy.pasture_added.connect(func(_i, _t): _rebuild_nav())
	_refresh()

func _build_topbar() -> void:
	var bar := PanelContainer.new()
	bar.position = Vector2(0, 0)
	bar.size = Vector2(1280, 56)
	bar.add_theme_stylebox_override("panel", UI.flat(UI.BROWN.darkened(0.35), 0, false))
	add_child(bar)
	var hb := HBoxContainer.new()
	hb.position = Vector2(16, 8)
	hb.add_theme_constant_override("separation", 6)
	bar.add_child(hb)
	money_l = _chip(hb, "res://assets/ui/icon_coin.png", UI.CREAM)
	day_l = _chip(hb, "", UI.CREAM.darkened(0.05))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	_hbtn(hb, "市场", UI.BROWN, _toggle_panel)
	_hbtn(hb, "图鉴", UI.BROWN, _open_codex)
	_hbtn(hb, "帮助", UI.BROWN, _toggle_help)
	_hbtn(hb, "存档", UI.BROWN, func(): Economy.save_game())
	_hbtn(hb, "读档", UI.BROWN, func(): Economy.load_game(); _refresh())

func _toggle_panel() -> void:
	var world := get_parent()
	if world == null:
		return
	var pnl = world.get_node_or_null("Panel")
	if pnl != null:
		pnl.call("_toggle")

func _chip(parent: HBoxContainer, icon: String, color: Color) -> Label:
	var t := TextureRect.new()
	t.texture = load(icon)
	t.custom_minimum_size = Vector2(32, 32)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(t)
	var l := Label.new()
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text(l, 24, color)
	parent.add_child(l)
	return l

func _hbtn(parent: HBoxContainer, text: String, fill: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(96, 44)
	UI.apply_btn(b, fill, uifont, 18)
	b.pressed.connect(func(): Audio.play("click"); cb.call())
	parent.add_child(b)
	return b

func _text(ctrl: Control, size: int, color: Color) -> void:
	ctrl.add_theme_font_override("font", uifont)
	ctrl.add_theme_font_size_override("font_size", size)
	ctrl.add_theme_color_override("font_color", color)

func _refresh() -> void:
	var sn := ["春", "夏", "秋", "冬"]
	money_l.text = "%d" % int(Economy.money)
	day_l.text = "第%d天 %s" % [Economy.day, sn[Economy.season()]]
	if Economy.last_event != "":
		event_l.text = Economy.last_event

func _show_bought(nm: String) -> void:
	if buy_pop == null:
		buy_pop = PanelContainer.new()
		buy_pop.position = Vector2(490, 250)
		buy_pop.size = Vector2(300, 210)
		var sb := UI.panel_sb(UI.PARCH, UI.BROWN, 4, 16)
		buy_pop.add_theme_stylebox_override("panel", sb)
		add_child(buy_pop)
	for c in buy_pop.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 8)
	buy_pop.add_child(vb)
	var tex := TextureRect.new()
	tex.custom_minimum_size = Vector2(96, 96)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var pth := "res://assets/props/%s.png" % nm
	if ResourceLoader.exists(pth):
		tex.texture = load(pth)
	vb.add_child(tex)
	var l := Label.new()
	var cn := nm
	if nm.begins_with("sheep_") and nm.length() >= 8:
		var ti := "cbas".find(nm[6])
		var idx := int(nm.substr(7)) - 1
		var cscr := load("res://scripts/codex.gd")
		if ti >= 0 and idx >= 0 and idx < cscr.NAMES[ti].size():
			cn = str(cscr.NAMES[ti][idx])
	l.text = "买到 " + cn
	l.add_theme_font_override("font", uifont)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", UI.BROWN)
	vb.add_child(l)
	buy_pop.visible = true
	var tm := get_tree().create_timer(2.5)
	tm.timeout.connect(func(): buy_pop.visible = false)

func _make_popup() -> void:
	popup = PanelContainer.new()
	popup.position = Vector2(460, 300)
	popup.size = Vector2(360, 132)
	popup.visible = false
	popup.add_theme_stylebox_override("panel", UI.panel_sb(UI.PARCH, UI.BROWN, 4, 14))
	add_child(popup)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.position = Vector2(20, 16)
	popup.add_child(vb)
	popup_l = Label.new()
	_text(popup_l, 22, UI.DARK)
	vb.add_child(popup_l)
	var ok := Button.new()
	ok.text = "好"
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.custom_minimum_size = Vector2(96, 40)
	UI.apply_btn(ok, UI.GREEN, uifont, 18)
	ok.pressed.connect(_hide_popup)
	vb.add_child(ok)

func _show_event(text: String) -> void:
	event_l.text = text
	_show_toast(text)

var toast: PanelContainer

func _show_toast(text: String) -> void:
	if toast == null:
		toast = PanelContainer.new()
		toast.position = Vector2(440, 120)
		toast.custom_minimum_size = Vector2(400, 0)
		var sb := UI.panel_sb(UI.PARCH, UI.BROWN, 4, 14)
		toast.add_theme_stylebox_override("panel", sb)
		add_child(toast)
	for c in toast.get_children():
		c.queue_free()
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(372, 0)
	l.add_theme_font_override("font", uifont)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", UI.BROWN)
	toast.add_child(l)
	toast.visible = true
	var tm := get_tree().create_timer(3.0)
	tm.timeout.connect(func(): toast.visible = false)

func _hide_popup() -> void:
	popup.visible = false

func _build_nav() -> void:
	var nav := PanelContainer.new()
	nav.position = Vector2(0, 70)
	nav.size = Vector2(110, 640)
	nav.add_theme_stylebox_override("panel", UI.flat(UI.BROWN.darkened(0.3), 0, false))
	add_child(nav)
	var root := VBoxContainer.new()
	root.position = Vector2(6, 6)
	root.size = Vector2(98, 628)
	nav.add_child(root)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 2)
	root.add_child(fr)
	for f in ["全", "C", "B", "A", "S"]:
		var fb := Button.new()
		fb.text = f
		UI.apply_btn(fb, UI.BROWN, uifont, 11, UI.CREAM)
		var cap: String = f
		fb.pressed.connect(func(): nav_filter = cap; _rebuild_nav())
		fr.add_child(fb)
	var le := LineEdit.new()
	le.placeholder_text = "搜索"
	le.add_theme_font_size_override("font_size", 12)
	le.text_changed.connect(func(t): nav_search = t; _rebuild_nav())
	root.add_child(le)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(sc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	sc.add_child(vb)
	nav_vb = vb
	var lf = FileAccess.open("res://layout.json", FileAccess.READ)
	if lf == null:
		return
	var d = JSON.parse_string(lf.get_as_text())
	lf.close()
	if d != null and d.has("enclosures"):
		enc_list = d.enclosures
	_rebuild_nav()

func _rebuild_nav() -> void:
	if nav_vb == null:
		return
	for c in nav_vb.get_children():
		c.queue_free()
	for i in range(enc_list.size()):
		var e = enc_list[i]
		if nav_filter != "全" and str(e.tier) != nav_filter:
			continue
		if nav_search != "" and not (("%d" % i).find(nav_search) >= 0 or str(e.tier).find(nav_search) >= 0):
			continue
		var b := Button.new()
		var owned := i < Economy.pastures
		b.text = ("%s-%03d" % [e.tier, i]) if owned else ("🔒 %s-%03d" % [e.tier, i])
		UI.apply_btn(b, UI.BROWN, uifont, 13, UI.CREAM)
		if not owned:
			b.modulate = Color(0.55, 0.55, 0.55)
		var captured := i
		b.pressed.connect(func(): _nav_to(captured))
		nav_vb.add_child(b)

func _nav_to(i: int) -> void:
	var world := get_parent()
	if world == null:
		return
	var ps = world.get_node_or_null("Pastures")
	if ps != null:
		ps.call("center_on", i)

func _open_codex() -> void:
	var world := get_parent()
	if world == null:
		return
	var cx = world.get_node_or_null("Codex")
	if cx != null:
		cx.call("toggle")

func _open_market() -> void:
	var world := get_parent()
	if world == null:
		return
	var mk = world.get_node_or_null("Market")
	if mk != null:
		mk.call("toggle")

var help: PanelContainer

func _toggle_help() -> void:
	help.visible = not help.visible

func _build_help() -> void:
	help = PanelContainer.new()
	help.position = Vector2(300, 90)
	help.size = Vector2(680, 540)
	help.visible = false
	help.add_theme_stylebox_override("panel", UI.panel_sb(UI.PARCH, UI.BROWN, 4, 16))
	add_child(help)
	var vb := VBoxContainer.new()
	vb.position = Vector2(24, 20)
	vb.add_theme_constant_override("separation", 10)
	help.add_child(vb)
	var title := Label.new()
	title.text = "🐑 玩法指南"
	_text(title, 26, UI.BROWN)
	vb.add_child(title)
	var body := Label.new()
	body.text = """核心循环：放牧吃草 → 羊长毛/产羔 → 看行情卖羊(毛) → 换钱扩产。

· 顶栏：金币 / 天数季节。按钮：市场、图鉴、帮助、存档、读档。
· 市场面板：左买(羊/饲料/地)，右卖(羊/毛)，按价格排序。
· 行情窗(右上)：C/B/A/S 四档价格+走势，低买高卖。
· 行情每3秒跳动；新闻冲击价格；狂热期后可能泡沫破裂。
· 每20天自动剪毛产羊毛；羊群随天数繁殖(受容量限制)。
· 买地扩容量，升级牧区提容量与产出加成。
· 图鉴：买到/拥有品种即解锁；集齐64品种有成就。
· 成就：羊群/资产/牧区/图鉴里程碑发奖金。
· 离线也结算(最多60天，收益80%)。"""
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(632, 0)
	_text(body, 15, UI.DARK)
	vb.add_child(body)
	var close := Button.new()
	close.text = "知道了"
	close.custom_minimum_size = Vector2(96, 40)
	UI.apply_btn(close, UI.GREEN, uifont, 16)
	close.pressed.connect(_toggle_help)
	vb.add_child(close)