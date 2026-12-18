# -*- coding: utf-8 -*-
"""把UI脚本的中文文案接到 I18n.t()；每处必须精确命中一次"""
import io

R = {}

R["hud.gd"] = [
	('\t_hbtn(hb, "读档", UI.BROWN, func(): Economy.load_game(); _refresh())',
	 '\t_hbtn(hb, "读档", UI.BROWN, func(): Economy.load_game(); _refresh())\n\t_hbtn(hb, I18n.t("EN"), UI.BROWN, func(): I18n.toggle())'),
	('\tday_l.text = "第%d天 %s" % [Economy.day, sn[Economy.season()]]',
	 '\tday_l.text = I18n.t("第%d天 %s") % [Economy.day, I18n.t(sn[Economy.season()])]'),
	('\tl.text = "买到 " + cn',
	 '\tl.text = I18n.t("买到 ") + I18n.t(cn)'),
	('\t\tfb.text = f\n',
	 '\t\tfb.text = I18n.t(f)\n'),
	('\tle.placeholder_text = "搜索"',
	 '\tle.placeholder_text = I18n.t("搜索")'),
	('\ttitle.text = "🐑 玩法指南"',
	 '\ttitle.text = I18n.t("__HELP__")'),
	('\tbody.text = """核心循环',
	 '\tbody.text = I18n.t("__HELP__")\nvar _unused_zh := """核心循环'),
	('\tclose.text = "知道了"',
	 '\tclose.text = I18n.t("知道了")'),
]

R["panel.gd"] = [
	('\tclose.text = "关闭"', '\tclose.text = I18n.t("关闭")'),
	('\t_sec(buy_v, "买入（便宜优先）")', '\t_sec(buy_v, I18n.t("买入（便宜优先）"))'),
	('\t_sec(sell_v, "卖出（价高优先）")', '\t_sec(sell_v, I18n.t("卖出（价高优先）"))'),
	('"t": "买羊%s %d/基%d" %', '"t": I18n.t("买羊%s %d/基%d") %'),
	('"t": "买饲料%d %d/日" %', '"t": I18n.t("买饲料%d %d/日") %'),
	('"t": "买地 %d" %', '"t": I18n.t("买地 %d") %'),
	('"t": "卖羊%s %d/基%d (持%d)" %', '"t": I18n.t("卖羊%s %d/基%d (持%d)") %'),
	('"t": "卖毛%s %d (%d)" %', '"t": I18n.t("卖毛%s %d (%d)") %'),
	('_row_btn(sell_v, "暂无可卖"', '_row_btn(sell_v, I18n.t("暂无可卖")'),
]

R["market.gd"] = [
	('\tnt.text = "📰 市场消息"', '\tnt.text = I18n.t("📰 市场消息")'),
	('offer_l.text = "奇遇！神秘商人高价收购 %s 品阶羊 x%d，单价 %.0f（市价%.1f倍）。接受？" %',
	 'offer_l.text = I18n.t("奇遇！神秘商人高价收购 %s 品阶羊 x%d，单价 %.0f（市价%.1f倍）。接受？") %'),
	('offer_l.text = "奇遇！毛商高价收购 %s 羊毛 x%d，单价 %.0f。接受？" %',
	 'offer_l.text = I18n.t("奇遇！毛商高价收购 %s 羊毛 x%d，单价 %.0f。接受？") %'),
	('_btn(ob, "接受",', '_btn(ob, I18n.t("接受"),'),
	('_btn(ob, "忽略",', '_btn(ob, I18n.t("忽略"),'),
	('\t tier_hlabels[ti].text = "持%d" %', '\t tier_hlabels[ti].text = I18n.t("持%d") %'),
]

R["codex.gd"] = [
	('\ttitle.text = "羊毛图鉴"', '\ttitle.text = I18n.t("羊毛图鉴")'),
	('\tprog_l.text = "已解锁 %d / %d" %', '\tprog_l.text = I18n.t("已解锁 %d / %d") %'),
	('\tnm.text = b.cn if unlocked else "？？？"', '\tnm.text = I18n.t(b.cn) if unlocked else I18n.t("？？？")'),
	('\ttr.text = TIER_NAME[b.ti]', '\ttr.text = I18n.t(TIER_NAME[b.ti])'),
	('\tfl.text = FLAVOR[b.ti][b.i] if unlocked else "拥有该品种的羊后解锁介绍。"',
	 '\tfl.text = I18n.t(FLAVOR[b.ti][b.i]) if unlocked else I18n.t("拥有该品种的羊后解锁介绍。")'),
	('\tbb.text = "购买"', '\tbb.text = I18n.t("购买")'),
]

import os
for fn, pairs in R.items():
    p = os.path.join(r"E:\strataprj\gogot\scripts", fn)
    with io.open(p, encoding="utf-8") as f:
        s = f.read()
    for old, new in pairs:
        n = s.count(old)
        if n != 1:
            raise SystemExit("MISS %d in %s: %r" % (n, fn, old[:40]))
        s = s.replace(old, new)
    with io.open(p, "w", encoding="utf-8", newline="") as f:
        f.write(s)
    print("OK", fn)
print("I18N APPLY DONE")