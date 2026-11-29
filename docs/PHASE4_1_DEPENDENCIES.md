# Phase 4.1 dependency log

Only two direct dependencies were added for CR-18. Both are local-device plugins;
neither adds a network client, account system or analytics SDK.

| Package | Version | Why it is essential | Platform behaviour |
|---|---|---|---|
| `image_picker` | `^1.2.4` | Opens the Android system photo picker for the profile avatar and cover. | Gallery only; no camera, storage or photo permission is requested by this build. `maxWidth`/`maxHeight` downscale to 512/1440 px and `imageQuality: 85` re-encodes as JPEG, dropping the original EXIF/GPS block. |
| `path_provider` | `^2.1.6` | Gives the app-support directory where the copied avatar/cover JPEGs live. | Local app storage only; pictures are never uploaded or referenced from their original location. |

## Notes

- `shared_preferences` remains the only persistence dependency.
- No Firebase, HTTP, authentication, provider/scraper or keystore dependency was
  added.
- The transitive packages are recorded in `pubspec.lock`. `flutter pub add`
  pulled `mime`, `objective_c`, `path_provider_android`,
  `path_provider_foundation`, `pub_semver`, `record_use`, `typed_data` and
  `yaml`; they are implementation details of the two plugins above.
- APK impact is measured in the final Phase 4.1 build report, not guessed here.
