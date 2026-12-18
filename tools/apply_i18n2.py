# -*- coding: utf-8 -*-
import io, os

R = {}
R["market.gd"] = [
	('\tnt.text = "📰 市场消息"', '\tnt.text = I18n.t("📰 市场消息")'),
	('offer_l.text = "奇遇！神秘商人高价收购 %s 品阶羊 x%d，单价 %.0f（市价%.1f倍）。接受？" %',
	 'offer_l.text = I18n.t("奇遇！神秘商人高价收购 %s 品阶羊 x%d，单价 %.0f（市价%.1f倍）。接受？") %'),
	('offer_l.text = "奇遇！毛商高价收购 %s 羊毛 x%d，单价 %.0f。接受？" %',
	 'offer_l.text = I18n.t("奇遇！毛商高价收购 %s 羊毛 x%d，单价 %.0f。接受？") %'),
	('_btn(ob, "接受",', '_btn(ob, I18n.t("接受"),'),
	('_btn(ob, "忽略",', '_btn(ob, I18n.t("忽略"),'),
	('\t\ttier_hlabels[ti].text = "持%d" %', '\t\ttier_hlabels[ti].text = I18n.t("持%d") %'),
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
print("I18N2 DONE")