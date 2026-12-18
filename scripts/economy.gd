extends Node

# 养羊经济核心 Autoload：时间/金钱/品种/饲料/牧区/价格/事件/存读档
signal money_changed(money: float)
signal day_passed(day: int)
signal event_happened(text: String)
signal pasture_added(idx: int, tier: int)
signal pasture_upgraded(idx: int, tier: int)
signal state_loaded()
signal breed_unlocked(nm: String)
signal sheep_bought(nm: String)
signal price_changed()
signal order_filled(text: String)
signal offer_changed()

const DAY_SECONDS := 60.0
const OFFLINE_MAX := 60  # 离线最多结算60天
const OFFLINE_RATE := 0.8  # 离线收益打折
const FAST_SECONDS := 3.0
const SEASON_DAYS := 7
const PASTURE_COST_BASE := 500.0
const PASTURE_COST_MUL := 1.6
const CAP := [5, 8, 12, 16]
const SHEAR_DAYS := 20
const BREED_RATE := 0.05
const GROW_DAYS := 30
const FEED_COST := [0.0, 1.0, 2.0, 3.0, 4.0]
const FEED_WOOL := [0.8, 1.0, 1.15, 1.3]  # 饲料毛质系数
const WOOL_YIELD := [0.5, 0.8, 1.2, 2.0]  # 单次产毛量(品阶)
const BASE_SHEEP := [100.0, 250.0, 600.0, 1500.0]  # 羊基准价
const BASE_WOOL := [20.0, 45.0, 90.0, 160.0]  # 羊毛基准价

# 品种：本地土种/萨福克/美利奴/湖羊/蒙古羊/滩羊
const BREED_NAMES := ["本地土种", "萨福克", "美利奴", "湖羊", "蒙古羊", "滩羊"]
const BREED_SELL := [1.0, 1.3, 0.9, 0.8, 0.7, 1.8]
const BREED_WOOL := [1.0, 0.8, 2.0, 0.8, 0.9, 1.2]
const BREED_FERT := [1.0, 1.0, 0.9, 1.6, 1.1, 0.9]
const BREED_PRICE := [100, 160, 200, 180, 120, 300]
# 品阶价格上下限（防夸张）与波动
const TIER_MIN := [60.0, 120.0, 250.0, 500.0]
const TIER_MAX := [300.0, 600.0, 1200.0, 2500.0]
# 市场新闻梗（ti=-1全板块; mom动量冲击）
const NEWS := [
	{"t": "某网红直播'羊了个羊'联动，C羊被炒成通关符！C价↑", "ti": 0, "mom": 0.10},
	{"t": "村口大黄狗代言'牧羊犬概念股'，全板块波动加大", "ti": -1, "mom": 0.04},
	{"t": "迪拜王子放话要收藏S羊，S价飙升！", "ti": 3, "mom": 0.16},
	{"t": "狼群出没！S羊受惊踩踏，S价跳水", "ti": 3, "mom": -0.14},
	{"t": "羊毛纺织厂订单暴增，全板块↑", "ti": -1, "mom": 0.06},
	{"t": "瘟疫传闻（已被辟谣），A羊先跌为敬", "ti": 2, "mom": -0.12},
	{"t": "神秘庄家建仓B羊，散户纷纷跟风", "ti": 1, "mom": 0.10},
	{"t": "割韭菜实录：追高者被套牢，板块剧烈震荡", "ti": -1, "mom": -0.05},
	{"t": "出口开放！A羊迎来海外订单↑", "ti": 2, "mom": 0.12},
	{"t": "节日备货季，全板块小幅上涨", "ti": -1, "mom": 0.05},
	{"t": "金色羊目击报告流出，S羊限量预期升温", "ti": 3, "mom": 0.12},
	{"t": "饲料涨价，养殖成本上升，全板块承压", "ti": -1, "mom": -0.06},
	{"t": "羊贩子恶意砸盘，C羊下跌", "ti": 0, "mom": -0.10},
	{"t": "'opy to 中国羊'概念发酵，资金涌入", "ti": -1, "mom": 0.07},
	{"t": "黑脸羊选美夺冠，B羊 popularity 上涨", "ti": 1, "mom": 0.08},
	{"t": "长毛羊纺织技术突破，S羊长毛款大涨", "ti": 3, "mom": 0.10},
]

