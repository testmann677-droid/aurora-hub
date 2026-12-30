"""Generates app-64.png, app-32.png and app.ico from the 256 px icon raster.

Run from the repository root after `assets/icons/app-256.png` exists:
    python scripts/gen-icons.py
Needs Pillow (`python -m pip install pillow`).
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "assets" / "icons"

src = Image.open(ICONS / "app-256.png").convert("RGBA")
if src.size != (256, 256):
    src = src.resize((256, 256), Image.Resampling.LANCZOS)

for size in (64, 32):
    src.resize((size, size), Image.Resampling.LANCZOS).save(
        ICONS / f"app-{size}.png", optimize=True
    )

src.save(
    ICONS / "app.ico",
    format="ICO",
    sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
)
print("Generated app-64.png, app-32.png and app.ico from app-256.png")
