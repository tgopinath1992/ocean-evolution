#!/usr/bin/env python3
"""Cuts the icon and the start picture out of the cover (made with ChatGPT).
Usage: python3 tools/build_art.py     Needs Pillow."""
import pathlib
from PIL import Image
root = pathlib.Path(__file__).resolve().parent.parent; src = root / "documentation/originals"; out = root / "assets"

def save(im, rel, q=88):
    p = out / rel; p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p, **({"quality": q, "method": 6} if p.suffix == ".webp" else {"optimize": True}))

def brand(cx, cy, side, wide, splash):
    """Icon and splash from the cover. Positions are shares of its width and height."""
    cover = Image.open(src / "cover.webp").convert("RGB")
    def cut(s, n):
        s *= cover.height; x = min(max(cx*cover.width - s/2, 0), cover.width - s); y = min(max(cy*cover.height - s/2, 0), cover.height - s)
        return cover.crop((round(x), round(y), round(x+s), round(y+s))).resize((n, n), Image.LANCZOS)
    icon = cut(side, 512); save(icon, "brand/icon.png"); save(icon.resize((192, 192), Image.LANCZOS), "brand/icon_192.png")
    save(cut(wide, 432), "brand/icon_fg.png"); save(Image.new("RGB", (432, 432), icon.getpixel((8, 8))), "brand/icon_bg.png")
    save(Image.open(out / splash).convert("RGBA").resize((240, 240), Image.LANCZOS), "brand/splash.png")

# The pictures on the cards come from the 3D models: tools/build_icons.tscn
brand(.5, .45, .8, 1, "life/whale.webp")
