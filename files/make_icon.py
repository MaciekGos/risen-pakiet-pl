"""Rysuje ikone instalatora (tarcza, rune, czerwone slonce) i zapisuje files/installer.ico,
logo.png i logo.jpg (do README).
Uzycie: python files/make_icon.py
"""
from PIL import Image, ImageDraw

S = 512
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

shield = [(256, 20), (470, 84), (470, 262), (426, 388), (256, 492),
          (86, 388), (42, 262), (42, 84)]

# maska tarczy
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).polygon(shield, fill=255)

# tlo: pionowy gradient (ciemny grafit -> czern)
grad = Image.new("RGBA", (S, S))
gd = ImageDraw.Draw(grad)
for y in range(S):
    t = y / (S - 1)
    c = (int(46 - 26 * t), int(48 - 28 * t), int(58 - 34 * t), 255)
    gd.line([(0, y), (S, y)], fill=c)
img.paste(grad, (0, 0), mask)

d = ImageDraw.Draw(img)

# czerwone slonce z poswiata
for r, col in [(150, (120, 30, 22, 110)), (120, (190, 46, 30, 160)),
               (92, (226, 76, 34, 235)), (70, (248, 140, 48, 255))]:
    d.ellipse([256 - r, 150 - r, 256 + r, 150 + r], fill=col)

# gora wulkanu / sylwetka
d.polygon([(60, 320), (196, 168), (232, 208), (256, 176), (288, 212), (322, 168), (452, 320)],
          fill=(24, 22, 26, 255))
d.polygon([(196, 168), (228, 214), (212, 226), (168, 196)], fill=(255, 150, 50, 210))
d.polygon([(322, 168), (292, 214), (308, 228), (352, 196)], fill=(255, 150, 50, 210))

# rune (Raido) na dole tarczy
gold = (255, 204, 84, 255)
w = 22
d.line([(228, 300), (228, 440)], fill=gold, width=w)
d.line([(228, 300), (300, 288)], fill=gold, width=w)
d.line([(300, 288), (322, 330)], fill=gold, width=w)
d.line([(322, 330), (286, 372)], fill=gold, width=w)
d.line([(286, 372), (228, 372)], fill=gold, width=w)
d.line([(286, 372), (344, 436)], fill=gold, width=w)

# ramka tarczy
for width, col in [(14, (214, 168, 78, 255)), (4, (255, 226, 150, 255))]:
    d.line(shield + [shield[0]], fill=col, width=width, joint="curve")

# przezroczyste tlo poza tarcza
out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
out.paste(img, (0, 0), mask)

out.resize((256, 256), Image.LANCZOS).save(
    "files/installer.ico",
    sizes=[(256, 256), (128, 128), (64, 64), (48, 48), (32, 32), (16, 16)],
)

# logo do README (256 px, jpg na bialym tle)
ikona = out.resize((256, 256), Image.LANCZOS)
ikona.save("logo.png")
biale = Image.new("RGB", (256, 256), (255, 255, 255))
biale.paste(ikona, (0, 0), ikona)
biale.save("logo.jpg", quality=90)
print("OK: files/installer.ico, logo.png, logo.jpg")
