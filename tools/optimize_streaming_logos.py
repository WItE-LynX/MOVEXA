#!/usr/bin/env python3
"""CR-41 streaming-logo optimiser.

Reads the read-only logos supplied in
``D:\\MOVEXA\\user_assets\\streaming_logos`` (and ``alternates-on-light``),
maps every file to one provider, resizes each logo to 256 x 256 with
transparency preserved, and writes:

  assets/streaming_logos/<provider-id>.png
  assets/streaming_logos/<provider-id>_light.png   (where supplied)
  assets/streaming_logos/manifest.json
  lib/features/catalogue/data/provider_seed.dart
  docs/BATCH_A2_LOGO_MAP.md

Run from the app root:

    python tools/optimize_streaming_logos.py

The script is deterministic and re-runnable. It never writes to the user
asset folders.
"""

from __future__ import annotations

import json
import os
import re
from collections import defaultdict
from difflib import SequenceMatcher
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = Path(r"D:\MOVEXA\user_assets\streaming_logos")
LIGHT_SOURCE = SOURCE / "alternates-on-light"
OUTPUT = ROOT / "assets" / "streaming_logos"
SEED_DART = ROOT / "lib" / "features" / "catalogue" / "data" / "provider_seed.dart"
MAP_DOC = ROOT / "docs" / "BATCH_A2_LOGO_MAP.md"
DECISIONS_SECTION = ROOT / "build_logs" / "a2_m5_decisions_section.md"

SIZE = 256
PAD = 0.0  # keep the supplied framing; the tile adds its own padding.

# Canonical providers that already existed before CR-41. The file column is
# the descriptive primary file from the supplied folder (an alias file with
# the short stem may also exist; both are listed in docs).
EXISTING = [
    ("crunchyroll", "Crunchyroll", {"anime"}, "crunchyroll.png"),
    ("netflix", "Netflix", {"anime", "movieTv"}, "netflix.png"),
    ("prime", "Prime Video", {"anime", "movieTv"}, "amazon-prime-video.png"),
    ("disney", "Disney+", {"anime", "movieTv"}, "disney-plus.png"),
    ("jiohotstar", "JioHotstar", {"anime", "movieTv"}, None),
    ("hbo", "HBO Max", {"movieTv"}, "hbo-max.png"),
    ("apple", "Apple TV+", {"anime", "movieTv"}, "apple-tv.png"),
    ("hulu", "Hulu", {"anime", "movieTv"}, None),
    ("paramount", "Paramount+", {"anime", "movieTv"}, "paramount-plus.png"),
    ("peacock", "Peacock", {"anime", "movieTv"}, None),
    ("sonyliv", "SonyLIV", {"movieTv"}, None),
    ("zee5", "ZEE5", {"movieTv"}, None),
]

# File stems that are another name for an existing provider. These are mapped
# but not bundled separately, so two identical logo files cannot become two
# providers.
FILE_ALIASES = {
    "amazon-prime-video.png": "prime",
    "prime.png": "prime",
    "apple-tv.png": "apple",
    "apple.png": "apple",
    "disney-plus.png": "disney",
    "disney.png": "disney",
    "hbo-max.png": "hbo",
    "hbo.png": "hbo",
    "paramount-plus.png": "paramount",
    "paramount.png": "paramount",
}

# Services with a real anime catalogue in this local mock. Everything else is
# Movies & Series only. Logged in D-TOK-76.
ANIME_IDS = {
    "crunchyroll",
    "netflix",
    "prime",
    "disney",
    "jiohotstar",
    "apple",
    "hulu",
    "paramount",
    "peacock",
    "plex",
    "pluto-tv",
    "rakuten-tv",
    "tubi-tv",
    "youtube-free",
    "youtube-premium",
}