var money := 1000.0
var day := 1
var flock := [5, 0, 0, 0, 0, 0]   # 每品种数量
var adults := 5                   # 与 flock 同步（UI 用）
var lambs: Array = []
var pasture_tiers := [0]
var pastures := 1
var feed_tier := 0
var price_mult := 1.0
var unlocked := {}  # 图鉴已解锁品种
# 行情（64品种=64支"股票"）
var m_names: Array = []
var m_base := {}
var m_prices := {}
var m_hist := {}
var m_mom := {}
var holdings := {}   # breed->数量
var orders: Array = []  # {breed, side, qty, price}
var m_man := 0  # 狂热期剩余天数（0=正常）
var news_feed: Array = []  # 最近新闻（新在前）
# 品阶行情（C/B/A/S 四档，随品种价格聚合）
var t_hold := [0, 0, 0, 0]
var enc_tier := []  # 每个圈的品阶(0-3)
var enc_sheep := []  # 每个圈的羊数(数据库)
var enc_breed := []  # 每个圈的羊品种(数据库)
var t_orders: Array = []
var t_hist: Array = [[], [], [], []]
var wool_tier := [0.0, 0.0, 0.0, 0.0]  # 各品阶羊毛库存
var wool_silk := 0.0  # 特殊S羊丝
var t_qual := [1.0, 1.0, 1.0, 1.0]  # 各品阶羊群品质(毛好/肉好波动)
var offer := {}  # 奇遇收购报价（空=无）
var news_bank: Array = []  # 搞笑羊新闻库(1000+)
var ach_done := {}  # 里程碑已领取

func _load_news() -> void:
	var path := "res://news_bank.txt"
	if I18n.lang == "en" and ResourceLoader.exists("res://i18n_news_en.txt"):
		path = "res://i18n_news_en.txt"
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	while not f.eof_reached():
		var l := f.get_line().strip_edges()
		if l != "":
			news_bank.append(l)
	f.close()

func reload_news() -> void:
	news_bank = []
	_load_news()
	news_feed = []
	news_feed.insert(0, I18n.t("第%d天 📰 市场开张，低买高卖才是王道！") % 1)

func tier_price(ti: int) -> float:
	var s := 0.0
	var n := 0
	for nm in m_names:
		if "cbas".find(nm[6]) == ti:
			s += m_prices[nm]
			n += 1
	return s / float(maxi(1, n))

func place_tier_order(ti: int, side: String, qty: int, price: float) -> void:
	t_orders.append({"ti": ti, "side": side, "qty": qty, "price": price})

# 奇遇：低频高价收购某品阶羊或羊毛
func maybe_offer() -> void:
	if not offer.is_empty() or _rng.randf() > 0.06:
		return
	_make_offer()

func _make_offer() -> void:
	var kind := "sheep" if _rng.randf() < 0.5 else "wool"
	var ti := _rng.randi_range(0, 3)
	var qty := _rng.randi_range(1, 5)
	var mult := 1.8 + _rng.randf() * 1.2
	var unit := tier_price(ti) * mult if kind == "sheep" else 40.0 * mult * (2.0 if ti == 3 else 1.0)
	offer = {"kind": kind, "ti": ti, "qty": qty, "unit": unit}
	offer_changed.emit()

func wool_price(ti: int) -> float:
	return [40.0, 60.0, 90.0, 150.0][ti]

func wool_stock_of(ti: int) -> float:
	return wool_tier[ti] if ti < 3 else wool_silk

