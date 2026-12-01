"""Vẽ icon Mẹ Chỉ Đường: mũi tên rẽ trắng trên mặt kính tròn, nền xanh dương → ngọc.

Dùng: python3 ios/scripts/make-icon.py ios/MeChiDuong/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png (cần Pillow).
"""
import math
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = sys.argv[1]
S = 2048  # vẽ gấp đôi rồi thu nhỏ để khử răng cưa
FINAL = 1024


def gradient_background():
    top_left, bottom_right = (24, 92, 255), (8, 196, 178)
    vertical = Image.linear_gradient("L")
    horizontal = vertical.rotate(90)
    ramp = ImageChops.add(vertical.point(lambda v: v // 2), horizontal.point(lambda v: v // 2)).resize((S, S), Image.BICUBIC)
    bg = Image.composite(Image.new("RGB", (S, S), bottom_right), Image.new("RGB", (S, S), top_left), ramp)
    glow = Image.new("L", (S, S), 0)
    ImageDraw.Draw(glow).ellipse((-S * 0.3, -S * 0.45, S * 0.9, S * 0.55), fill=90)
    glow = glow.filter(ImageFilter.GaussianBlur(S * 0.12))
    return Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), bg, glow)


def glass_disc(base):
    cx, cy, r = S * 0.5, S * 0.5, S * 0.34
    box = (cx - r, cy - r, cx + r, cy + r)
    shadow = Image.new("L", (S, S), 0)
    ImageDraw.Draw(shadow).ellipse((box[0], box[1] + S * 0.03, box[2], box[3] + S * 0.03), fill=110)
    shadow = shadow.filter(ImageFilter.GaussianBlur(S * 0.035))
    base = Image.composite(Image.new("RGB", (S, S), (6, 40, 110)), base, shadow)

    fill = Image.new("L", (S, S), 0)
    ImageDraw.Draw(fill).ellipse(box, fill=44)
    base = Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), base, fill)

    sheen = Image.new("L", (S, S), 0)
    ImageDraw.Draw(sheen).ellipse((cx - r * 0.86, cy - r * 0.95, cx + r * 0.86, cy + r * 0.05), fill=70)
    sheen = sheen.filter(ImageFilter.GaussianBlur(S * 0.03))
    disc_mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(disc_mask).ellipse(box, fill=255)
    sheen = ImageChops.multiply(sheen, disc_mask)
    base = Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), base, sheen)

    rim = Image.new("L", (S, S), 0)
    ImageDraw.Draw(rim).ellipse(box, outline=150, width=round(S * 0.012))
    return Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), base, rim)


def arrow_mask():
    dx, dy = -0.045, 0.02  # dời cả hình cho cân giữa mặt kính
    p = lambda x, y: (S * (x + dx), S * (y + dy))
    w = round(S * 0.085)
    cx, cy, r = 0.53, 0.52, 0.11
    path = [p(0.42, 0.70), p(0.42, cy)]
    for i in range(1, 31):
        a = math.radians(180 + 90 * i / 30)
        path.append(p(cx + r * math.cos(a), cy + r * math.sin(a)))
    path.append(p(0.60, cy - r))

    mask = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(mask)
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        steps = max(1, int(math.hypot(bx - ax, by - ay) // 4))
        for i in range(steps + 1):
            x, y = ax + (bx - ax) * i / steps, ay + (by - ay) * i / steps
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    tip_y = cy - r
    d.polygon([p(0.70, tip_y), p(0.575, tip_y - 0.115), p(0.575, tip_y + 0.115)], fill=255)
    return mask, path[0], w


def draw_arrow(base):
    mask, start, w = arrow_mask()
    shadow = mask.filter(ImageFilter.GaussianBlur(S * 0.02)).point(lambda v: v * 0.45)
    shadow = ImageChops.offset(shadow, 0, round(S * 0.018))
    base = Image.composite(Image.new("RGB", (S, S), (4, 36, 96)), base, shadow)
    base = Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), base, mask)

    dot = Image.new("L", (S, S), 0)
    sx, sy = start
    rr = w * 0.36
    ImageDraw.Draw(dot).ellipse((sx - rr, sy - rr, sx + rr, sy + rr), fill=255)
    return Image.composite(Image.new("RGB", (S, S), (255, 140, 26)), base, dot)


icon = draw_arrow(glass_disc(gradient_background()))
icon.resize((FINAL, FINAL), Image.LANCZOS).save(OUT, "PNG")
print("wrote", OUT)
