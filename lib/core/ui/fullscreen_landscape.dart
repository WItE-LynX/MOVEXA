import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CR-12/CR-43 — fullscreen reader and player chrome with an orientation mode.
///
/// [mode] accepts the reader/player preference labels. `Auto` allows both
/// directions, `Portrait` and `Landscape` lock one axis, and `System` leaves the
/// device decision alone. [fullscreen] hides the status and navigation bars;
/// turning it off keeps edge-to-edge chrome visible. Disposing restores portrait
/// plus edge-to-edge chrome.
class FullscreenLandscape extends StatefulWidget {
  const FullscreenLandscape({
    super.key,
    required this.child,
    this.mode = 'Landscape',
    this.fullscreen = true,
  });

  final Widget child;
  final String mode;
  final bool fullscreen;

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

  static List<DeviceOrientation> orientationsFor(String mode) {
    switch (mode) {
      case 'Portrait':
        return portraitOrientations;
      case 'Landscape':
        return landscapeOrientations;
      case 'Auto':
        return <DeviceOrientation>[
          ...portraitOrientations,
          ...landscapeOrientations,
        ];
      case 'System':
      default:
        return const <DeviceOrientation>[];
    }
  }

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
      FullscreenLandscape.orientationsFor(widget.mode),
    );
    await SystemChrome.setEnabledSystemUIMode(
      widget.fullscreen
          ? SystemUiMode.immersiveSticky
          : SystemUiMode.edgeToEdge,
    );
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