func trade_wool(ti: int, side: String, qty: int) -> void:
	var p := wool_price(ti)
	if side == "sell":
		if wool_stock_of(ti) < qty:
			return
		if ti < 3:
			wool_tier[ti] -= qty
		else:
			wool_silk -= qty
		money += p * qty
	else:
		if money < p * qty:
			return
		money -= p * qty
		if ti < 3:
			wool_tier[ti] += qty
		else:
			wool_silk += qty
	money_changed.emit(money)

func dismiss_offer() -> void:
	offer = {}
	offer_changed.emit()

func accept_offer() -> void:
	if offer.is_empty():
		return
	var k: String = offer.kind
	var ti: int = offer.ti
	var q: int = offer.qty
	var u: float = offer.unit
	if k == "sheep":
		if t_hold[ti] < q:
			return
		t_hold[ti] -= q
		money += u * q
	else:
		if ti < 3:
			if wool_tier[ti] < q:
				return
			wool_tier[ti] -= q
		else:
			if wool_silk < q:
				return
			wool_silk -= q
		money += u * q
	offer = {}
	money_changed.emit(money)
	offer_changed.emit()

func tier_sell(ti: int) -> float:
	return tier_price(ti) * t_qual[ti]

func trade_tier(ti: int, side: String, qty: int) -> void:
	var p := tier_sell(ti) if side == "sell" else tier_price(ti)
	if side == "sell":
		if not _unassign_breeds(ti, qty):
			return
		t_hold[ti] -= qty
		money += p * qty
	else:
		if money < p * qty:
			return
		var breeds: Array = []
		var got := ""
		for i in range(qty):
			var bi := ti * 16 + _rng.randi_range(0, 15)
			var bn := str(m_names[bi]) if bi < m_names.size() else ""
			breeds.append(bn)
			if bn != "":
				unlock_breed(bn)
				got = bn
		if not _assign_breeds(breeds):
			event_happened.emit(I18n.t("牧区已满，先扩地/升级再买羊"))
			return
		money -= p * qty
		t_hold[ti] += qty
		if got != "":
			sheep_bought.emit(got)
		event_happened.emit(I18n.t("买到 %s 品阶羊%s，解锁图鉴") % ["CBAS"[ti], "·" + got if got != "" else ""])
	_check_ach()
	money_changed.emit(money)

func breed_tier_of(nm: String) -> int:
	for i in range(m_names.size()):
		if str(m_names[i]) == nm:
			return i / 16
	return 0

func buy_breed(nm: String) -> void:
	if not unlocked.get(nm, false):
		return
	var ti := breed_tier_of(nm)
	var p := tier_price(ti)
	if money < p:
		event_happened.emit(I18n.t("金币不足，买不起 %s（需%d）") % [nm, int(p)])
		return
	if not _place_one(nm):
		event_happened.emit(I18n.t("牧区已满，先扩地/升级再买羊"))
		return
	money -= p
	t_hold[ti] = int(t_hold[ti]) + 1
	unlock_breed(nm)
	_sync()
	money_changed.emit(money)
	sheep_bought.emit(nm)
	event_happened.emit(I18n.t("买到 %s，图鉴解锁") % nm)

func _load_enc() -> void:
	enc_tier = []
	var lf := FileAccess.open("res://layout.json", FileAccess.READ)
	if lf != null:
		var d = JSON.parse_string(lf.get_as_text())
		lf.close()
		if d != null and d.has("enclosures"):
			for e in d.enclosures:
				enc_tier.append("CBAS".find(str(e.get("tier", "C"))))
	for i in range(408):
		if enc_tier.size() <= i:
			enc_tier.append(0)
	enc_sheep.resize(408)
	enc_breed.resize(408)
	for i in range(408):
		enc_sheep[i] = 0
		enc_breed[i] = []

func _owned_lim() -> int:
	return mini(pastures, enc_sheep.size())

func _tier_at(i: int) -> int:
	if i < pasture_tiers.size():
		return int(pasture_tiers[i])
	return int(enc_tier[i]) if i < enc_tier.size() else 0

