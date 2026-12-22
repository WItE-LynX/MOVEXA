<div align="center">

<img src="assets/branding/logo.png" width="120" alt="MOVEXA" />

# MOVEXA

**Your Gateway to Endless Fantasies**

### A modern, open-source tracker & manager for anime, movies, series, manga & light novels — on Android

[![Stars](https://img.shields.io/github/stars/WItE-LynX/MOVEXA?style=for-the-badge&label=Stars&color=38BDF8&labelColor=0B0D14)](https://github.com/WItE-LynX/MOVEXA/stargazers)
[![License](https://img.shields.io/badge/License-GPL--3.0-38BDF8?style=for-the-badge&labelColor=0B0D14)](LICENSE)
[![Flutter](https://img.shields.io/badge/Built%20with-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![WItE-LynX](https://img.shields.io/badge/By-WItE--LynX-38BDF8?style=for-the-badge&logo=github&logoColor=white&labelColor=0B0D14)](https://github.com/WItE-LynX)

<br/>

<a href="https://github.com/WItE-LynX/MOVEXA/issues">
  <img src="https://img.shields.io/badge/REPORT_AN_ISSUE-38BDF8?style=for-the-badge&logo=github&logoColor=white&labelColor=0B0D14" alt="Report an issue" height="42"/>
</a>
&nbsp;
<a href="https://wite-lynx.github.io/MOVEXA/">
  <img src="https://img.shields.io/badge/WEBSITE-38BDF8?style=for-the-badge&logo=googlechrome&logoColor=white&labelColor=0B0D14" alt="Website" height="42"/>
</a>

</div>

---

## Overview

MOVEXA is an open-source Android app for keeping anime, movies, series,
manga and light novels in one place. It focuses on **discovery**, **tracking**,
**personal library management** and **playback** — wrapped in a clean interface
that belongs to you.

- **Home & discovery** — hero carousel, trending rails, genres, schedule and search
- **Library** — My List, history, progress and per-profile collections
- **Video player** — built on `media_kit`, with subtitles, gestures and quality controls
- **Manga reader** — configurable reading direction, tap zones and chapter downloads
- **Offline downloads** — save episodes and chapters for later
- **Sources hub** — bring your own repositories (CloudStream, Aniyomi, Mihon, LNReader, Stremio addons) and the official **MOVEXA Providers** repo
- **Profiles** — separate lists and history, plus Kids Mode and profile limits
- **Privacy Centre** — see what is stored, use incognito and clear local data
- **Personalisation** — themes, accent colours, poster styles and companions
- **Metadata** — Movies & Series details from TMDB; Anime, Manga & Novel stay local unless connected
- **No ads. No account required.** Sign in only if you want to.

---

## Builds

Signed binary builds are published on the
[GitHub Releases](https://github.com/WItE-LynX/MOVEXA/releases) page.

To build MOVEXA from source, follow [BUILDING.md](BUILDING.md).

### Requirements

- Android 7.0 or newer (minSdk 24)
- Storage space for downloads and installed sources

---

## Sources

MOVEXA is a **tracking and management tool**. It ships with **no built-in
streaming providers** — you choose what to add under **Settings → Sources**:

| Ecosystem | What it adds |
| --- | --- |
| **MOVEXA** | The official [MOVEXA Providers](https://github.com/WItE-LynX/movexa-providers) repo — JavaScript sources maintained for MOVEXA |
| **CloudStream** | `.cs3` extensions from CloudStream repositories |
| **Aniyomi** | Aniyomi extension repositories |
| **Mihon** | Mihon manga extension repositories |
| **LNReader** | Novel plugin repositories |
| **Stremio** | Addon catalogues, links and subtitles |
| **Mangayomi** | Streaming, manga and novel sources |

Each ecosystem keeps its own repository list. Adding a repository shows its
sources; installing a source downloads it to your device. Nothing is preloaded
or bundled in the APK.

---

## Tech Stack

- **Flutter / Dart** — app framework
- **media_kit** — video playback
- **TMDB** — Movies & Series metadata
- **CloudStream / Aniyomi / Mihon** compatibility hosts for user-installed extensions

---

## FAQ

<details>
<summary><b>Does MOVEXA host or stream any content?</b></summary>
<br/>
No. MOVEXA is a tracking and management tool only — it does not host, provide,
distribute, or maintain streaming content or extensions. Users add their own
repositories and sources, and are responsible for them.
</details>

<details>
<summary><b>Is MOVEXA free?</b></summary>
<br/>
Yes — MOVEXA is free software under the GPL-3.0 license. The corresponding
source is published in this repository.
</details>

<details>
<summary><b>Where do sources come from?</b></summary>
<br/>
You add them. Open <b>Settings → Sources</b> and add a repository, or install the
official <a href="https://github.com/WItE-LynX/movexa-providers">MOVEXA Providers</a>
repository. The app ships empty by design.
</details>

<details>
<summary><b>How do I get support or report a bug?</b></summary>
<br/>
Open an <a href="https://github.com/WItE-LynX/MOVEXA/issues">issue on GitHub</a>.
</details>

---

## Disclaimer

> **MOVEXA is a tracking and management tool only.** It does not host, provide,
> distribute, or maintain streaming content or extensions.

- **User Responsibility** — Users are solely responsible for how they use the
  app and any third-party services or extensions they choose to interact with,
  and must comply with all applicable laws, copyright, and intellectual property
  rights.
- **No Liability** — The developer of MOVEXA disclaims all liability for misuse,
  legal issues, or violations arising from user actions. Legal concerns related
  to third-party services or extensions must be directed to their creators, not
  MOVEXA.
- **Services** — MOVEXA integrates only with official APIs of supported
  services. Third-party extensions are the responsibility of their creators, not
  the MOVEXA developer.

---

## Contributing

Contributions are welcome — bug fixes, translations, documentation, and new
providers. See [NOTICE.md](NOTICE.md) for third-party code and licenses.
Community providers live in the separate
[movexa-providers](https://github.com/WItE-LynX/movexa-providers) repository.

---

## License

Copyright (C) 2026 **LynX**

MOVEXA is licensed under the **[GNU GPL-3.0](LICENSE)**. See the included
license file for the complete terms, and [NOTICE.md](NOTICE.md) for the
third-party components included in this combined work. Third-party artwork,
characters, logos and trademarks remain the property of their respective
owners and are not relicensed by MOVEXA.

<div align="center">

<br/>

<img src="assets/branding/logo.png" width="70" alt="MOVEXA"/>

### MOVEXA

_Made with ❤️ for anime, movie & manga fans._

<br/>

[⭐ Star the repository](https://github.com/WItE-LynX/MOVEXA)
&nbsp;&nbsp;•&nbsp;&nbsp;
[🐛 Report an issue](https://github.com/WItE-LynX/MOVEXA/issues)

<br/>

<sub>Part of the <a href="https://github.com/WItE-LynX"><b>WItE-LynX</b></a> constellation · white Iberian lynx · quiet commits, loud worlds.</sub>

</div>
