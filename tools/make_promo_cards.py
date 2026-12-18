# -*- coding: utf-8 -*-
"""推广梗图合成：像素风卡片 = 截图 + 大标题 + 小副标"""
from PIL import Image, ImageDraw, ImageFont
import os

ROOT = r"E:\strataprj\gogot"
IMG = os.path.join(ROOT, "store", "promo_img")
FONT = os.path.join(ROOT, "assets", "fonts", "kuaile.ttf")
PARCH = (245, 235, 208)
BROWN = (128, 82, 38)
DARK = (60, 40, 20)
GREEN = (102, 163, 71)


def card(out, title, sub, shot, W=1080, shot_box=None, accent=BROWN):
    s = Image.open(shot)
    if shot_box:
        s = s.crop(shot_box)
    tw = W - 160
    th = int(tw * s.height / s.width)
    s = s.resize((tw, th), Image.LANCZOS)
    top = 90
    ty = top + th + 60          # 标题中心
    H = ty + 80 + 70 + 40       # 标题+副标+底边
    im = Image.new("RGB", (W, H), PARCH)
    d = ImageDraw.Draw(im)
    d.rectangle([16, 16, W - 17, H - 17], outline=BROWN, width=6)
    d.rectangle([28, 28, W - 29, H - 29], outline=accent, width=2)
    f_big = ImageFont.truetype(FONT, 76)
    f_sub = ImageFont.truetype(FONT, 40)
    sx = (W - tw) // 2
    d.rectangle([sx - 6, top - 6, sx + tw + 6, top + th + 6], outline=BROWN, width=6)
    im.paste(s, (sx, top))
    d.text((W // 2, ty), title, font=f_big, fill=DARK, anchor="mm")
    d.text((W // 2, ty + 80), sub, font=f_sub, fill=BROWN, anchor="mm")
    im.save(os.path.join(IMG, out))
    print("saved", out, W, "x", H)


shot_zh = os.path.join(IMG, "shot_zh.png")
shot_ov = os.path.join(IMG, "shot_overview.png")

card("xhs_a.png", "我把64只羊做成了股市", "像素牧场经营 · 免费Demo · 浏览器即玩", shot_zh)
card("xhs_b.png", "新闻比羊还忙", "1000+条搞笑行情 · 每3秒一跳 · 低买高卖", shot_zh,
     shot_box=(820, 60, 1280, 250))
card("xhs_c.png", "5只羊 → 羊群帝国", "放牧 剪毛 扩圈 逆袭 · 放置也结算", shot_ov)
card("bili_a.png", "我做了款把64只羊当股票养的游戏", "gogot 牧场养羊 · 免费Demo · 链接在评论", shot_zh, W=1280)
print("CARDS DONE")