func _rebuild_enc() -> void:
	for i in range(408):
		enc_sheep[i] = 0
		enc_breed[i] = []
	for ti in range(4):
		for k in range(int(t_hold[ti])):
			var bi := ti * 16 + _rng.randi_range(0, 15)
			var bn := str(m_names[bi]) if bi < m_names.size() else ""
			_place_one(bn)
			if bn != "":
				unlock_breed(bn)

func _place_one(bn: String) -> bool:
	for i in range(_owned_lim()):
		if int(enc_sheep[i]) < CAP[clampi(_tier_at(i), 0, 3)]:
			enc_sheep[i] += 1
			enc_breed[i].append(bn)
			return true
	return false

func _room(ti: int) -> int:
	var r := 0
	for i in range(_owned_lim()):
		r += CAP[clampi(_tier_at(i), 0, 3)] - int(enc_sheep[i])
	return r

func _assign_breeds(breeds: Array) -> bool:
	if _room(0) < breeds.size():
		return false
	for bn in breeds:
		_place_one(str(bn))
	return true

func _unassign_breeds(ti: int, qty: int) -> bool:
	var have := 0
	for i in range(_owned_lim()):
		have += int(enc_sheep[i])
	if have < qty:
		return false
	for i in range(_owned_lim()):
		if qty <= 0:
			break
		var arr: Array = enc_breed[i]
		for j in range(arr.size() - 1, -1, -1):
			if breed_tier_of(str(arr[j])) == ti:
				arr.remove_at(j)
				enc_sheep[i] -= 1
				qty -= 1
				break
	for i in range(_owned_lim()):
		if qty <= 0:
			break
		while not enc_breed[i].is_empty() and qty > 0:
			enc_breed[i].pop_back()
			enc_sheep[i] -= 1
			qty -= 1
	return true
var last_event := ""
var _acc := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 7
	_init_market()
	_load_news()
	t_hold = [5, 0, 0, 0]  # 起始5只C羊
	_load_enc()
	_rebuild_enc()
	_sync()
	if not is_inside_tree():
		return  # headless 单测：无场景树，跳过定时器
	var tm := get_tree().create_timer(DAY_SECONDS)
	tm.timeout.connect(_on_day)
	var ft := get_tree().create_timer(FAST_SECONDS)
	ft.timeout.connect(_on_fast)
	# 启动必来一条市场消息，偶发奇遇
	news_feed.insert(0, I18n.t("第%d天 📰 市场开张，低买高卖才是王道！") % 1)
	if _rng.randf() < 0.3:
		_make_offer()
		offer_changed.emit()

func _on_fast() -> void:
	# 高频微抖动让行情持续跳动
	for nm in m_names:
		var ti: int = "cbas".find(nm[6])
		var p: float = m_prices[nm]
		p *= 1.0 + (_rng.randf() - 0.5) * 0.01
		m_prices[nm] = clampf(p, TIER_MIN[ti], TIER_MAX[ti])
	for ti in range(4):
		var tp := tier_price(ti)
		t_hist[ti].append(tp)
		if t_hist[ti].size() > 120:
			t_hist[ti].pop_front()
	price_changed.emit()
	# 高频推送搞笑新闻
	if not news_bank.is_empty() and _rng.randf() < 0.25:
		news_feed.insert(0, (I18n.t("第%d天 ") % day) + news_bank[_rng.randi() % news_bank.size()])
		if news_feed.size() > 40:
			news_feed.pop_back()
	var ft := get_tree().create_timer(FAST_SECONDS)
	ft.timeout.connect(_on_fast)

func _on_day() -> void:
	tick_day()
	var tm := get_tree().create_timer(DAY_SECONDS)
	tm.timeout.connect(_on_day)

