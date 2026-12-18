extends SceneTree

# 养羊经济循环数值模拟（含饲料品阶回收口），验证"放羊娃逆袭"闭环可行/平衡。
# 饲料：每日成本=只数×档价；成长/繁殖×档加成；钱不够自动降档。
const DAYS := 365
const PASTURE_COST_BASE := 500.0
const PASTURE_COST_MUL := 1.6
const CAP := [20, 35, 50, 70]
const SHEEP_PRICE := 100.0
const WOOL_PRICE := 30.0
const BREED_RATE := 0.05
const GROW_DAYS := 30
const SHEAR_DAYS := 20
# 饲料档：成本/只/日 与 成长加成
const FEED_COST := [0.0, 1.0, 2.0, 3.0, 4.0]
const FEED_GROW := [1.0, 1.10, 1.25, 1.40, 1.55]

func _initialize():
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var money := 200.0
	var adults := 5
	var lambs: Array = []
	var pastures := 1
	var day := 0
	var feed_tier := 1
	var log := []

	while day < DAYS:
		day += 1
		var wave := 1.0 + 0.25 * sin(day * 2.0 * PI / 7.0) + (rng.randf() - 0.5) * 0.1
		var total_cap := 0
		for p in range(pastures):
			total_cap += CAP[0]

		# 只在有余钱时投喂（不负债），验证饲料作为盈余投资
		var target_tier := 1  # 对照实验：全程只喂廉价档，验证其可负担且回本
		var feed_n := adults + lambs.size()
		while target_tier > 0 and float(feed_n) * FEED_COST[target_tier] > money:
			target_tier -= 1
		feed_tier = target_tier

		# 饲料成本（经济回收口）
		money -= float(adults + lambs.size()) * FEED_COST[feed_tier]
		var grow_mul: float = FEED_GROW[feed_tier]

		# 羔成长（饲料加速）
		var grow_speed := 1.0 + (grow_mul - 1.0)
		var new_lambs: Array = []
		for t in lambs:
			if float(t) <= grow_speed:
				adults += 1
			else:
				new_lambs.append(int(float(t) - grow_speed))
		lambs = new_lambs

		# 繁殖（饲料加成）
		if adults + lambs.size() < total_cap:
			var expect := float(adults) * BREED_RATE * grow_mul
			for i in range(int(expect)):
				lambs.append(GROW_DAYS)
			if rng.randf() < (expect - float(int(expect))):
				lambs.append(GROW_DAYS)

		# 剪毛卖毛
		if day % SHEAR_DAYS == 0 and adults > 0:
			money += adults * WOOL_PRICE * wave

		# 超容量淘汰
		while adults > total_cap:
			adults -= 1
			money += SHEEP_PRICE * 0.7 * wave

		# 补羊到容量
		while adults + lambs.size() < total_cap and money >= SHEEP_PRICE:
			money -= SHEEP_PRICE
			adults += 1

		# 扩产买牧区
		var next_cost := PASTURE_COST_BASE * pow(PASTURE_COST_MUL, float(pastures - 1))
		if adults >= total_cap * 0.8 and money >= next_cost:
			money -= next_cost
			pastures += 1

		if day % 30 == 0:
			log.append([day, int(money), adults, lambs.size(), pastures, feed_tier])

	for row in log:
		print("SIM day=%d money=%d adult=%d lamb=%d pasture=%d feed=%d" % [row[0], row[1], row[2], row[3], row[4], row[5]])
	var last: Array = log[log.size() - 1]
	print("SIM final money=%d adult=%d pasture=%d feed=%d" % [last[1], last[2], last[4], last[5]])
	print("SIM verdict money_positive=", money > 0)
	print("SIM verdict grew=", last[2] > 5 and last[4] > 1)
	quit()