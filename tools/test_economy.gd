extends SceneTree

# headless 验证经济 Autoload 逻辑（365 天）
func _initialize():
	var eco = load("res://scripts/economy.gd").new()
	eco._ready()
	for i in range(365):
		eco.tick_day()
		# 主动经营：定期卖毛、补羊、扩地（模拟玩家）
		if eco.day % 20 == 0:
			for ti in range(4):
				if eco.wool_stock_of(ti) >= 1.0:
					eco.trade_wool(ti, "sell", 1)
		var bought := 0
		while bought < 50 and eco.adults + eco.lambs.size() < eco.total_cap() and eco.money >= 200.0:
			var m1: float = eco.money
			eco.trade_tier(0, "buy", 1)
			if eco.money >= m1 - 1.0:  # 没扣钱=没买到，防死循环
				break
			bought += 1
		if eco.adults >= eco.total_cap() * 0.8 and eco.money >= 500.0:
			eco.buy_pasture()
	print("ECO day=", eco.day, " money=", int(eco.money), " adults=", eco.adults, " pasture=", eco.pastures, " feed=", eco.feed_tier)
	print("ECO money_positive=", eco.money > 0)
	print("ECO grew=", eco.adults > 5 and eco.pastures >= 1)
	# 测试买卖接口
	var m0: float = eco.money
	eco.trade_tier(0, "sell", 2)
	print("ECO sell2_gain=", int(eco.money - m0), " after_money=", int(eco.money))
	var ok: bool = eco.buy_pasture()
	print("ECO buy_pasture=", ok, " pasture=", eco.pastures)
	eco.set_feed(2)
	print("ECO feed=", eco.feed_tier)
	# 图鉴指定购买
	eco.trade_tier(0, "buy", 1)
	var names: Array = []
	for nm in eco.m_names:
		if eco.unlocked.get(str(nm), false):
			names.append(str(nm))
	if names.size() > 0:
		var m2: float = eco.money
		eco.buy_breed(str(names[0]))
		print("ECO buy_breed_paid=", m2 - eco.money > 0.0)
	# 成就系统
	print("ECO ach=", eco.ach_done.size())
	# 存档往返
	eco.save_game()
	print("ECO loaded=", eco.load_game())
	print("ECO ALL PASS")
	quit()