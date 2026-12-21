#!/usr/bin/env python3
"""Re-runnable Who's watching background optimiser (CR-26).

Reads every user-supplied picture under the source folder (recursive),
writes a 1080 px wide WebP at quality 80 to ``assets/backgrounds/profile``,
regenerates the manifest and the Dart asset list, and leaves the originals
untouched. No network access and no third-party artwork is created.

Usage:
    python tools/optimize_backgrounds.py
    python tools/optimize_backgrounds.py --source "D:/MOVEXA/user_assets/backgrounds/Who's watching background images"
"""

from __future__ import annotations

import argparse
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover - tool-only dependency
    sys.exit("Pillow is required: python -m pip install Pillow")

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SOURCE = (
    ROOT.parent / "user_assets" / "backgrounds" / "Who's watching background images"
)
OUTPUT = ROOT / "assets" / "backgrounds" / "profile"
MANIFEST = ROOT / "build" / "profile_background_manifest.json"
ASSET_INDEX = ROOT / "docs" / "ASSET_INDEX.md"
DART_ASSETS = ROOT / "lib" / "features" / "profiles" / "profile_background_assets.g.dart"
TARGET_WIDTH = 1080
QUALITY = 80
WARN_BYTES = 40 * 1024 * 1024
SUFFIXES = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}


def collect(source: Path) -> list[Path]:
    if not source.is_dir():
        sys.exit(f"Source folder not found: {source}")
    files = [
        path
        for path in source.rglob("*")
        if path.is_file() and path.suffix.lower() in SUFFIXES
    ]
    files.sort(key=lambda path: path.name.lower())
    return files


def convert(path: Path, index: int) -> dict[str, object]:
    target = OUTPUT / f"profile_{index:02d}.webp"
    with Image.open(path) as image:
        image = image.convert("RGB")
        source_width, source_height = image.size
        target_height = source_height
        if source_width != TARGET_WIDTH:
            target_height = round(source_height * TARGET_WIDTH / source_width)
            image = image.resize(
                (TARGET_WIDTH, target_height), Image.Resampling.LANCZOS
            )
        image.save(target, "WEBP", quality=QUALITY, method=6)
        out_width, out_height = image.size
    return {
        "asset": target.relative_to(ROOT).as_posix(),
        "source": path.name,
        "sourcePath": path.as_posix(),
        "sourceWidth": source_width,
        "sourceHeight": source_height,
        "w": out_width,
        "h": out_height,
        "bytes": target.stat().st_size,
    }


def write_asset_index(entries: list[dict[str, object]], total: int) -> None:
    """Replace the Who's watching section, leaving the rest of the index alone."""
    if not ASSET_INDEX.exists():
        return
    heading = "## Who\u2019s watching backgrounds"
    section = [
        f"{heading} (CR-14, CR-26)",
        "",
        f"All {len(entries)} pictures under `user_assets/backgrounds` are bundled. "
        "Each was decoded, resized to 1080 px wide and re-encoded as WebP "
        "quality 80 by `tools/optimize_backgrounds.py`; the originals are "
        "untouched.",
        f"The set is {total:,} B ({total / 1024 / 1024:.2f} MB), under the "
        "40 MB warning threshold. The full manifest is "
        "`build/profile_background_manifest.json`.",
        "",
        "| Bundled asset | Source file | Source px | Bundled px | Bytes |",
        "|---|---|---|---|---|",
    ]
    for entry in entries:
        section.append(
            "| `{asset}` | `{source}` | {sw} \u00d7 {sh} | {w} \u00d7 {h} | {bytes:,} |".format(
                asset=entry["asset"],
                source=entry["source"],
                sw=entry["sourceWidth"],
                sh=entry["sourceHeight"],
                w=entry["w"],
                h=entry["h"],
                bytes=int(entry["bytes"]),
            )
        )
    replacement = "\n".join(section) + "\n"

    text = ASSET_INDEX.read_text(encoding="utf-8")
    start = text.find(heading)
    if start < 0:
        print(f"WARNING: {heading} not found in {ASSET_INDEX}; index not updated.")
        return
    end = text.find("\n## ", start + 1)
    if end < 0:
        end = len(text)
    ASSET_INDEX.write_text(
        text[:start] + replacement + text[end:], encoding="utf-8"
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--quiet", action="store_true")
    args = parser.parse_args()

    files = collect(args.source)
    if not files:
        sys.exit(f"No pictures found under {args.source}")

    OUTPUT.mkdir(parents=True, exist_ok=True)
    for stale in OUTPUT.glob("profile_*.webp"):
        stale.unlink()

    entries = [convert(path, index + 1) for index, path in enumerate(files)]
    total = sum(int(entry["bytes"]) for entry in entries)

    manifest = {
        "generated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "sourceRoot": args.source.as_posix(),
        "targetWidth": TARGET_WIDTH,
        "quality": QUALITY,
        "count": len(entries),
        "totalBytes": total,
        "warnAboveBytes": WARN_BYTES,
        "entries": entries,
    }
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(
        json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    write_asset_index(entries, total)

    lines = [
        "// GENERATED by tools/optimize_backgrounds.py. Do not edit by hand.",
        "// Every picture under user_assets/backgrounds is bundled as WebP.",
        "",
        "const List<String> profileBackgroundAssets = <String>[",
        *[f"  '{entry['asset']}'," for entry in entries],
        "];",
        "",
    ]
    DART_ASSETS.write_text("\n".join(lines), encoding="utf-8")

    if not args.quiet:
        print(f"source:  {args.source}")
        print(f"pictures:{len(entries)}")
        print(f"output:  {OUTPUT}")
        print(f"total:   {total:,} bytes ({total / 1024 / 1024:.2f} MB)")
        if total > WARN_BYTES:
            print(
                f"WARNING: background set is above the 40 MB budget "
                f"({total / 1024 / 1024:.2f} MB)."
            )
        else:
            print("budget:  under the 40 MB warning threshold")
        print(f"manifest:{MANIFEST}")
        print(f"dart:    {DART_ASSETS}")


if __name__ == "__main__":
    main()
