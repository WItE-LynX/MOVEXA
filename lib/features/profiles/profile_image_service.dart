import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Which local profile picture is being replaced.
enum ProfileImageKind { avatar, cover }

/// Avatar long edge in pixels (CR-18).
const int profileAvatarEdge = 512;

/// Cover long edge in pixels (CR-18).
const int profileCoverEdge = 1440;

/// JPEG quality used after the picker downsizes the picture (CR-18).
const int profileJpegQuality = 85;

/// Injected in tests so no platform picker or file system is touched.
typedef ProfileImagePicker = Future<String?> Function(ProfileImageKind kind);

/// Opens the Android system photo picker, then copies a resized JPEG into app
/// storage (CR-18).
///
/// `image_picker` uses the system picker, so this build never asks for storage
/// or camera permission. `maxWidth`/`maxHeight` downscale to 512 px for the
/// avatar and 1440 px for the cover; `imageQuality` re-encodes as JPEG q85,
/// which also drops the original EXIF/GPS block. The original file is never
/// referenced or uploaded.
Future<String?> pickAndStoreProfileImage(ProfileImageKind kind) async {
  final int edge =
      kind == ProfileImageKind.avatar ? profileAvatarEdge : profileCoverEdge;
  final XFile? picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: edge.toDouble(),
    maxHeight: edge.toDouble(),
    imageQuality: profileJpegQuality,
    requestFullMetadata: false,
  );
  if (picked == null) return null;

  final Directory support = await getApplicationSupportDirectory();
  final Directory folder = Directory(
    '${support.path}${Platform.pathSeparator}profile',
  );
  await folder.create(recursive: true);
  final String name = kind == ProfileImageKind.avatar ? 'avatar' : 'cover';
  final String target = '${folder.path}${Platform.pathSeparator}${name}_'
      '${DateTime.now().microsecondsSinceEpoch}.jpg';
  await File(picked.path).copy(target);
  return target;
}

/// Deletes a replaced local picture. Missing files are ignored.
Future<void> deleteProfileImage(String? path) async {
  if (path == null || path.isEmpty) return;
  try {
    final File file = File(path);
    if (await file.exists()) await file.delete();
  } catch (_) {
    // A missing or read-only file only means the old picture stays on disk.
  }
}
