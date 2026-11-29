from PIL import Image, ImageDraw
# preview only: how a Charm card will look (frame image + icon image). Final text is drawn by the game, not here.
frame = Image.open("assets/art/ui/card_charm.png").convert("RGBA")
print("frame", frame.size)
W, H = 132 * 2, 184 * 2
card = frame.resize((W, H), Image.LANCZOS)
import numpy as np
a = np.asarray(card.convert("RGB")).astype(int)
# the art window is the large dark rectangle in the upper part: find it by darkness inside the frame
dark = (a.sum(axis=2) < 200)
ys, xs = np.where(dark[: int(H * 0.62), int(W * 0.12): int(W * 0.88)])
x0, x1 = xs.min() + int(W * 0.12), xs.max() + int(W * 0.12); y0, y1 = ys.min(), ys.max()
print("art window", (x0, y0, x1, y1))
icon = Image.open("assets/art/charms/red_lantern.png").convert("RGBA")
ww, wh = x1 - x0, y1 - y0
s = min(ww / icon.width, wh / icon.height) * 0.92
icon = icon.resize((int(icon.width * s), int(icon.height * s)), Image.LANCZOS)
card.alpha_composite(icon, (x0 + (ww - icon.width) // 2, y0 + (wh - icon.height) // 2))
bg = Image.new("RGB", (W + 20, H + 20), (18, 51, 41)); bg.paste(card, (10, 10), card)
bg.save("/tmp/artgen/card_preview.png")
