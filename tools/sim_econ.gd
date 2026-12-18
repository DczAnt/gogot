extends SceneTree

# 完整经济模拟：市场波动+奇遇高价收购+产毛卖毛+繁殖，检验平衡
func _initialize():
	var e := Node.new()
	e.set_script(load("res://scripts/economy.gd"))
	get_root().add_child(e)
	await process_frame
	print("SIM start money=", e.money, " hold=", e.t_hold)
	var offers := 0
	var bought := 0
	for d in range(300):
		e.tick_day()
		# 奇遇：有钱就接受高价收购
		if not e.offer.is_empty():
			e.accept_offer()
			offers += 1
		# 羊毛攒够就卖
		for ti in range(4):
			if ti < 3 and e.wool_tier[ti] > 10:
				e.trade_wool(ti, "sell", int(e.wool_tier[ti]))
			elif ti == 3 and e.wool_silk > 5:
				e.trade_wool(3, "sell", int(e.wool_silk))
		# 有余钱低位补C羊（市场介入）
		if e.money > 800 and d % 20 == 0:
			var before: int = e.t_hold[0]
			e.trade_tier(0, "buy", 3)
			if e.t_hold[0] > before:
				bought += 1
		if d % 50 == 0:
			print("SIM day", d, " money=", e.money, " net=", e.net_worth(), " hold=", e.t_hold, " qual=", e.t_qual)
	print("SIM offers_accepted=", offers, " buy_rounds=", bought)
	print("SIM final money=", e.money, " net=", e.net_worth())
	print("SIM DONE")
	quit()