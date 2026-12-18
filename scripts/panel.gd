extends CanvasLayer

# 市场面板：买/卖两栏，按行情排序
const UI := preload("res://scripts/uikit.gd")
var uifont: Font
var panel: PanelContainer
var buy_v: VBoxContainer
var sell_v: VBoxContainer

func _ready() -> void:
	layer = 20  # 市场弹窗盖在行情/新闻/状态栏之上
	uifont = load("res://assets/fonts/kuaile.ttf")
	panel = PanelContainer.new()
	panel.position = Vector2(240, 60)
	panel.size = Vector2(800, 600)
	panel.visible = false
	var sb := UI.panel_sb(UI.PARCH, UI.BROWN, 4, 16)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(hb)
	# 左栏 买
	var bsc := ScrollContainer.new()
	bsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(bsc)
	buy_v = VBoxContainer.new()
	buy_v.add_theme_constant_override("separation", 6)
	bsc.add_child(buy_v)
	# 右栏 卖
	var ssc := ScrollContainer.new()
	ssc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ssc)
	sell_v = VBoxContainer.new()
	sell_v.add_theme_constant_override("separation", 6)
	ssc.add_child(sell_v)
	var close := Button.new()
	close.text = I18n.t("关闭")
	close.custom_minimum_size = Vector2(96, 36)
	UI.apply_btn(close, UI.BROWN, uifont, 16)
	close.pressed.connect(_toggle)
	vb.add_child(close)
	_refresh()
	Economy.money_changed.connect(func(_m): _refresh())
	Economy.day_passed.connect(func(_d): _refresh())
	Economy.price_changed.connect(func(): _refresh())

func _toggle() -> void:
	panel.visible = not panel.visible
	_refresh()

func open_pasture(_idx: int) -> void:
	panel.visible = true
	_refresh()

func _text(c: Control, s: int, col: Color) -> void:
	c.add_theme_font_override("font", uifont)
	c.add_theme_font_size_override("font_size", s)
	c.add_theme_color_override("font_color", col)

func _sec(p: VBoxContainer, t: String) -> void:
	var l := Label.new()
	l.text = t
	_text(l, 18, UI.BROWN)
	p.add_child(l)

func _row_btn(p: VBoxContainer, t: String, col: Color, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(360, 34)
	UI.apply_btn(b, col, uifont, 14)
	b.pressed.connect(func(): Audio.play("click"); cb.call())
	p.add_child(b)

func _refresh() -> void:
	for c in buy_v.get_children():
		c.queue_free()
	for c in sell_v.get_children():
		c.queue_free()
	# 买（升序）
	var buy: Array = []
	for ti in range(4):
		buy.append({"t": I18n.t("买羊%s %d/基%d") % ["CBAS"[ti], int(Economy.tier_price(ti)), int(Economy.BASE_SHEEP[ti])], "p": Economy.tier_price(ti), "cb": Economy.trade_tier.bind(ti, "buy", 1)})
	for ft in range(Economy.FEED_COST.size()):
		buy.append({"t": I18n.t("买饲料%d %d/日") % [ft, int(Economy.FEED_COST[ft])], "p": Economy.FEED_COST[ft], "cb": Economy.set_feed.bind(ft)})
	buy.append({"t": I18n.t("买地 %d") % int(500.0 * pow(1.6, float(Economy.pasture_tiers.size() - 1))), "p": 500.0 * pow(1.6, float(Economy.pasture_tiers.size() - 1)), "cb": Economy.buy_pasture})
	buy.sort_custom(func(a, b): return float(a.p) < float(b.p))
	_sec(buy_v, I18n.t("买入（便宜优先）"))
	for e in buy:
		_row_btn(buy_v, e.t, UI.GREEN, e.cb)
	# 卖（降序，仅有货）
	var sell: Array = []
	for ti in range(4):
		if int(Economy.t_hold[ti]) > 0:
			sell.append({"t": I18n.t("卖羊%s %d/基%d (持%d)") % ["CBAS"[ti], int(Economy.tier_sell(ti)), int(Economy.BASE_SHEEP[ti]), int(Economy.t_hold[ti])], "p": Economy.tier_sell(ti), "cb": Economy.trade_tier.bind(ti, "sell", 1)})
		var ws: float = Economy.wool_tier[ti] if ti < 3 else Economy.wool_silk
		if ws >= 1.0:
			sell.append({"t": I18n.t("卖毛%s %d (%d)") % ["CBAS"[ti], int(Economy.wool_price(ti)), int(ws)], "p": Economy.wool_price(ti), "cb": Economy.trade_wool.bind(ti, "sell", 1)})
	sell.sort_custom(func(a, b): return float(a.p) > float(b.p))
	_sec(sell_v, I18n.t("卖出（价高优先）"))
	if sell.is_empty():
		_row_btn(sell_v, I18n.t("暂无可卖"), UI.BROWN.darkened(0.3), func(): pass)
	else:
		for e in sell:
			_row_btn(sell_v, e.t, UI.AMBER, e.cb)