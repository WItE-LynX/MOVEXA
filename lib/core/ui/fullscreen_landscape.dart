import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CR-12 — fullscreen landscape for the video player and the readers only.
///
/// The app is portrait by default (see `main.dart`). This wrapper asks the
/// platform for either landscape direction, hides the system bars, and restores
/// portrait plus edge-to-edge chrome when the route is disposed. Safe-area
/// handling stays with the child screens so notches and cutouts are respected
/// in both orientations.
class FullscreenLandscape extends StatefulWidget {
  const FullscreenLandscape({super.key, required this.child});

  final Widget child;

  /// The orientations the player and readers may use. Kept public so tests and
  /// future surfaces share one list instead of copying device values.
  static const List<DeviceOrientation> landscapeOrientations =
      <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  /// The rest of the app stays upright.
  static const List<DeviceOrientation> portraitOrientations =
      <DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ];

  @override
  State<FullscreenLandscape> createState() => _FullscreenLandscapeState();
}

class _FullscreenLandscapeState extends State<FullscreenLandscape> {
  @override
  void initState() {
    super.initState();
    _enter();
  }

  Future<void> _enter() async {
    await SystemChrome.setPreferredOrientations(
      FullscreenLandscape.landscapeOrientations,
    );
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _exit();
    super.dispose();
  }

  Future<void> _exit() async {
    await SystemChrome.setPreferredOrientations(
      FullscreenLandscape.portraitOrientations,
    );
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