func _init_market() -> void:
	for ti in range(4):
		for i in range(1, 17):
			var nm := "sheep_%s%d" % ["cbas"[ti], i]
			m_names.append(nm)
			m_base[nm] = [100.0, 200.0, 400.0, 800.0][ti]
			m_prices[nm] = m_base[nm]
			m_mom[nm] = 0.0
			m_hist[nm] = [m_base[nm]]
			if not holdings.has(nm):
				holdings[nm] = 0

func _sync() -> void:
	var s := 0
	for h in t_hold:
		s += int(h)
	adults = s
	_check_ach()

func season() -> int:
	return int((day - 1) / SEASON_DAYS) % 4

func total_cap() -> int:
	var c := 0
	for t in pasture_tiers:
		c += CAP[clampi(int(t), 0, CAP.size() - 1)]
	return c

# 牧区品阶加成：高品阶牧区加速成长与产毛
func pasture_bonus() -> float:
	var s := 0
	for t in pasture_tiers:
		s += int(t)
	return float(s) / float(maxi(1, pasture_tiers.size()))

func _w(arr: Array) -> float:
	var n := 0
	var acc := 0.0
	for i in range(flock.size()):
		n += int(flock[i])
		acc += float(flock[i]) * float(arr[i])
	if n <= 0:
		return 1.0
	return acc / float(n)



func tick_day() -> void:
	day += 1
	money = maxf(0.0, money - float(adults + lambs.size()) * FEED_COST[feed_tier])
	var nl: Array = []
	for t in lambs:
		if t <= 1:
			t_hold[0] = int(t_hold[0]) + 1
		else:
			nl.append(t - 1)
	lambs = nl
	_sync()
	if adults + lambs.size() < total_cap():
		var expect := float(adults) * BREED_RATE * _w(BREED_FERT) * (1.0 + 0.25 * pasture_bonus())
		var born := 0
		for i in range(int(expect)):
			born += 1
		if _rng.randf() < (expect - float(int(expect))):
			born += 1
		for b in range(born):
			if adults + lambs.size() < total_cap():
				lambs.append(GROW_DAYS)
	if day % SHEAR_DAYS == 0 and adults > 0:
		var pb := 1.0 + 0.2 * pasture_bonus()
		# 羊毛按品阶产出，S羊产丝单独；受饲料毛质+品质+牧区加成
		for ti in range(3):
			wool_tier[ti] += float(t_hold[ti]) * WOOL_YIELD[ti] * FEED_WOOL[clampi(feed_tier, 0, 3)] * t_qual[ti] * pb
		wool_silk += float(t_hold[3]) * WOOL_YIELD[3] * FEED_WOOL[clampi(feed_tier, 0, 3)] * t_qual[3] * pb
	while adults > total_cap():
		t_hold[0] = int(t_hold[0]) - 1
		if int(t_hold[0]) < 0: t_hold[0] = 0
		_unassign_breeds(0, 1)
		_sync()
		money += tier_sell(0) * 0.7
	market_tick()
	maybe_offer()
	maybe_event()
	_check_ach()
	money_changed.emit(money)
	day_passed.emit(day)

