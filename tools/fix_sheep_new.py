# -*- coding: utf-8 -*-
"""修复7个羊素材：边缘洪水填充抠背景(保白身) -> 裁透明框 -> 降采样到32高 -> assets/props/"""
from PIL import Image
import numpy as np
from collections import deque
from scipy import ndimage

FILES = ["sheep_c1", "sheep_c7", "sheep_b1", "sheep_b7", "sheep_b15", "sheep_a7", "sheep_s10"]
RAW = r"E:\strataprj\gogot\raw_assets\%s.png"
OUT = r"E:\strataprj\gogot\assets\props\%s.png"
TOL = 4.0
H = 32

for nm in FILES:
    im = np.array(Image.open(RAW % nm).convert("RGB")).astype(int)
    h, w, _ = im.shape
    border = np.concatenate([im[0, :, :], im[-1, :, :], im[:, 0, :], im[:, -1, :]])
    bg = border.mean(axis=0)
    dist = np.sqrt(((im - bg) ** 2).sum(axis=2))
    reach = np.zeros((h, w), bool)
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            if dist[y, x] <= TOL and not reach[y, x]:
                reach[y, x] = True; dq.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if dist[y, x] <= TOL and not reach[y, x]:
                reach[y, x] = True; dq.append((y, x))
    while dq:
        y, x = dq.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not reach[ny, nx] and dist[ny, nx] <= TOL:
                reach[ny, nx] = True; dq.append((ny, nx))
    sheep = ~reach
    # 去除背景噪声留下的小斑点，只保留较大连通域
    lab, n = ndimage.label(sheep)
    if n > 1:
        sizes = ndimage.sum(sheep, lab, index=range(1, n + 1))
        keep = np.zeros(n + 1, bool)
        keep[1:][sizes >= 300] = True
        sheep = keep[lab]
    alpha = sheep.astype(np.uint8) * 255
    ys, xs = np.where(alpha > 0)
    if len(xs) == 0:
        print("EMPTY", nm); continue
    minx, maxx, miny, maxy = xs.min(), xs.max(), ys.min(), ys.max()
    crop = im[miny:maxy + 1, minx:maxx + 1].astype(np.uint8)
    ca = alpha[miny:maxy + 1, minx:maxx + 1]
    ch, cw = crop.shape[:2]
    tw = max(1, int(round(H * cw / ch)))
    # 与 import_sheep64 相同的点采样降采样
    out = np.zeros((H, tw, 4), np.uint8)
    for ty in range(H):
        sy = min(int(ty * ch / H), ch - 1)
        for tx in range(tw):
            sx = min(int(tx * cw / tw), cw - 1)
            out[ty, tx] = [crop[sy, sx][0], crop[sy, sx][1], crop[sy, sx][2], ca[sy, sx]]
    Image.fromarray(out, "RGBA").save(OUT % nm)
    print("OK", nm, "%dx%d" % (tw, H), "sheep_frac %.3f" % alpha.mean())
print("DONE")