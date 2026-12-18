# -*- coding: utf-8 -*-
"""i18n 补漏第三批：顶栏/状态栏/economy动态文案/新闻按语言加载"""
import io, os

R = {}

R["hud.gd"] = [
	('_hbtn(hb, "市场", UI.BROWN, _toggle_panel)', '_hbtn(hb, I18n.t("市场"), UI.BROWN, _toggle_panel)'),
	('_hbtn(hb, "图鉴", UI.BROWN, _open_codex)', '_hbtn(hb, I18n.t("图鉴"), UI.BROWN, _open_codex)'),
	('_hbtn(hb, "帮助", UI.BROWN, _toggle_help)', '_hbtn(hb, I18n.t("帮助"), UI.BROWN, _toggle_help)'),
	('_hbtn(hb, "存档", UI.BROWN, func(): Economy.save_game())', '_hbtn(hb, I18n.t("存档"), UI.BROWN, func(): Economy.save_game())'),
	('_hbtn(hb, "读档", UI.BROWN, func(): Economy.load_game(); _refresh())', '_hbtn(hb, I18n.t("读档"), UI.BROWN, func(): Economy.load_game(); _refresh())'),
	('event_l.text = Economy.last_event', 'event_l.text = I18n.t(Economy.last_event)'),
]

R["market.gd"] = [
	('gl.text = gnames[g]', 'gl.text = I18n.t(gnames[g])'),
]

R["economy.gd"] = [
	('event_happened.emit("牧区已满，先扩地/升级再买羊")', 'event_happened.emit(I18n.t("牧区已满，先扩地/升级再买羊"))', 2),
	('event_happened.emit("买到 %s 品阶羊%s，解锁图鉴" % ["CBAS"[ti], "·" + got if got != "" else ""])',
	 'event_happened.emit(I18n.t("买到 %s 品阶羊%s，解锁图鉴") % ["CBAS"[ti], "·" + got if got != "" else ""])', 1),
	('event_happened.emit("金币不足，买不起 %s（需%d）" % [nm, int(p)])',
	 'event_happened.emit(I18n.t("金币不足，买不起 %s（需%d）") % [nm, int(p)])', 1),
	('event_happened.emit("买到 %s，图鉴解锁" % nm)',
	 'event_happened.emit(I18n.t("买到 %s，图鉴解锁") % nm)', 1),
	('news_feed.insert(0, "第1天 📰 市场开张，低买高卖才是王道！")',
	 'news_feed.insert(0, I18n.t("第%d天 📰 市场开张，低买高卖才是王道！") % 1)', 1),
	('news_feed.insert(0, "第%d天 " % day + news_bank[_rng.randi() % news_bank.size()])',
	 'news_feed.insert(0, (I18n.t("第%d天 ") % day) + news_bank[_rng.randi() % news_bank.size()])', 1),
	('event_happened.emit("💥 泡沫破裂！全板块崩盘，抄底或割肉？")',
	 'event_happened.emit(I18n.t("💥 泡沫破裂！全板块崩盘，抄底或割肉？"))', 1),
	('event_happened.emit("🚀 羊牛来了！狂热期价格飞涨，小心回调")',
	 'event_happened.emit(I18n.t("🚀 羊牛来了！狂热期价格飞涨，小心回调"))', 1),
	('event_happened.emit("📰 " + str(n.t))', 'event_happened.emit("📰 " + I18n.t(str(n.t)))', 1),
	('news_feed.insert(0, "第%d天 " % day + str(n.t))',
	 'news_feed.insert(0, (I18n.t("第%d天 ") % day) + I18n.t(str(n.t)))', 1),
	('event_happened.emit(last_event)', 'event_happened.emit(I18n.t(last_event))', 1),
	('event_happened.emit("🏆 成就达成：%s +%.0f金" % [a.t, float(a.reward)])',
	 'event_happened.emit(I18n.t("🏆 成就达成：%s +%.0f金") % [I18n.t(a.t), float(a.reward)])', 1),
	('event_happened.emit("游戏已保存")', 'event_happened.emit(I18n.t("游戏已保存"))', 1),
	('event_happened.emit("离线%d天(收益80%%)，产毛+%.0f，现金%d" % [od, gain, int(money)])',
	 'event_happened.emit(I18n.t("离线%d天(收益80%%)，产毛+%.0f，现金%d") % [od, gain, int(money)])', 1),
	('event_happened.emit("读档完成")', 'event_happened.emit(I18n.t("读档完成"))', 1),
	('func _load_news() -> void:\n\tvar f := FileAccess.open("res://news_bank.txt", FileAccess.READ)',
	 'func _load_news() -> void:\n\tvar path := "res://news_bank.txt"\n\tif I18n.lang == "en" and ResourceLoader.exists("res://i18n_news_en.txt"):\n\t\tpath = "res://i18n_news_en.txt"\n\tvar f := FileAccess.open(path, FileAccess.READ)', 1),
	('func tier_price(ti: int) -> float:',
	 'func reload_news() -> void:\n\tnews_bank = []\n\t_load_news()\n\tnews_feed = []\n\tnews_feed.insert(0, I18n.t("第%d天 📰 市场开张，低买高卖才是王道！") % 1)\n\nfunc tier_price(ti: int) -> float:', 1),
]

R["i18n.gd"] = [
	('\tget_tree().reload_current_scene()',
	 '\tvar eco := get_tree().root.get_node_or_null("Economy")\n\tif eco != null and eco.has_method("reload_news"):\n\t\teco.reload_news()\n\tget_tree().reload_current_scene()', 1),
]

for fn, pairs in R.items():
    p = os.path.join(r"E:\strataprj\gogot\scripts", fn)
    with io.open(p, encoding="utf-8") as f:
        s = f.read()
    for item in pairs:
        old, new, cnt = item[0], item[1], (item[2] if len(item) > 2 else 1)
        n = s.count(old)
        if n != cnt:
            raise SystemExit("MISS %d(want %d) in %s: %r" % (n, cnt, fn, old[:40]))
        s = s.replace(old, new)
    with io.open(p, "w", encoding="utf-8", newline="") as f:
        f.write(s)
    print("OK", fn)
print("I18N3 DONE")