# 行情tick：GBM+均值回归+动量+板块轮动+事件+泡沫
func market_tick() -> void:
	var vol := 0.03
	if m_man > 0:
		m_man -= 1
		vol *= 1.6
		if m_man == 0:
			for nm0 in m_names:
				m_prices[nm0] *= 0.8
			event_happened.emit(I18n.t("💥 泡沫破裂！全板块崩盘，抄底或割肉？"))
	elif _rng.randf() < 0.03:
		m_man = _rng.randi_range(8, 15)
		event_happened.emit(I18n.t("🚀 羊牛来了！狂热期价格飞涨，小心回调"))
	for nm in m_names:
		var ti: int = "cbas".find(nm[6])
		var base: float = m_base[nm]
		var mom: float = m_mom[nm]
		mom = mom * 0.9 + (_rng.randf() - 0.5) * 0.02
		if m_man > 0:
			mom += 0.02
		# 板块轮动：品阶轮流热
		mom += 0.006 * sin(float(day) / 15.0 + float(ti) * PI / 2.0)
		var p: float = m_prices[nm]
		p *= 1.0 + mom + vol * (_rng.randf() + _rng.randf() - 1.0)
		p += (base - p) * 0.008  # 弱均值回归：保留趋势，避免贴顶/贴底反转
		m_prices[nm] = clampf(p, TIER_MIN[ti], TIER_MAX[ti])
		m_mom[nm] = mom
		var h: Array = m_hist[nm]
		h.append(m_prices[nm])
		if h.size() > 120:
			h.pop_front()
	# 随机新闻梗冲击
	if _rng.randf() < 0.3:
		var n = NEWS[_rng.randi() % NEWS.size()]
		var mom2: float = float(n.mom)
		if int(n.ti) < 0:
			for nm2 in m_names:
				m_mom[nm2] += mom2
		else:
			for nm2 in m_names:
				if "cbas".find(nm2[6]) == int(n.ti):
					m_mom[nm2] += mom2
		event_happened.emit("📰 " + I18n.t(str(n.t)))
		news_feed.insert(0, (I18n.t("第%d天 ") % day) + I18n.t(str(n.t)))
		if news_feed.size() > 40:
			news_feed.pop_back()
	# 品阶行情历史+品阶挂单撮合
	for ti in range(4):
		t_qual[ti] = clampf(t_qual[ti] + (_rng.randf() - 0.5) * 0.02, 0.8, 1.25)
		var tp := tier_price(ti)
		t_hist[ti].append(tp)
		if t_hist[ti].size() > 120:
			t_hist[ti].pop_front()
	var tdone: Array = []
	for o in t_orders:
		var tp2 := tier_price(int(o.ti))
		if o.side == "sell" and tp2 >= o.price:
			tdone.append(o)
			t_hold[int(o.ti)] -= int(o.qty)
			money += tp2 * float(o.qty)
			order_filled.emit("品阶%s卖单成交 x%d @%.0f" % ["CBAS"[int(o.ti)], o.qty, tp2])
		elif o.side == "buy" and tp2 <= o.price:
			var cost := tp2 * float(o.qty)
			if money >= cost:
				tdone.append(o)
				money -= cost
				t_hold[int(o.ti)] += int(o.qty)
				order_filled.emit("品阶%s买单成交 x%d @%.0f" % ["CBAS"[int(o.ti)], o.qty, tp2])
	for o in tdone:
		t_orders.erase(o)
	# 限价单撮合
	var done: Array = []
	for o in orders:
		var mp: float = m_prices[o.breed]
		if o.side == "sell" and mp >= o.price:
			done.append(o)
			holdings[o.breed] = int(holdings[o.breed]) - int(o.qty)
			money += mp * float(o.qty)
			order_filled.emit("限价卖单成交 %s x%d @%.0f" % [o.breed, o.qty, mp])
		elif o.side == "buy" and mp <= o.price:
			var cost := mp * float(o.qty)
			if money >= cost:
				done.append(o)
				money -= cost
				holdings[o.breed] = int(holdings[o.breed]) + int(o.qty)
				order_filled.emit("限价买单成交 %s x%d @%.0f" % [o.breed, o.qty, mp])
	for o in done:
		orders.erase(o)
	price_changed.emit()

func place_sell_order(breed: String, qty: int, price: float) -> bool:
	if int(holdings.get(breed, 0)) < qty:
		return false
	orders.append({"breed": breed, "side": "sell", "qty": qty, "price": price})
	return true

func place_buy_order(breed: String, qty: int, price: float) -> bool:
	orders.append({"breed": breed, "side": "buy", "qty": qty, "price": price})
	return true

func cancel_order(o: Dictionary) -> void:
	orders.erase(o)

func net_worth() -> float:
	var v := money
	for nm in m_names:
		v += m_prices[nm] * float(holdings.get(nm, 0))
	return v

