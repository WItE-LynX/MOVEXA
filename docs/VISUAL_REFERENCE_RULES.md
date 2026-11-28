# Visual reference rules — standing rule for every phase

**Status:** LOCKED. Applies to every phase, every screen and every tuning session.
**Visual source:** the old-app screenshots under `D:\MOVEXA\visual_ref`.
**Spec source:** `D:\MOVEXA\SPEC_V2` (read-only).
**App work copy:** `D:\MOVEXA\app`.

The screenshots are the visual source of truth for look, layout and states. The
spec decides behaviour and features. The kit decides real numbers. When the two
disagree, do not choose silently: log the conflict and recommend one option.

## R1 — Look up and view the reference before touching a screen

Before building or changing **any** screen in **any** phase:

1. Look up the screen and state in `D:\MOVEXA\visual_ref\INDEX_PC.md`.
2. Open and actually view the listed frames (not just the index row).
3. Add a **Visual references** table to the phase plan file:

   | Screen | Screenshot IDs | What was matched | What differs on purpose and why |
   |---|---|---|---|

4. If the screen has no frame, write **no visual reference** in the table and
   follow R4.

## R2 — What the screenshots decide, and what they do not

**The screenshots decide:** look, layout, element order, proportions, colours,
shapes, motion feel and visible states.

**The screenshots do NOT decide:**

- **Real numbers.** Kit values win. A number measured from a screenshot is
  `[OBSERVED]` and may only be used to find the matching kit token. Never turn a
  measured pixel count into a production constant.
- **Behaviour and features.** The spec decides.
- **Anything deferred or excluded:** chat, shared watchlists, account deletion
  and export, real-money Premium, Songs and Visuals, Sources/extension systems,
  brand-logo grids, cloud sync and external players.

## R3 — Frame sizes and measurement

- Frames come in three sizes: **1080×2256**, **720×1600** and **1600×720
  landscape**.
- Compare with **percentages of width and height**, never raw pixels.
- Take colours from the **1080-wide** frames.
- Treat landscape frames as the video player and reader.

## R4 — Missing reference

Where no screenshot exists for a screen or state:

- say **“no visual reference”** in the phase plan and report;
- follow the spec and the kit;
- do not invent a look.

List every such screen and state in the phase report.

## R5 — Third-party artwork

Third-party artwork in the screenshots (posters, covers, avatars, backgrounds,
logos, mascots) is **never** copied into the app or its assets. Use
`ASSET_INDEX` assets or neutral placeholder gradients with initials. Ignore
recording artefacts: pale touch circles, tilted frames and status-bar items.

## R6 — Privacy

Never transcribe emails, account IDs, tokens, passwords or real personal names
from a screenshot. Flag such screenshots to the user instead. Screenshots stay
local: never add them to git, never upload them, never rename, move or delete
them.

## R7 — Verify after building

After a screen is built:

1. If an `adb` device is authorised, capture the new screen.
2. Compare it side by side with the reference (use `docs/TUNE_WORKFLOW.md` and
   the tune tools if they exist).
3. List what still differs.
4. Count repeated elements (dots, tabs, icons, cards) twice by zooming.

## R8 — User visual override

A direct visual instruction in a tuning session wins over everything except
R5 and R6. Log it in `docs/TUNE_LOG.md` as **USER-OVERRIDE** with the old value
and how to revert.

## R9 — Screenshot vs spec/kit conflict

If a screenshot conflicts with the spec or kit, do not choose silently:

1. Log it in the decisions file.
2. Give a recommendation.
3. List it in the phase summary.

## Index and gap files

- `D:\MOVEXA\visual_ref\INDEX_PC.md` — every frame once: ID, file, screen name,
  spec ID, state, resolution, confidence.
- `D:\MOVEXA\visual_ref\BY_SCREEN.md` — spec screen ID → frame IDs, states
  covered, states missing.
- `D:\MOVEXA\visual_ref\GAPS.md` — spec screens with no frame; frames with no
  spec screen.

These files are indexes only. The screenshot files are read-only and are never
modified.