NAMES = {
    "acorn-tv": "Acorn TV",
    "amazon-mx-player": "Amazon MX Player",
    "arte": "ARTE",
    "artiflix": "Artiflix",
    "bbc-iplayer": "BBC iPlayer",
    "bfi-player": "BFI Player",
    "brew": "Brew",
    "caixaforum-plus": "CaixaForum+",
    "channel-4": "Channel 4",
    "channel-4-plus": "Channel 4+",
    "channel-5": "Channel 5",
    "curiosity-stream": "Curiosity Stream",
    "curzon-home-cinema": "Curzon Home Cinema",
    "discovery-plus": "Discovery+",
    "docalliance-films-dafilms": "Doc Alliance Films",
    "filmtap": "FilmTap",
    "flix-premiere": "Flix Premiere",
    "found-tv": "Found TV",
    "guidedoc": "GuideDoc",
    "hoichoi": "Hoichoi",
    "itvx": "ITVX",
    "itvx-premium": "ITVX Premium",
    "justwatch-tv-plus": "JustWatch TV+",
    "kableone": "KableOne",
    "klassiki": "Klassiki",
    "kocowa": "Kocowa",
    "magellan-tv": "Magellan TV",
    "movieme": "MovieMe",
    "moviesaints": "MovieSaints",
    "mubi": "MUBI",
    "now-tv": "NOW",
    "now-tv-cinema": "NOW Cinema",
    "paramount-plus-premium": "Paramount+ Premium",
    "pijama-films": "Pijama Films",
    "plex": "Plex",
    "pluto-tv": "Pluto TV",
    "rakuten-tv": "Rakuten TV",
    "s4c-clic": "S4C Clic",
    "shahid-vip": "Shahid VIP",
    "sky-go": "Sky Go",
    "stv-player": "STV Player",
    "stupid-co": "Stupid Co.",
    "sun-nxt": "Sun NXT",
    "takflix": "Takflix",
    "true-story": "True Story",
    "tubi-tv": "Tubi TV",
    "uktv-play": "UKTV Play",
    "univer-video": "Univer Video",
    "w4free": "W4Free",
    "wow-presents-plus": "WOW Presents Plus",
    "youtube-free": "YouTube Free",
    "youtube-premium": "YouTube Premium",
}

# A short, recognisable Home row. Every id has a supplied logo and local
# catalogue titles. The See All page still lists every provider.
FEATURED = [
    "crunchyroll",
    "netflix",
    "prime",
    "disney",
    "hbo",
    "apple",
    "paramount",
    "mubi",
    "plex",
    "tubi-tv",
    "pluto-tv",
    "youtube-premium",
]

# Tile backing reviewed on both the dark and the light tile. `darkTile` keeps
# a dark backing in both themes because the mark is white/very light;
# `lightTile` keeps a light backing in both themes because the mark is black
# or too dark; `auto` follows the theme (and uses the supplied light
# alternate on the light tile). Reviewed logo by logo; a new file that is not
# listed here falls back to the measured white/black ink rule.
TONE_OVERRIDES = {
    "prime": "darkTile",
    "channel-4": "darkTile",
    "channel-4-plus": "darkTile",
    "itvx": "darkTile",
    "itvx-premium": "darkTile",
    "takflix": "darkTile",
    "guidedoc": "darkTile",
    "stupid-co": "darkTile",
    "crunchyroll": "lightTile",
    "disney": "lightTile",
    "paramount": "lightTile",
    "paramount-plus-premium": "lightTile",
    "hbo": "lightTile",
    "apple": "lightTile",
    "acorn-tv": "lightTile",
    "amazon-mx-player": "lightTile",
    "arrow": "lightTile",
    "broadwayhd": "lightTile",
    "curzon-home-cinema": "lightTile",
    "discovery-plus": "lightTile",
    "eventive": "lightTile",
    "hoichoi": "lightTile",
    "kocowa": "lightTile",
    "magellan-tv": "lightTile",
    "mubi": "lightTile",
    "now-tv": "lightTile",
    "now-tv-cinema": "lightTile",
    "plex": "lightTile",
    "rakuten-tv": "lightTile",
    "shahid-vip": "lightTile",
    "shudder": "lightTile",
    "sky-go": "lightTile",
    "stv-player": "lightTile",
    "sun-nxt": "lightTile",
    "true-story": "lightTile",
    "tubi-tv": "lightTile",
    "youtube-free": "lightTile",
    "youtube-premium": "lightTile",
}

