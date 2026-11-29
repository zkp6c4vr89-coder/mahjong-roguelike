import os
from PIL import Image, ImageDraw
# Builds the 21 starter-wall tile faces by pasting the GENERATED dot / stick / dragon images onto the GENERATED
# blank tile. Counts are exact because each copy is one paste. Output size is 2x the game's 56 x 80 face (112 x 160).
P = "assets/art/parts/"
OUT = "assets/art/tiles/"
W, H = 112, 160
LAYOUTS = {1: [1], 2: [1, 1], 3: [1, 1, 1], 4: [2, 2], 5: [2, 1, 2], 6: [2, 2, 2], 7: [1, 2, 2, 2], 8: [2, 2, 2, 2], 9: [3, 3, 3]}
blank = Image.open(P + "blank_tile.png").convert("RGBA")
blank = blank.resize((W, H), Image.LANCZOS)
dot = Image.open(P + "dot_blue.png").convert("RGBA")
stick = Image.open(P + "stick_green.png").convert("RGBA")
dragons = {k: Image.open(P + f"dragon_{k}.png").convert("RGBA") for k in ("red", "green")}
frame = Image.open(P + "dragon_white_frame.png").convert("RGBA")

def fit(img, w, h):
    s = min(w / img.width, h / img.height)
    return img.resize((max(1, int(img.width * s)), max(1, int(img.height * s))), Image.LANCZOS)

def paste_center(base, img, cx, cy):
    base.alpha_composite(img, (int(cx - img.width / 2), int(cy - img.height / 2)))

def suit_face(kind, rank):
    face = blank.copy()
    rows = LAYOUTS[rank]
    if kind == "bamboo" and rank == 3:
        rows = [1, 2]   # one stick on top, two below (a single column of three reads as one bar)
    n_rows = len(rows)
    if kind == "circle":
        size = 30 if rank <= 3 else (26 if rank <= 6 else 22)
        item = fit(dot, size, size)
    else:
        size_h = 40 if rank <= 3 else (32 if rank <= 6 else 26)
        item = fit(stick, 28, size_h)
    top, bottom = 22, H - 24
    step = (bottom - top) / max(n_rows, 1)
    if n_rows == 1:
        ys = [H / 2 - 4]
    else:
        ys = [top + step * (i + 0.5) for i in range(n_rows)]
    placed = 0
    for ri, n in enumerate(rows):
        gap = 30
        for k in range(n):
            x = W / 2 + (k - (n - 1) / 2.0) * gap
            paste_center(face, item, x, ys[ri])
            placed += 1
    assert placed == rank, (kind, rank, placed)
    return face, placed

def dragon_face(name):
    face = blank.copy()
    if name == "white":
        f = fit(frame, 74, 110)
        paste_center(face, f, W / 2, H / 2 - 4)
    else:
        d = fit(dragons[name], 76, 112)
        paste_center(face, d, W / 2, H / 2 - 4)
    return face

counts = {}
for r in range(1, 10):
    f, n = suit_face("circle", r); f.save(OUT + f"circle_{r}.png"); counts[f"circle_{r}"] = n
for r in range(1, 10):
    f, n = suit_face("bamboo", r); f.save(OUT + f"bamboo_{r}.png"); counts[f"bamboo_{r}"] = n
for nm in ("red", "green", "white"):
    dragon_face(nm).save(OUT + f"dragon_{nm}.png")
print("counts:", counts)
# contact sheet at real in-game size (56 x 80) and at 2x
names = [f"circle_{r}" for r in range(1, 10)] + [f"bamboo_{r}" for r in range(1, 10)] + ["dragon_red", "dragon_green", "dragon_white"]
for scale, label in ((1, "real"), (2, "2x")):
    tw, th = 56 * scale, 80 * scale
    cols = 9
    sheet = Image.new("RGB", (cols * (tw + 8) + 8, 3 * (th + 8) + 8), (18, 51, 41))
    for i, n in enumerate(names):
        im = Image.open(OUT + n + ".png").resize((tw, th), Image.LANCZOS)
        sheet.paste(im, (8 + (i % cols) * (tw + 8), 8 + (i // cols) * (th + 8)), im)
    sheet.save(f"/tmp/artgen/tiles_{label}.png")
print("sheets saved")
