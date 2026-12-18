extends CanvasLayer

# 右侧=品阶行情窗(仅4档波动)；右下=交易窗(64px)；左下=新闻窗；统一羊皮纸风格
const UI := preload("res://scripts/uikit.gd")
const TIER_NAME := ["普通C", "优良B", "稀有A", "传奇S"]
var uifont: Font
var root: Control
var sel_tier := 0
var qty := 1
var qty_e: LineEdit
var price_e: LineEdit
var cur_l: Label
var tier_tbtns: Array = []
var trade_mode := "sheep"
var orders_l: Label
var news_vb: VBoxContainer
var offer_root: Control
var offer_l: Label
var tier_btns: Array = []
var tier_spark: Array = []
var tier_plabels: Array = []
var tier_hlabels: Array = []
var stat_cells: Array = []

class ChartBox extends Control:
	var data: Array = []
	var up := true
	func set_data(d: Array, u: bool = true) -> void:
		data = d
		up = u
		queue_redraw()
	func _draw() -> void:
		if data.size() < 2:
			return
		var lo := 1e9
		var hi := -1e9
		for v in data:
			lo = minf(lo, float(v))
			hi = maxf(hi, float(v))
		if hi <= lo:
			hi = lo + 1
		var n := data.size()
		var px := []
		for i in range(n):
			var x := float(i) / float(n - 1) * (size.x - 6) + 3
			var y := size.y - 3 - (float(data[i]) - lo) / (hi - lo) * (size.y - 6)
			px.append(Vector2(x, y))
		var lc := Color(0.9, 0.25, 0.25) if up else Color(0.3, 0.8, 0.4)
		for i in range(n - 1):
			draw_line(px[i], px[i + 1], lc, 1.5)

func _ready() -> void:
	uifont = load("res://assets/fonts/kuaile.ttf")
	_build()
	Economy.price_changed.connect(_refresh)
	Economy.state_loaded.connect(_refresh)
	Economy.order_filled.connect(func(t): _refresh())
	Economy.offer_changed.connect(_update_offer)
	_refresh()
	_update_offer()

func _update_offer() -> void:
	if offer_root == null:
		return
	if Economy.offer.is_empty():
		offer_root.visible = false
		return
	var o = Economy.offer
	var tname := "CBAS"[int(o.ti)]
	if o.kind == "sheep":
		offer_l.text = I18n.t("奇遇！神秘商人高价收购 %s 品阶羊 x%d，单价 %.0f（市价%.1f倍）。接受？") % [tname, int(o.qty), float(o.unit), float(o.unit) / maxf(1.0, Economy.tier_price(int(o.ti)))]
	else:
		offer_l.text = I18n.t("奇遇！毛商高价收购 %s 羊毛 x%d，单价 %.0f。接受？") % [tname, int(o.qty), float(o.unit)]
	offer_root.visible = true

func _parch(alpha: float = 1.0) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UI.panel_sb(UI.PARCH, UI.BROWN, 4, 14)
	sb.bg_color.a = alpha
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	return p

func _build() -> void:
	root = Control.new()
	root.size = Vector2(1280, 720)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# 行情窗（右上）：仅4档价格波动，半透明
	var mp := _parch(0.75)
	mp.position = Vector2(830, 64)
	mp.custom_minimum_size = Vector2(430, 0)
	mp.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(mp)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 6)
	mp.add_child(mvb)
	for ti in range(4):
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		mvb.add_child(hb)
		var b := Button.new()
		b.text = "CBAS"[ti]
		b.custom_minimum_size = Vector2(36, 38)
		b.add_theme_font_override("font", uifont)
		var tb_empty := StyleBoxEmpty.new()
		b.add_theme_stylebox_override("normal", tb_empty)
		b.add_theme_stylebox_override("hover", tb_empty)
		b.add_theme_stylebox_override("pressed", tb_empty)
		b.add_theme_color_override("font_color", UI.DARK)
		var cap := ti
		b.pressed.connect(func(): sel_tier = cap; _refresh())
		hb.add_child(b)
		tier_btns.append(b)
		var pl := Label.new()
		pl.custom_minimum_size = Vector2(130, 38)
		pl.clip_text = true
		_txt(pl, 13, UI.DARK)
		hb.add_child(pl)
		tier_plabels.append(pl)
		var hl := Label.new()
		hl.custom_minimum_size = Vector2(52, 38)
		hl.clip_text = true
		_txt(hl, 13, UI.DARK)
		hb.add_child(hl)
		tier_hlabels.append(hl)
		var sp := ChartBox.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(sp)
		tier_spark.append(sp)
	# 交易窗（右下）：三行布局，加宽
	# 新闻窗（左下）
	var np := _parch(0.75)
	np.position = Vector2(120, 580)
	np.size = Vector2(352, 110)
	np.custom_minimum_size = Vector2(352, 110)
	np.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(np)
	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 2)
	nvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	np.add_child(nvb)
	var nt := Label.new()
	nt.text = I18n.t("📰 市场消息")
	_txt(nt, 13, UI.BROWN)
	nvb.add_child(nt)
	var nsc := ScrollContainer.new()
	nsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nsc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nvb.add_child(nsc)
	news_vb = VBoxContainer.new()
	news_vb.add_theme_constant_override("separation", 0)
	news_vb.custom_minimum_size = Vector2(328, 0)
	nsc.add_child(news_vb)
	# 状态栏（右下，4行5列铺满，与新闻窗同大小同高对齐）
	var st := _parch(0.75)
	st.position = Vector2(920, 580)
	st.size = Vector2(352, 110)
	st.custom_minimum_size = Vector2(352, 110)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(st)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	st.add_child(grid)
	var blank := Label.new()
	grid.add_child(blank)
	for ti in range(4):
		var h := Label.new()
		h.text = "CBAS"[ti]
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_txt(h, 12, UI.BROWN)
		grid.add_child(h)
	stat_cells = []
	var gnames := ["羊", "羊毛", "牧区"]
	for g in range(3):
		var gl := Label.new()
		gl.text = I18n.t(gnames[g])
		gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gl.custom_minimum_size = Vector2(0, 20)
		_txt(gl, 12, UI.DARK)
		grid.add_child(gl)
		var row := []
		for ti in range(4):
			var l2 := Label.new()
			l2.clip_text = true
			l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l2.custom_minimum_size = Vector2(0, 20)
			_txt(l2, 12, UI.DARK)
			grid.add_child(l2)
			row.append(l2)
		stat_cells.append(row)
	# 奇遇弹窗（居中）
	offer_root = Control.new()
	offer_root.size = Vector2(1280, 720)
	offer_root.visible = false
	offer_root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(offer_root)
	var obg := ColorRect.new()
	obg.color = Color(0, 0, 0, 0.5)
	obg.size = Vector2(1280, 720)
	offer_root.add_child(obg)
	var op := _parch()
	op.position = Vector2(440, 280)
	op.size = Vector2(400, 160)
	offer_root.add_child(op)
	var ovb := VBoxContainer.new()
	ovb.add_theme_constant_override("separation", 8)
	op.add_child(ovb)
	offer_l = Label.new()
	offer_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt(offer_l, 15, UI.DARK)
	ovb.add_child(offer_l)
	var ob := HBoxContainer.new()
	ovb.add_child(ob)
	_btn(ob, I18n.t("接受"), func(): Economy.accept_offer())
	_btn(ob, I18n.t("忽略"), func(): Economy.dismiss_offer())

