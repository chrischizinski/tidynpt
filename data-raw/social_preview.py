# Builds pkgdown/social-preview.png, the GitHub social preview banner, from
# the hex sticker. Uses the macOS system font Avenir Next. Run from the
# package root:
#   uv run --with pillow python3 -I data-raw/social_preview.py \
#     pkgdown/tidynpt_hex.png pkgdown/social-preview.png

import sys
from PIL import Image, ImageDraw, ImageFont
src, out = sys.argv[1], sys.argv[2]
W, H = 1280, 640
GREEN, TEAL, MOSS, CREAM, SUN = "#03392A", "#144C4B", "#6B8E3E", "#FCF7ED", "#FDCA5D"
img = Image.new("RGB", (W, H), GREEN)
d = ImageDraw.Draw(img)
# soft teal panel behind the logo and a moss rule along the bottom
d.ellipse((-160, -120, 620, 760), fill=TEAL)
d.rectangle((0, H - 14, W, H), fill=MOSS)
logo = Image.open(src).convert("RGBA").resize((470, 470), Image.LANCZOS)
img.paste(logo, (70, (H - 470) // 2 - 4), logo)
def font(index, size):
    return ImageFont.truetype("/System/Library/Fonts/Avenir Next.ttc", size, index=index)
bold, medium, regular = font(0, 112), font(5, 38), font(7, 30)
x = 600
d.text((x, 170), "tidynpt", font=bold, fill=CREAM)
d.rectangle((x + 4, 310, x + 120, 316), fill=SUN)
lines = ["Tidy tools for NORC's National", "Participation Tracker public-use data"]
for i, t in enumerate(lines):
    d.text((x + 2, 345 + i * 52), t, font=medium, fill=CREAM)
d.text((x + 2, 470), "Fishing  ·  Hunting  ·  Wildlife watching  ·  R", font=regular, fill="#B9D7C9")
img.save(out, optimize=True)
