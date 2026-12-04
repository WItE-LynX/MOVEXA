# Dependency log — Batch A2 and Batch A3

CR-43 needs two local-device plugins. Batch A3 adds the official YouTube embed
WebView and the external-link launcher. Every direct dependency is pinned to an
exact version that was published at least 14 days before this work. None adds an
account, analytics, a content provider, a stream resolver or an automatic
updater. From Batch A3 the app makes HTTPS requests only through the AniList
metadata layer and the official YouTube embed hosts (`network_allowlist.dart`).

| Package | Pinned version | Published | Why it is essential | Platform behaviour |
|---|---|---|---|---|
| `video_player` | `2.14.1` | 2 October 2026 (62 days before 3 December 2026) | Plays the video file the user picks. `VideoPlayerController.file` covers filesystem paths and `VideoPlayerController.contentUri` covers Android Storage Access Framework `content://` grants. | Android ExoPlayer via `video_player_android 2.13.0`. The controller is created only from a picker result; nothing is fetched from a URL. No storage permission is requested. Playback is local and stops when the screen is disposed. |
| `file_picker` | `13.4.0` | 16 November 2026 (17 days before 3 December 2026) | Opens the Android system document picker for one video (`FileType.video`) and optional `.srt`/`.vtt` subtitles (`FileType.custom`). | Android Storage Access Framework; returns either a readable path or a `content://` URI. No broad storage permission, no gallery upload and no copy of the file outside the app. |

## Pinned transitive implementation packages

Recorded in `pubspec.lock`; they exist only to implement the two plugins above.

| Package | Version |
|---|---|
| `video_player_android` | 2.13.0 |
| `video_player_platform_interface` | 6.9.0 |
| `video_player_web` | 2.4.0 |
| `android_file_picker` | 2.2.2 |
| `file_picker_platform_interface` | 4.3.0 |
| `file_picker_darwin` | 2.5.2 |
| `file_picker_linux` | 2.0.5 |
| `file_picker_web` | 4.2.2 |
| `windows_file_picker` | 2.0.2 |

`file_picker 13.4.0` is federated: `android_file_picker` is its Android
implementation and the other platform packages are pulled by the lock file but
are not compiled or registered in this Android build.

## Batch A3 additions

| Package | Pinned version | Published | Why it is essential | Platform behaviour |
|---|---|---|---|---|
| `webview_flutter` | `^4.9.0` (resolved `4.9.0` in `pubspec.lock`) | 9 July 2024 (well over 14 days before 4 December 2026) | CR-50 needs the official YouTube embedded player inside the title hero and the full-screen trailer. The package supplies one `WebViewController`; the app never loads arbitrary web content. | Android system WebView. `TrailerEmbed` restricts every navigation to the official HTTPS embed hosts and loads a local wrapper with base `https://www.youtube-nocookie.com`. No cookies, no login, no JavaScript channel carrying user data. |
| `url_launcher` | `^6.3.2` (resolved `6.3.2`) | Published before the 14-day window; already in `pubspec.lock` | CR-51 “Official links” open AniList external links (official site, streaming pages) in the system browser. MOVEXA never plays from those links. | Android `ACTION_VIEW` intent. Only `https` links from AniList's `externalLinks` are offered; no in-app browser and no page content is read back. |

Pinned transitive implementation packages for these two plugins:

| Package | Version |
|---|---|
| `webview_flutter_android` | 3.16.9 |
| `webview_flutter_platform_interface` | 2.15.1 |
| `webview_flutter_wkwebview` | 3.26.0 |
| `url_launcher_android` | 6.3.29 |
| `url_launcher_platform_interface` | 2.3.2 |

The metadata HTTP client is the Dart SDK `HttpClient` from `dart:io`
(`metadata_transport.dart`), not a pub package. It is wrapped by one
`MetadataTransport` interface so tests inject a fake, and it is gated by
`network_allowlist.dart`.

## Notes

- `shared_preferences`, `path_provider` and `image_picker` remain the other
  direct dependencies from earlier phases.
- No Firebase, authentication, provider/scraper, downloader or keystore
  dependency was added.
- `video_player` can play network URLs in general, but this app never constructs
  such a controller; it still plays only the user-picked local file.
- The only network features are AniList metadata (Dart `HttpClient`) and the
  official YouTube embed (`webview_flutter`), both behind the host allowlist.
- APK size and memory impact are measured in `docs/BATCH_A3_REPORT.md`, not
  guessed here.