func ma(breed: String, n: int) -> float:
	var h: Array = m_hist[breed]
	var cnt := mini(n, h.size())
	if cnt <= 0:
		return 0.0
	var s := 0.0
	for i in range(h.size() - cnt, h.size()):
		s += float(h[i])
	return s / float(cnt)



func buy_pasture() -> bool:
	var n := pasture_tiers.size()
	var cost := PASTURE_COST_BASE * pow(PASTURE_COST_MUL, float(n - 1))
	if money < cost:
		return false
	money -= cost
	pasture_tiers.append(0)
	pastures = pasture_tiers.size()
	money_changed.emit(money)
	pasture_added.emit(n, 0)
	return true

func upgrade_pasture(i: int) -> bool:
	if i < 0 or i >= pasture_tiers.size():
		return false
	var t := int(pasture_tiers[i])
	if t >= CAP.size() - 1:
		return false
	pasture_tiers[i] = t + 1
	money_changed.emit(money)
	pasture_upgraded.emit(i, t + 1)
	return true

func set_feed(tier: int) -> void:
	feed_tier = clampi(tier, 0, FEED_COST.size() - 1)

func maybe_event() -> void:
	var r := _rng.randf()
	if r < 0.3:
		var pick := _rng.randi_range(0, 9)
		match pick:
			0:
				var loss := _rng.randi_range(1, 2)
				var lost := 0
				for i in range(loss):
					if int(t_hold[0]) > 0:
						t_hold[0] = int(t_hold[0]) - 1
						if _unassign_breeds(0, 1):
							lost += 1
				_sync()
				money_changed.emit(money)
				last_event = "狼袭！丢失 %d 只羊" % max(lost, 1)
			1:
				last_event = "疾病爆发，羊群健康下降"
			2:
				price_mult = 2.0
				last_event = "市场暴涨！羊价×2"
			3:
				price_mult = 0.5
				last_event = "市场饱和，羊价×0.5"
			4:
				money += 150.0
				last_event = "游客来访 +150 金"
			5:
				last_event = "风调雨顺，繁殖加快"
			6:
				var loss2 := 1
				for i in range(loss2):
					if int(flock[1]) > 0: flock[1] = int(flock[1]) - 1
				_sync()
				last_event = "狼群出没，萨福克丢 1 只"
			7:
				money += 300.0
				last_event = "商人高价收购 +300 金"
			8:
				wool_tier[0] += 5.0
				last_event = "羊毛节预热，C羊毛库存 +5"
			9:
				lambs.append(GROW_DAYS)
				last_event = "配种旺季，多产一只羔"
		event_happened.emit(I18n.t(last_event))
	price_mult += (1.0 - price_mult) * 0.1

# 里程碑/成就：一次性达成发奖励
const ACH := [
	{"id": "flock10", "t": "羊群达到10只", "reward": 200.0},
	{"id": "flock50", "t": "羊群达到50只", "reward": 800.0},
	{"id": "flock200", "t": "羊群达到200只", "reward": 3000.0},
	{"id": "money10k", "t": "资产达到1万", "reward": 1500.0},
	{"id": "land8", "t": "拥有8块牧区", "reward": 1200.0},
	{"id": "codex32", "t": "图鉴解锁32品种", "reward": 2000.0},
	{"id": "codex64", "t": "图鉴集齐64品种", "reward": 10000.0},
]

func _check_ach() -> void:
	var total := adults + lambs.size()
	for a in ACH:
		var id: String = str(a.id)
		if ach_done.get(id, false):
			continue
		var hit := false
		match id:
			"flock10": hit = total >= 10
			"flock50": hit = total >= 50
			"flock200": hit = total >= 200
			"money10k": hit = money >= 10000.0
			"land8": hit = pastures >= 8
			"codex32": hit = unlocked.size() >= 32
			"codex64": hit = unlocked.size() >= 64
		if hit:
			ach_done[id] = true
			money += float(a.reward)
			money_changed.emit(money)
			event_happened.emit(I18n.t("🏆 成就达成：%s +%.0f金") % [I18n.t(a.t), float(a.reward)])

