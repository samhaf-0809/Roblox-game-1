"""Adds the price tag and arrow to the picture scene.py made.  py text.py in.png out.png"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
src, out = sys.argv[1:3]
im = Image.open(src).convert("RGBA").resize((1920, 1080), Image.LANCZOS)
big = Image.new("RGBA", (1300, 620))
d = ImageDraw.Draw(big)
f = ImageFont.truetype("ariblk.ttf", 235)
at = (650, 230)
d.text((at[0], at[1] + 14), "$6,240", font=f, anchor="mm", fill="black", stroke_width=30, stroke_fill="black")
d.text(at, "$6,240", font=f, anchor="mm", fill="black", stroke_width=30, stroke_fill="black")
d.text(at, "$6,240", font=f, anchor="mm", fill="white", stroke_width=9, stroke_fill="white")
mask = Image.new("L", big.size)
ImageDraw.Draw(mask).text(at, "$6,240", font=f, anchor="mm", fill=255)
grad = Image.new("RGBA", big.size)
g = ImageDraw.Draw(grad)
for y in range(big.size[1]):
    t = min(1, max(0, (y - 140) / 180))
    g.line((0, y, big.size[0], y), fill=(int(150 - 140 * t), int(255 - 55 * t), int(90 - 60 * t), 255))
big.paste(grad, (0, 0), mask)
big = big.rotate(5, resample=Image.BICUBIC, expand=True)
im.alpha_composite(big.crop(big.getbbox()), (985, 45))
a = Image.new("RGBA", im.size)
d = ImageDraw.Draw(a)
curve = []
p0, p1, p2 = (1500, 400), (1440, 505), (1180, 440)
for i in range(41):
    t = i / 40
    curve.append(tuple((1 - t) ** 2 * p0[k] + 2 * t * (1 - t) * p1[k] + t * t * p2[k] for k in (0, 1)))
head = [(1035, 385), (1190, 340), (1160, 525)]
for w, c in ((74, "black"), (46, (255, 40, 40, 255))):
    for x, y in curve:
        d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=c)
    if c == "black":
        d.polygon(head, fill=c)
        d.line(head + head[:2], fill=c, width=30, joint="curve")
d.polygon(head, fill=(255, 40, 40, 255))
im.alpha_composite(a)
im.convert("RGB").save(out)