func _txt(c: Control, s: int, col: Color) -> void:
	c.add_theme_font_override("font", uifont)
	c.add_theme_font_size_override("font_size", s)
	c.add_theme_color_override("font_color", col)

func _lbl(p: Container, t: String) -> Label:
	var l := Label.new()
	l.text = t
	_txt(l, 12, UI.DARK)
	p.add_child(l)
	return l

func _le(t: String, w: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.custom_minimum_size = Vector2(w, 0)
	e.add_theme_font_override("font", uifont)
	return e

func _btn(p: Container, t: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	UI.apply_btn(b, UI.BROWN, uifont, 12)
	b.pressed.connect(func(): Audio.play("click"); cb.call())
	p.add_child(b)

func _qbtn(p: Container, t: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(34, 34)
	UI.apply_btn(b, UI.AMBER if t == "买" else UI.BROWN.darkened(0.2), uifont, 13)
	b.pressed.connect(cb)
	p.add_child(b)

func _refresh() -> void:
	for ti in range(4):
		var h: Array = Economy.t_hist[ti]
		var p := Economy.tier_price(ti)
		var chg := 0.0
		if h.size() >= 2:
			chg = (float(h[h.size() - 1]) - float(h[h.size() - 2])) / maxf(1.0, float(h[h.size() - 2])) * 100.0
		var arrow := "▲" if chg >= 0 else "▼"
		var col := Color(0.85, 0.2, 0.2) if chg >= 0 else Color(0.2, 0.7, 0.3)
		tier_plabels[ti].text = "%6.0f %s%+.1f%%" % [p, arrow, chg]
		tier_plabels[ti].add_theme_color_override("font_color", col)
		tier_hlabels[ti].text = I18n.t("持%d") % int(Economy.t_hold[ti])
		tier_spark[ti].set_data(h, chg >= 0)
	# 状态栏
	var qu := [0, 0, 0, 0]
	for t in Economy.pasture_tiers:
		if int(t) < 4:
			qu[int(t)] += 1
	var sheeps := [int(Economy.t_hold[0]), int(Economy.t_hold[1]), int(Economy.t_hold[2]), int(Economy.t_hold[3])]
	var wools := [int(Economy.wool_tier[0]), int(Economy.wool_tier[1]), int(Economy.wool_tier[2]), int(Economy.wool_silk)]
	for ti in range(4):
		stat_cells[0][ti].text = "%d" % sheeps[ti]
		stat_cells[0][ti].modulate = Color.WHITE if sheeps[ti] > 0 else Color(0.55, 0.55, 0.55)
		stat_cells[1][ti].text = "%d" % wools[ti]
		stat_cells[1][ti].modulate = Color.WHITE if wools[ti] > 0 else Color(0.55, 0.55, 0.55)
		stat_cells[2][ti].text = "%d" % qu[ti]
		stat_cells[2][ti].modulate = Color.WHITE if qu[ti] > 0 else Color(0.55, 0.55, 0.55)
	for c in news_vb.get_children():
		c.queue_free()
	var start := maxi(0, Economy.news_feed.size() - 4)
	for ni in range(start, Economy.news_feed.size()):
		var l := Label.new()
		l.text = Economy.news_feed[ni]
		l.clip_text = true
		l.custom_minimum_size = Vector2(328, 0)
		_txt(l, 12, UI.DARK)
		news_vb.add_child(l)

func _do_trade(sell: bool = false) -> void:
	var q := int(qty_e.text)
	if trade_mode == "sheep":
		Economy.trade_tier(sel_tier, "sell" if sell else "buy", q)
	else:
		Economy.trade_wool(sel_tier, "sell" if sell else "buy", q)
	_refresh()

func _do_sell() -> void:
	Economy.place_tier_order(sel_tier, "sell", int(qty_e.text), float(price_e.text))
	_refresh()

func _do_buy() -> void:
	Economy.place_tier_order(sel_tier, "buy", int(qty_e.text), float(price_e.text))
	_refresh()

func toggle() -> void:
	root.visible = not root.visible