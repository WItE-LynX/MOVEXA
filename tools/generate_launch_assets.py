#!/usr/bin/env python3
"""Re-runnable launch artwork and launcher-icon generator (CR-37).

Reads the three user-supplied 1024 px icon designs from
``D:/MOVEXA/user_assets/icons`` (read-only), then writes:

* 512 px launch artwork for the M and dragon designs (the X launch artwork is
  the already-trimmed ``assets/branding/logo.png``),
* two X stroke assets split from the supplied X artwork for the CR-37 arrival:
  the white top-left-to-bottom-right stroke and the red/white
  bottom-left-to-top-right stroke,
* 200 px preview cards for Settings,
* legacy, round and adaptive-foreground launcher icons for each design.

The X artwork stays transparent; the M and dragon keep their own alpha. No
network access and no new artwork is drawn.

Usage:
    python tools/generate_launch_assets.py
    python tools/generate_launch_assets.py --source "D:/MOVEXA/user_assets/icons"
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

try:
    from PIL import Image, ImageDraw
except ImportError:  # pragma: no cover - tool-only dependency
    sys.exit("Pillow is required: python -m pip install Pillow")

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SOURCE = ROOT.parent / "user_assets" / "icons"
LAUNCH_OUT = ROOT / "assets" / "icons" / "launch"
PREVIEW_OUT = ROOT / "assets" / "icons" / "app_faces"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
X_ART = ROOT / "assets" / "branding" / "logo.png"

LAUNCH_SIZE = 512
PREVIEW_SIZE = 200
PREVIEW_FIELD = (11, 11, 15, 255)

DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}

# name -> (source file, background field, legacy art scale, foreground scale)
DESIGNS = {
    "x": (X_ART, (11, 11, 15, 255), 0.82, 0.62),
    "m": ("icon1_art_1024.png", (26, 15, 20, 255), 1.0, 0.64),
    "dragon": ("icon2_art_1024.png", (18, 10, 24, 255), 1.0, 0.70),
}


def fit_art(art: Image.Image, canvas_px: int, scale: float) -> Image.Image:
    width, height = art.size
    factor = (canvas_px * scale) / max(width, height)
    size = (max(1, round(width * factor)), max(1, round(height * factor)))
    return art.resize(size, Image.LANCZOS)


def compose(
    art: Image.Image,
    canvas_px: int,
    background: tuple[int, int, int, int],
    scale: float,
    round_canvas: bool = False,
) -> Image.Image:
    canvas = Image.new("RGBA", (canvas_px, canvas_px), background)
    fitted = fit_art(art, canvas_px, scale)
    offset = ((canvas_px - fitted.width) // 2, (canvas_px - fitted.height) // 2)
    canvas.alpha_composite(fitted, offset)
    if round_canvas:
        mask = Image.new("L", (canvas_px, canvas_px), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, canvas_px - 1, canvas_px - 1), fill=255)
        rounded = Image.new("RGBA", (canvas_px, canvas_px), (0, 0, 0, 0))
        rounded.paste(canvas, (0, 0), mask)
        return rounded
    return canvas


def source_for(name: str, source: Path) -> Path:
    entry = DESIGNS[name][0]
    return entry if isinstance(entry, Path) else source / entry


def split_x_strokes(art: Image.Image) -> tuple[Image.Image, Image.Image]:
    """Split the X into its two supplied diagonal strokes.

    Every opaque pixel is assigned to exactly one stroke, so the two pieces
    together are the complete artwork. The red ribbon runs along the
    bottom-left-to-top-right stroke and stays whole with that piece; the
    white/grey pixels go to the nearer diagonal. No shape is drawn.
    """
    width, height = art.size
    cx, cy = (width - 1) / 2, (height - 1) / 2
    tlbr = Image.new("RGBA", art.size, (0, 0, 0, 0))
    bltr = Image.new("RGBA", art.size, (0, 0, 0, 0))
    src = art.load()
    top = tlbr.load()
    bottom = bltr.load()
    for y in range(height):
        for x in range(width):
            r, g, b, a = src[x, y]
            if a == 0:
                continue
            red = r > 40 and r > g + 20 and r > b + 20
            tlbr_distance = abs((y - cy) - (x - cx))
            bltr_distance = abs((y - cy) + (x - cx))
            if red or bltr_distance < tlbr_distance:
                bottom[x, y] = (r, g, b, a)
            else:
                top[x, y] = (r, g, b, a)
    return tlbr, bltr


def verify_split(
    source: Image.Image, tlbr: Image.Image, bltr: Image.Image
) -> None:
    """Fail if the two strokes are not an exact partition of the source."""
    src = source.load()
    top = tlbr.load()
    bottom = bltr.load()
    width, height = source.size
    for y in range(height):
        for x in range(width):
            original = src[x, y]
            first = top[x, y]
            second = bottom[x, y]
            if first[3] > 0:
                if second[3] > 0 or first != original:
                    raise SystemExit(f"X stroke split is not exact at {x},{y}")
            elif second[3] > 0:
                if second != original:
                    raise SystemExit(f"X stroke split is not exact at {x},{y}")
            elif original[3] > 0:
                raise SystemExit(f"X pixel lost at {x},{y}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    args = parser.parse_args()

    if not args.source.is_dir():
        sys.exit(f"source folder not found: {args.source}")
    if not X_ART.is_file():
        sys.exit(f"X artwork not found: {X_ART}")

    LAUNCH_OUT.mkdir(parents=True, exist_ok=True)
    PREVIEW_OUT.mkdir(parents=True, exist_ok=True)

    art: dict[str, Image.Image] = {}
    for name in DESIGNS:
        path = source_for(name, args.source)
        if not path.is_file():
            sys.exit(f"missing supplied artwork: {path}")
        art[name] = Image.open(path).convert("RGBA")

    # Launch artwork: the X uses the existing trimmed logo. M and dragon get
    # their own 512 px copies so the launch does not decode a 2 MB image.
    for name in ("m", "dragon"):
        resized = art[name].resize((LAUNCH_SIZE, LAUNCH_SIZE), Image.LANCZOS)
        resized.save(LAUNCH_OUT / f"{name}.png", optimize=True)

    # X arrival strokes: two pieces that together are the supplied artwork.
    tlbr, bltr = split_x_strokes(art["x"])
    verify_split(art["x"], tlbr, bltr)
    tlbr.save(LAUNCH_OUT / "x_stroke_tlbr.png", optimize=True)
    bltr.save(LAUNCH_OUT / "x_stroke_bltr.png", optimize=True)

    # Settings preview cards.
    for name, (_, background, scale, _) in DESIGNS.items():
        preview = compose(art[name], PREVIEW_SIZE, background, 0.86)
        preview.convert("RGB").save(PREVIEW_OUT / f"preview_{name}.png", optimize=True)

    # Launcher icons: legacy square, legacy round, adaptive foreground.
    for name, (_, background, legacy_scale, foreground_scale) in DESIGNS.items():
        for density, factor in DENSITIES.items():
            folder = RES / f"mipmap-{density}"
            folder.mkdir(parents=True, exist_ok=True)
            legacy_px = round(48 * factor)
            foreground_px = round(108 * factor)
            compose(art[name], legacy_px, background, legacy_scale).convert(
                "RGB"
            ).save(folder / f"ic_launcher_{name}.png", optimize=True)
            compose(art[name], legacy_px, background, legacy_scale, True).save(
                folder / f"ic_launcher_{name}_round.png", optimize=True
            )
            compose(
                art[name],
                foreground_px,
                (0, 0, 0, 0),
                foreground_scale,
            ).save(folder / f"ic_launcher_{name}_foreground.png", optimize=True)

    print(f"launch artwork   {LAUNCH_OUT}")
    print(f"preview cards    {PREVIEW_OUT}")
    print(f"launcher mipmaps {RES}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