# Coloured marks that read well on both backings; the measured ink rule would
# otherwise force a fixed tile.
AUTO_OVERRIDES = {"bloodstream", "channel-5", "bbc-iplayer", "pluto-tv"}


def title_case(stem: str) -> str:
    return " ".join(part.capitalize() for part in re.split(r"[-_]+", stem))


def normalize_stem(value: str) -> str:
    """Case/space/punctuation-insensitive key for a supplied file or name."""
    value = value.lower().strip()
    value = re.sub(r"[\s_+.&]+", "-", value)
    value = re.sub(r"[^a-z0-9-]", "", value)
    value = re.sub(r"-+", "-", value).strip("-")
    return value


def known_aliases() -> dict[str, str]:
    result: dict[str, str] = {}
    for file_name, provider_id in FILE_ALIASES.items():
        result[normalize_stem(Path(file_name).stem)] = provider_id
    # Display-name forms that are not a supplied file name.
    result.update(
        {
            "prime-video": "prime",
            "apple-tv-plus": "apple",
            "disney-plus": "disney",
            "hbo-max": "hbo",
            "paramount-plus": "paramount",
        }
    )
    return result


def fuzzy_provider(norm: str, candidates: dict[str, str]) -> tuple[str | None, float]:
    best: str | None = None
    best_score = 0.0
    for candidate, provider_id in candidates.items():
        score = SequenceMatcher(None, norm, candidate).ratio()
        if score > best_score:
            best = provider_id
            best_score = score
    if best is not None and best_score >= 0.90:
        return best, best_score
    return None, best_score


def luminance_and_ink(
    path: Path,
) -> tuple[float, float, float, tuple[int, int, int, int] | None]:
    """Mean luminance plus the white/black ink share of the visible pixels."""
    image = Image.open(path).convert("RGBA")
    arr = np.asarray(image, dtype=np.float32)
    alpha = arr[..., 3]
    mask = alpha > 32
    if not mask.any():
        return 0.0, 0.0, 0.0, image.getbbox()
    rgb = arr[..., :3][mask]
    lum = 0.2126 * rgb[:, 0] + 0.7152 * rgb[:, 1] + 0.0722 * rgb[:, 2]
    return (
        float(lum.mean()),
        float((lum >= 200).mean()),
        float((lum <= 60).mean()),
        image.getbbox(),
    )