const SAVE_PATH := "user://gogot_save.json"

func unlock_breed(nm: String) -> void:
	if not unlocked.has(nm):
		unlocked[nm] = true
		breed_unlocked.emit(nm)

func save_game() -> bool:
	var data := {
		"money": money, "day": day, "flock": flock, "lambs": lambs,
		"pasture_tiers": pasture_tiers, "feed_tier": feed_tier,
		"price_mult": price_mult, "pastures": pastures,
		"unlocked": unlocked,
		"m_prices": m_prices, "m_hist": m_hist, "holdings": holdings, "orders": orders, "m_mom": m_mom,
		"t_hold": t_hold, "t_qual": t_qual, "wool_tier": wool_tier, "wool_silk": wool_silk, "t_orders": t_orders,
		"enc_sheep": enc_sheep, "enc_breed": enc_breed,
		"ach_done": ach_done, "m_man": m_man,
		"save_ver": 2,
		"save_time": Time.get_unix_time_from_system(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	event_happened.emit(I18n.t("游戏已保存"))
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if data == null:
		return false
	money = float(data.money)
	day = int(data.day)
	flock = []
	for b in data.flock:
		flock.append(int(b))
	lambs = []
	for t in data.lambs:
		lambs.append(int(t))
	pasture_tiers = []
	for t in data.pasture_tiers:
		pasture_tiers.append(int(t))
	pastures = int(data.pastures)
	feed_tier = int(data.feed_tier)
	price_mult = float(data.price_mult)
	unlocked = {}
	if data.get("unlocked") != null:
		for k in data.unlocked:
			unlocked[k] = true
	if data.get("m_prices") != null:
		m_prices = data.m_prices
	if data.get("m_hist") != null:
		m_hist = data.m_hist
	if data.get("holdings") != null:
		holdings = data.holdings
	if data.get("orders") != null:
		orders = data.orders
	if data.get("m_mom") != null:
		m_mom = data.m_mom
	if data.get("t_hold") != null:
		t_hold = data.t_hold
	if data.get("t_qual") != null:
		t_qual = data.t_qual
	if data.get("wool_tier") != null:
		wool_tier = data.wool_tier
	if data.get("wool_silk") != null:
		wool_silk = float(data.wool_silk)
	if data.get("t_orders") != null:
		t_orders = data.t_orders
	if data.get("enc_sheep") != null:
		enc_sheep = data.enc_sheep
	if data.get("enc_breed") != null:
		enc_breed = data.enc_breed
	else:
		_rebuild_enc()
	ach_done = {}
	if data.get("ach_done") != null:
		for k in data.ach_done:
			ach_done[k] = true
	m_man = int(data.get("m_man", 0))
	# 离线结算：按真实时间补天数与产出（封顶60天，收益×0.8）
	if data.get("save_time") != null:
		var elapsed := Time.get_unix_time_from_system() - float(data.save_time)
		var od := clampi(int(elapsed / DAY_SECONDS), 0, OFFLINE_MAX)
		if od > 0:
			var money0 := money
			var w0 := [wool_tier[0], wool_tier[1], wool_tier[2], wool_silk]
			for i in range(od):
				tick_day()
			money = money0 + (money - money0) * OFFLINE_RATE
			for ti in range(3):
				wool_tier[ti] = w0[ti] + (wool_tier[ti] - w0[ti]) * OFFLINE_RATE
			wool_silk = w0[3] + (wool_silk - w0[3]) * OFFLINE_RATE
			var gain: float = (wool_tier[0] + wool_tier[1] + wool_tier[2] + wool_silk) - (w0[0] + w0[1] + w0[2] + w0[3])
			event_happened.emit(I18n.t("离线%d天(收益80%%)，产毛+%.0f，现金%d") % [od, gain, int(money)])
	_sync()
	money_changed.emit(money)
	state_loaded.emit()
	event_happened.emit(I18n.t("读档完成"))
	return true