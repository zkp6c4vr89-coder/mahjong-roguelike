import sys
import numpy as np
from PIL import Image, ImageFilter
# usage: cut.py in.png out.png [tolerance]
# Removes the flat pink/magenta background by flood-filling from the border (so pink INSIDE a subject is kept),
# feathers the edge, defringes pink spill, trims to the subject.
src, dst = sys.argv[1], sys.argv[2]
tol = float(sys.argv[3]) if len(sys.argv) > 3 else 60.0
im = Image.open(src).convert("RGB")
a = np.asarray(im).astype(np.int32)
h, w, _ = a.shape
# background colour = median of the border pixels
border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
bg = np.median(border, axis=0)
dist = np.sqrt(((a - bg) ** 2).sum(axis=2))
cand = dist < tol
# flood fill from the border through candidate pixels only
from collections import deque
bgmask = np.zeros((h, w), bool)
dq = deque()
for x in range(w):
    for y in (0, h - 1):
        if cand[y, x] and not bgmask[y, x]:
            bgmask[y, x] = True; dq.append((y, x))
for y in range(h):
    for x in (0, w - 1):
        if cand[y, x] and not bgmask[y, x]:
            bgmask[y, x] = True; dq.append((y, x))
while dq:
    y, x = dq.popleft()
    for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
        ny, nx = y + dy, x + dx
        if 0 <= ny < h and 0 <= nx < w and cand[ny, nx] and not bgmask[ny, nx]:
            bgmask[ny, nx] = True; dq.append((ny, nx))
holes = len(sys.argv) > 4 and sys.argv[4] == "holes"
if holes:
    # enclosed background-coloured regions (a coin's hole, a ring's gap): clear any pixel close to the background
    # colour in HUE and saturation, not only those touching the border
    import colorsys
    hsv = np.zeros((h, w, 3), np.float32)
    flat = a.reshape(-1, 3) / 255.0
    mx = flat.max(axis=1); mn = flat.min(axis=1); d = mx - mn
    sat = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    r_, g_, b_ = flat[:, 0], flat[:, 1], flat[:, 2]
    hue = np.zeros(len(flat))
    m = d > 1e-6
    rc = (mx == r_) & m; gc = (mx == g_) & m & ~rc; bc = (mx == b_) & m & ~rc & ~gc
    hue[rc] = ((g_[rc] - b_[rc]) / d[rc]) % 6
    hue[gc] = (b_[gc] - r_[gc]) / d[gc] + 2
    hue[bc] = (r_[bc] - g_[bc]) / d[bc] + 4
    hue = (hue / 6.0).reshape(h, w); sat = sat.reshape(h, w)
    bg_flat = np.array(bg) / 255.0
    bmx, bmn = bg_flat.max(), bg_flat.min()
    bg_h = 0.9   # hot pink / magenta is about 0.90-0.95 in hue
    pinkish = (np.abs(hue - np.median(hue[bgmask]) if bgmask.any() else 0) < 0.04) & (sat > 0.35)
    bgmask = bgmask | pinkish
alpha = np.where(bgmask, 0, 255).astype(np.uint8)
amg = Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(1.2))
# erode the edge by ~1px so the pink halo is trimmed
amg = amg.filter(ImageFilter.MinFilter(3))
rgb = np.asarray(im).astype(np.float32)
al = np.asarray(amg).astype(np.float32) / 255.0
# defringe: on semi-transparent edge pixels, pull the colour away from the background colour
edge = (al > 0.02) & (al < 0.98)
for c in range(3):
    ch = rgb[:, :, c]
    ch[edge] = np.clip((ch[edge] - (1 - al[edge]) * bg[c]) / np.maximum(al[edge], 0.05), 0, 255)
    rgb[:, :, c] = ch
out = np.dstack([rgb.astype(np.uint8), (al * 255).astype(np.uint8)])
img = Image.fromarray(out, "RGBA")
bbox = img.getbbox()
if bbox:
    img = img.crop(bbox)
img.save(dst)
print("cut", src, "->", dst, img.size, "bg", [int(v) for v in bg])
