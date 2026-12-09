"""Logo provisional del estudio ("Gato Insomne"). Se dibuja a baja resolución y se amplía x4."""
from PIL import Image, ImageDraw, ImageFont

W, H, SCALE = 160, 120, 4
CREAM, GOLD, DARK, GREY = (255, 241, 214), (242, 193, 78), (20, 16, 28), (139, 134, 156)

im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.fontmode = "1"  # sin suavizado

# Luna creciente
d.ellipse((46, 4, 114, 72), fill=GOLD)
d.ellipse((60, 0, 124, 62), fill=(0, 0, 0, 0))
# Gato negro con borde claro, ojos muy abiertos
d.polygon([(61, 46), (62, 24), (74, 36)], fill=DARK, outline=CREAM)
d.polygon([(99, 46), (98, 24), (86, 36)], fill=DARK, outline=CREAM)
d.ellipse((60, 33, 100, 70), fill=DARK, outline=CREAM)
for x in (67, 83):
    d.ellipse((x, 45, x + 10, 55), fill=GOLD)
    d.rectangle((x + 4, 47, x + 5, 53), fill=DARK)
d.polygon([(78, 59), (82, 59), (80, 61)], fill=CREAM)
for dy in (0, 4):
    d.line((54, 58 + dy, 68, 60 + dy // 2), fill=CREAM)
    d.line((106, 58 + dy, 92, 60 + dy // 2), fill=CREAM)


def centered(text: str, y: int, size: int, color: tuple) -> None:
    font = ImageFont.truetype("assets/fonts/Silkscreen-Regular.ttf", size)
    d.text(((W - d.textlength(text, font=font)) // 2, y), text, font=font, fill=color)


centered("GATO INSOMNE", 80, 16, CREAM)
centered("INDIE GAMES", 102, 8, GREY)
im.resize((W * SCALE, H * SCALE), Image.NEAREST).save("assets/ui/studio_logo.png", optimize=True)
