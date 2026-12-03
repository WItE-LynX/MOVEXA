# Batch A2 dependency log

CR-43 needs two local-device plugins. Both are pinned to exact versions that
were published at least 14 days before this work, and neither adds an account,
analytics, provider, resolver or network client. The app still makes no network
requests of its own.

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

## Notes

- `shared_preferences`, `path_provider` and `image_picker` remain the only other
  direct dependencies and were introduced in earlier phases.
- No Firebase, HTTP, authentication, provider/scraper, downloader or keystore
  dependency was added.
- Neither plugin requests internet access. `video_player` can play network URLs
  in general, but this app never constructs such a controller.
- APK size and memory impact are measured in `docs/BATCH_A2_REPORT.md`, not
  guessed here.
