# Resume point — Phase 4.1 device test

**Written:** 29 November 2026, after reading the old session export.
**Job that was running:** `DEVICE_TEST_41` — measure-only device test of the
Phase 4.1 build, checks T-01…T-24. No code changes.
**Device:** Samsung SM-A217F, Android 12, 720x1600, density 280, free 1.85 GB.
**Installed build:** `Phase 4.1` / `2026-11-29 13:24 | ef32c3e`
(`t01_about.png`; `lastUpdateTime=2026-11-29 14:50:14`). This is the build the
old session tested.

## Where the old session stopped

- Last tool call: `read t12_search.png` at 16:58:44 (export idx 3721).
- Next assistant message was empty; the free-usage 429 hit at 16:59:52
  (idx 3722/3723). The user retried "continue" until 19:33; every attempt
  failed with the same 429.
- **In flight:** T-12 Search scoping. The search screen was open, scoped to
  Anime, with the keyboard up and no query entered. T-12 must be redone from
  its beginning.

## Checks recovered with evidence

| Check | State | Evidence |
|---|---|---|
| T-01 Device/install | PASS | `t01_about.png` shows the stamp; `build_logs/resume_device_state.txt` has model, Android 12, 720x1600, 280 dpi, 1.85 GB free, versionName 0.1.0, lastUpdateTime 14:50:14. |
| T-02 Cold start | PASS | `t02_cold.mp4`, `t02_contact.jpg`: X at 2.88 s, larger X at 3.59 s, Who's watching at 4.32 s; no white frame. |
| T-03 Warm resume | PASS | `t03_resume.png`: resumed to the Profile tab, no Who's watching. |
| T-04 Who's watching | PASS | `t04_a.png`, `t04_b.png`: different backgrounds; You/Add/Login; no Kids Mode; avatar 196 px = 27.2% of width. Profile steps at y=723 from illustration content, no full-width UI line. |
| T-05 Choosing You | PASS (redone) | Old `t05_home.png` was the Profile-pill path, not launch. Cold-start redo: `t05_redo_whos_watching.png` -> tap You -> `t05_redo_after_you.png` is Home. |
| T-06 Home hero | PASS (recomputed) | `ui_top3.xml`: hero node `[0,0][720,787]`; 787/1600 = 0.492 (target 0.50 +/- 0.03); tiles start at y=787. `t06_top.png` confirms full-bleed. |
| T-07 Home rails | PARTIAL | `t07_rail_titles.txt` lists 13 rails (>=12). Customise Home is only covered by a widget test; no device evidence. Redo that sub-item. |
| T-08 Dock glass | PASS (numbers) | `t08_metrics.txt`: bright-vs-flat mean abs diff 4.72, 12.31% of pixels >10; `t08_contact.jpg` for the user's eye. |
| T-09 Dock collapse | PASS | `ui_top3.xml` and `ui_after_c3.xml`: hamburger `[584,1386][669,1472]` identical; 4-frame strips and videos exist. |
| T-10 Popup | PASS | `t10_popup.png`: Anime, Movies & Series, Manga, Novels, Senpai only; Songs/Visuals occurrences 0/0. |
| T-11 Type switching | PASS | `t11_type_scan.txt`: foreign titles none for all four types; `t11_*_top/end.png`; `t11_persist.png` shows Novels after relaunch. Novel "5 seen" is a scan artifact: Winter's Ledger is visible but truncated to "Winte...". |
| T-12 Search scoping | NOT VERIFIED | `t12_search.png` is only the empty scoped search screen; no query, no result. Redo. |

## Resume order

1. T-07 gap: Settings > Customise Home reachable on the device (earliest
   uncertain sub-item).
2. T-12 from its beginning, then T-13 … T-24 in order.
3. Skip only checks that are EVIDENCE-OK/RECOMPUTED on build `ef32c3e`.

## Leftovers and cautions

- Phone: `/sdcard/MOVEXA_TEST/ui.xml` (10,228 B) is left over; delete at the end.
- No code changes; this is a measurement-only job.
- T-08's visual verdict is the user's (contact sheet).
- Captures stay in `D:\MOVEXA\visual_ref\verify\`, never in git.