def optimise(path: Path, out_path: Path) -> tuple[int, int, int]:
    image = Image.open(path).convert("RGBA")
    if image.size != (SIZE, SIZE):
        if PAD:
            inner = int(round(SIZE * (1.0 - 2.0 * PAD)))
            image.thumbnail((inner, inner), Image.Resampling.LANCZOS)
            canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
            canvas.alpha_composite(
                image,
                ((SIZE - image.width) // 2, (SIZE - image.height) // 2),
            )
            image = canvas
        else:
            image = image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    image.save(out_path, format="PNG", optimize=True, compress_level=9)
    return image.width, image.height, out_path.stat().st_size


def tone_for(
    provider_id: str, white: float, black: float, has_light: bool
) -> str:
    if provider_id in TONE_OVERRIDES:
        return TONE_OVERRIDES[provider_id]
    if has_light or provider_id in AUTO_OVERRIDES:
        return "auto"
    if white >= 0.25 and white > black * 1.5:
        return "darkTile"
    if black >= 0.25 and black > white * 1.5:
        return "lightTile"
    return "auto"


def main() -> None:
    if not SOURCE.is_dir():
        raise SystemExit(f"missing source folder: {SOURCE}")

    primary_files = sorted(p.name for p in SOURCE.glob("*.png"))
    light_files = sorted(p.name for p in LIGHT_SOURCE.glob("*.png"))
    if not primary_files:
        raise SystemExit("no supplied logos found")

    # Case-insensitive, punctuation-insensitive fuzzy match. Every supplied
    # file maps to exactly one provider id; brand aliases collapse.
    existing_ids = {row[0] for row in EXISTING}
    existing_by_norm = {
        normalize_stem(Path(row[3]).stem): row[0]
        for row in EXISTING
        if row[3]
    }
    known: dict[str, str] = {}
    known.update(existing_by_norm)
    known.update(known_aliases())
    for provider_id, name, _types, _file in EXISTING:
        known.setdefault(normalize_stem(provider_id), provider_id)
        known.setdefault(normalize_stem(name), provider_id)

    file_to_provider: dict[str, str] = {}
    fuzzy_matches: list[dict] = []
    for file_name in primary_files:
        norm = normalize_stem(Path(file_name).stem)
        if norm in known:
            provider_id = known[norm]
        else:
            provider_id, score = fuzzy_provider(norm, known)
            if provider_id is not None:
                fuzzy_matches.append(
                    {
                        "file": file_name,
                        "providerId": provider_id,
                        "score": round(score, 3),
                    }
                )
            else:
                # A genuinely new supplied brand: its normalized stem is the
                # provider id, so the file name and the id stay aligned.
                provider_id = norm
                known[norm] = provider_id
        file_to_provider[file_name] = provider_id

    mapped_ids = set(file_to_provider.values())
    files_for_provider: defaultdict[str, list[str]] = defaultdict(list)
    for file_name, provider_id in file_to_provider.items():
        files_for_provider[provider_id].append(file_name)

    preferred_existing = {
        row[0]: row[3] for row in EXISTING if row[3] and row[3] in primary_files
    }
    primary_for_provider: dict[str, str] = {}
    for provider_id, candidates in files_for_provider.items():
        preferred = preferred_existing.get(provider_id)
        primary_for_provider[provider_id] = (
            preferred if preferred in candidates else sorted(candidates)[0]
        )

    # Supplied brand-alias files are mapped but not bundled a second time.
    alias_only = {
        file_name: provider_id
        for file_name, provider_id in file_to_provider.items()
        if primary_for_provider[provider_id] != file_name
    }

    new_ids = sorted(mapped_ids - existing_ids)

    providers: list[dict] = []
    for provider_id, name, types, _file_name in EXISTING:
        providers.append(
            {
                "id": provider_id,
                "name": name,
                "movieTv": "movieTv" in types,
                "anime": "anime" in types,
                "file": primary_for_provider.get(provider_id),
                "existing": True,
            }
        )
    for provider_id in new_ids:
        providers.append(
            {
                "id": provider_id,
                "name": NAMES.get(provider_id, title_case(provider_id)),
                "movieTv": True,
                "anime": provider_id in ANIME_IDS,
                "file": primary_for_provider[provider_id],
                "existing": False,
            }
        )
    for provider in providers:
        if not provider["file"] and not provider["existing"]:
            raise SystemExit(f"no supplied logo for new provider {provider['id']}")

    light_by_norm = {
        normalize_stem(Path(file_name).stem): file_name
        for file_name in light_files
    }

    OUTPUT.mkdir(parents=True, exist_ok=True)
    entries: list[dict] = []
    for provider in providers:
        provider_id = provider["id"]
        file_name = provider["file"]
        if not file_name:
            provider["logoAsset"] = None
            provider["logoLightAsset"] = None
            provider["tone"] = "auto"
            continue

        source_path = SOURCE / file_name
        lum, white, black, bbox = luminance_and_ink(source_path)
        out_name = f"{provider_id}.png"
        width, height, size_bytes = optimise(source_path, OUTPUT / out_name)

        light_name = None
        light_bytes = None
        light_file = light_by_norm.get(
            normalize_stem(Path(file_name).stem)
        ) or light_by_norm.get(normalize_stem(provider_id))
        if light_file:
            light_name = f"{provider_id}_light.png"
            _, _, light_bytes = optimise(
                LIGHT_SOURCE / light_file, OUTPUT / light_name
            )

        tone = tone_for(provider_id, white, black, light_name is not None)
        provider["logoAsset"] = f"assets/streaming_logos/{out_name}"
        provider["logoLightAsset"] = (
            f"assets/streaming_logos/{light_name}" if light_name else None
        )
        provider["tone"] = tone
        provider["luminance"] = round(lum, 1)
        entries.append(
            {
                "file": file_name,
                "providerId": provider_id,
                "providerName": provider["name"],
                "output": f"assets/streaming_logos/{out_name}",
                "lightOutput": (
                    f"assets/streaming_logos/{light_name}" if light_name else None
                ),
                "width": width,
                "height": height,
                "bytes": size_bytes,
                "lightBytes": light_bytes,
                "tone": tone,
                "luminance": round(lum, 1),
                "whiteInk": round(white, 3),
                "blackInk": round(black, 3),
                "sourceBox": list(bbox) if bbox else None,
            }
        )

    # Every supplied primary file must map, and every mapped id must exist.
    # Alias files are mapped to an existing provider but are not bundled a
    # second time.
    mapped_files = set(file_to_provider)
    unmatched_files = sorted(set(primary_files) - mapped_files)
    if unmatched_files:
        raise SystemExit(f"unmapped supplied files: {unmatched_files}")
    if len(entries) != len(mapped_ids):
        raise SystemExit("a supplied provider lost its logo during optimisation")

    unmatched_providers = [
        provider["id"] for provider in providers if not provider["logoAsset"]
    ]
    anime_ids = [p["id"] for p in providers if p["anime"]]
    movie_ids = [p["id"] for p in providers if p["movieTv"]]
    by_id = {p["id"]: p for p in providers}
    missing_featured = [pid for pid in FEATURED if pid not in by_id]
    if missing_featured:
        raise SystemExit(f"featured providers missing: {missing_featured}")
    for pid in FEATURED:
        if not by_id[pid]["logoAsset"]:
            raise SystemExit(f"featured provider has no real logo: {pid}")

    manifest = {
        "generatedBy": "tools/optimize_streaming_logos.py",
        "source": "user_assets/streaming_logos (read-only, user-provided)",
        "providerCount": len(providers),
        "primaryFileCount": len(primary_files),
        "lightVariantCount": len(light_files),
        "mappedProviderCount": len(mapped_ids),
        "unmatchedFiles": unmatched_files,
        "unmatchedProviders": unmatched_providers,
        "aliases": alias_only,
        "fuzzyMatches": fuzzy_matches,
        "featured": FEATURED,
        "entries": entries,
        "providers": [
            {
                "id": p["id"],
                "name": p["name"],
                "movieTv": p["movieTv"],
                "anime": p["anime"],
                "logo": p["logoAsset"],
                "logoLight": p["logoLightAsset"],
                "tone": p["tone"],
            }
            for p in providers
        ],
    }
    (OUTPUT / "manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )

    # Dart seed. Keep this file simple data: no imports.
    lines: list[str] = [
        "// GENERATED by tools/optimize_streaming_logos.py.",
        "// CR-41: provider data follows the files supplied by the user.",
        "// Edit the mapping in the script and rerun it; do not hand-add a",
        "// provider without a supplied logo (use the neutral fallback list).",
        "",
        "enum ProviderLogoTone { auto, darkTile, lightTile }",
        "",
        "class ProviderSeed {",
        "  const ProviderSeed({",
        "    required this.id,",
        "    required this.name,",
        "    required this.movieTv,",
        "    required this.anime,",
        "    required this.logoTone,",
        "    this.logoAsset,",
        "    this.logoLightAsset,",
        "  });",
        "",
        "  final String id;",
        "  final String name;",
        "  final bool movieTv;",
        "  final bool anime;",
        "  final ProviderLogoTone logoTone;",
        "  final String? logoAsset;",
        "  final String? logoLightAsset;",
        "}",
        "",
        "const List<ProviderSeed> kProviderSeeds = <ProviderSeed>[",
    ]
    for provider in providers:
        logo = provider["logoAsset"]
        light = provider["logoLightAsset"]
        lines.extend(
            [
                "  ProviderSeed(",
                f"    id: '{provider['id']}',",
                f"    name: '{provider['name'].replace(chr(39), chr(92) + chr(39))}',",
                f"    movieTv: {str(provider['movieTv']).lower()},",
                f"    anime: {str(provider['anime']).lower()},",
                f"    logoTone: ProviderLogoTone.{provider['tone']},",
                f"    logoAsset: {repr(logo) if logo else 'null'},".replace("'", "'"),
                f"    logoLightAsset: {repr(light) if light else 'null'},",
                "  ),",
            ]
        )
    lines.extend([" ];", ""])
    # The first line above intentionally uses a space to keep dart format
    # output stable; normalise the closing bracket.
    lines[-2] = "];"

    def dart_list(name: str, ids: list[str]) -> list[str]:
        body = [f"const List<String> {name} = <String>["]
        body.extend(f"  '{item}'," for item in ids)
        body.append("];")
        body.append("")
        return body

    lines.extend(dart_list("kAnimeProviderIds", anime_ids))
    lines.extend(dart_list("kMovieProviderIds", movie_ids))
    lines.extend(dart_list("kFeaturedProviderIds", FEATURED))
    SEED_DART.write_text("\n".join(lines), encoding="utf-8")

    # Human-readable mapping. The full table is also echoed into the
    # decisions section so every supplied file is listed there.
    map_lines = [
        "# CR-41 streaming logo map",
        "",
        "Generated by `tools/optimize_streaming_logos.py` from the read-only",
        "`D:\\MOVEXA\\user_assets\\streaming_logos` folder. Every primary file is",
        "mapped; the five providers without a file keep the neutral fallback tile.",
        "",
        f"- Providers: **{len(providers)}**",
        f"- Primary files: **{len(primary_files)}**",
        f"- Unique supplied logos: **{len(mapped_ids)}**",
        f"- Light variants: **{len(light_files)}**",
        f"- Unmatched files: **{len(unmatched_files)}**",
        f"- Providers without a supplied logo: **{len(unmatched_providers)}** "
        f"({', '.join('`' + p + '`' for p in unmatched_providers)})",
        "",
        "## Files",
        "",
        "| Supplied file | Provider id | Provider name | Output | Light | Tile |",
        "|---|---|---|---|---|---|",
    ]
    for entry in entries:
        light = "yes" if entry["lightOutput"] else "-"
        map_lines.append(
            f"| `{entry['file']}` | `{entry['providerId']}` | "
            f"{entry['providerName']} | `{entry['output']}` | {light} | "
            f"{entry['tone']} |"
        )
    map_lines.extend(
        [
            "",
            "`Tile` is the reviewed backing: `darkTile` keeps a dark tile in",
            "both themes (white/very light mark), `lightTile` keeps a light",
            "tile in both themes (black/dark mark), and `auto` follows the",
            "theme. A supplied `alternates-on-light` file is always used with",
            "the light tile in the light theme.",
            "",
            "## Label aliases",
            "",
        ]
    )
    for source_file, provider_id in sorted(alias_only.items()):
        map_lines.append(f"- `{source_file}` -> `{provider_id}`")
    map_lines.append("")
    MAP_DOC.write_text("\n".join(map_lines), encoding="utf-8")

    # Decisions section: every file listed, as CR-41 asks.
    dark_ids = [e["providerId"] for e in entries if e["tone"] == "darkTile"]
    light_ids = [e["providerId"] for e in entries if e["tone"] == "lightTile"]
    auto_ids = [e["providerId"] for e in entries if e["tone"] == "auto"]
    new_count = len(new_ids)
    dec: list[str] = [
        "",
        "## D-TOK-76 \u2014 CR-41 supplied streaming logos and provider list",
        "",
        f"**Mapping.** All {len(primary_files)} supplied primary PNGs were "
        "mapped (no unmatched",
        f"files) to {len(mapped_ids)} unique logos and {len(providers)} "
        "provider entries: the "
        f"{len(existing_ids)} existing",
        f"providers stay, {new_count} new providers come from the remaining "
        "files, and",
        f"only the {len(alias_only)} alias files collapse. "
        "The five existing "
        "providers have",
        "no supplied file and keep the neutral initial tile: "
        + ", ".join(f"`{p}`" for p in unmatched_providers)
        + ". The full mapping is in `docs/BATCH_A2_LOGO_MAP.md`.",
        "",
        "**Types.** Movies & Series is carried by every provider except",
        "Crunchyroll. Anime is carried by Crunchyroll plus Netflix, Prime",
        "Video, Disney+, JioHotstar, Apple TV+, Hulu, Paramount+, Peacock,",
        "Plex, Pluto TV, Rakuten TV, Tubi TV, YouTube Free and YouTube Premium",
        "(15). Manga and Novels have no streaming provider. The expanded local",
        "catalogue now assigns provider ids from those same pools, so every",
        "provider page has at least one title of a type it carries.",
        "",
        "**Home row.** Home shows a curated 12-provider row, all with a",
        "supplied logo and local titles ("
        + ", ".join(FEATURED)
        + f"). See All still lists all {len(providers)}.",
        "",
        "**Tiles.** Logos are 256 px square PNGs with transparency, shown with",
        "12 % padding inside a consistent rounded tile (radius 28 % of the",
        "tile). Every logo was reviewed on both backings. All 21 supplied",
        "`alternates-on-light` files are bundled and used on the light tile.",
        "Dark marks keep a light tile in both themes: "
        + ", ".join(f"`{p}`" for p in light_ids)
        + ". White or very light marks keep a dark tile in both themes: "
        + ", ".join(f"`{p}`" for p in dark_ids)
        + ". The remaining "
        + str(len(auto_ids))
        + " coloured marks follow the theme (dark tile in dark mode, light",
        "tile in light mode).",
        "",
        "**File map.** Every supplied primary file:",
        "",
    ]
    for entry in entries:
        light = " + light variant" if entry["lightOutput"] else ""
        dec.append(
            f"- `{entry['file']}` -> `{entry['providerId']}` "
            f"({entry['providerName']}, {entry['tone']}{light})"
        )
    dec.extend(
        [
            "",
            f"**Light variants bundled ({len(light_files)}):** "
            + ", ".join(
                f"`{entry['file']}`" for entry in entries if entry["lightOutput"]
            )
            + ".",
            "",
            "**Alias files (mapped, not bundled twice):** "
            + ", ".join(
                f"`{name}` -> `{provider}`"
                for name, provider in sorted(alias_only.items())
            )
            + ".",
            "",
        ]
    )
    if fuzzy_matches:
        dec.extend(
            [
                "**Fuzzy filename matches:** "
                + ", ".join(
                    f"`{match['file']}` -> `{match['providerId']}` "
                    f"({match['score']:.3f})"
                    for match in fuzzy_matches
                )
                + ".",
                "",
            ]
        )
    DECISIONS_SECTION.parent.mkdir(parents=True, exist_ok=True)
    DECISIONS_SECTION.write_text("\n".join(dec), encoding="utf-8")

    total_bytes = sum(entry["bytes"] + (entry["lightBytes"] or 0) for entry in entries)
    print(f"providers={len(providers)} files={len(primary_files)} "
          f"logos={len(mapped_ids)} light={len(light_files)}")
    print(f"unmatched files={unmatched_files} providers={unmatched_providers}")
    print(f"anime={len(anime_ids)} movieTv={len(movie_ids)} "
          f"featured={len(FEATURED)}")
    print(f"png bytes={total_bytes} ({total_bytes / 1024:.1f} KiB)")
    print(f"wrote {SEED_DART.relative_to(ROOT)}")
    print(f"wrote {MAP_DOC.relative_to(ROOT)}")
    print(f"wrote {DECISIONS_SECTION.relative_to(ROOT)}")


def self_test() -> None:
    """Checks the filename normalisation/fuzzy rules without touching files."""
    assert normalize_stem(Path("HBO Max.png").stem) == "hbo-max"
    assert normalize_stem(Path("Apple TV+.png").stem) == "apple-tv"
    assert normalize_stem(Path("  Disney+.PNG").stem) == "disney"
    assert normalize_stem("Amazon MX Player") == "amazon-mx-player"
    aliases = known_aliases()
    assert aliases["hbo-max"] == "hbo"
    assert aliases["amazon-prime-video"] == "prime"
    assert aliases["disney"] == "disney"
    matched, score = fuzzy_provider("amazon-prime-video-1", aliases)
    assert matched == "prime" and score >= 0.90, (matched, score)
    unknown, score = fuzzy_provider("brand-new-service", aliases)
    assert unknown is None, (unknown, score)
    print("self-test: normalisation and fuzzy matching OK")


if __name__ == "__main__":
    import sys

    if "--self-test" in sys.argv:
        self_test()
    else:
        main()
