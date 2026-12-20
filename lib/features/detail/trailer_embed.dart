import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/network/network_allowlist.dart';
import 'hero_trailer_policy.dart';

/// CR-50: one official YouTube embed, hosted on the allowlisted
/// `www.youtube-nocookie.com` player. The wrapper page exists only to expose
/// pause/play/mute over `postMessage`; no video bytes are ever touched by Dart.
class OfficialTrailerView extends StatefulWidget {
  const OfficialTrailerView({
    super.key,
    required this.videoId,
    this.muted = true,
    this.paused = false,
    this.controls = false,
    this.onReady,
    this.onError,
  });

  final String videoId;
  final bool muted;
  final bool paused;
  final bool controls;
  final VoidCallback? onReady;
  final VoidCallback? onError;

  @override
  State<OfficialTrailerView> createState() => _OfficialTrailerViewState();
}

class _OfficialTrailerViewState extends State<OfficialTrailerView> {
  WebViewController? _controller;
  Timer? _readyTimer;
  bool _ready = false;

  /// Commands requested before the embed finished loading. Applying them after
  /// `onPageFinished` keeps an early unmute/play from being dropped.
  final List<String> _pendingCommands = <String>[];

  @override
  void initState() {
    super.initState();
    _boot();
  }

  void _boot() {
    if (!isValidTrailerId(widget.videoId)) {
      widget.onError?.call();
      return;
    }
    final WebViewController controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            final Uri? uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            if (uri.scheme == 'about' || uri.scheme == 'data') {
              return NavigationDecision.navigate;
            }
            if (uri.scheme == 'https' &&
                NetworkAllowlist.isYoutubeEmbedHost(uri.host)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (String _) {
            _readyTimer?.cancel();
            _readyTimer = Timer(const Duration(milliseconds: 700), () {
              if (!mounted) return;
              setState(() => _ready = true);
              _flushReady();
              widget.onReady?.call();
            });
          },
          onWebResourceError: (WebResourceError error) {
            if (error.isForMainFrame ?? false) widget.onError?.call();
          },
        ),
      )
      ..loadHtmlString(
        _wrapperHtml(
          widget.videoId,
          muted: widget.muted,
          controls: widget.controls,
        ),
        baseUrl: 'https://www.youtube-nocookie.com',
      );
    _controller = controller;
  }

  @override
  void didUpdateWidget(OfficialTrailerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool mutedChanged = oldWidget.muted != widget.muted;
    final bool pausedChanged = oldWidget.paused != widget.paused;
    // Unmuting must not interrupt playback: YouTube's embed can stay paused
    // after `unMute`, so explicitly resume when it is supposed to be playing.
    for (final String func in trailerEmbedCommands(
      mutedChanged: mutedChanged,
      muted: widget.muted,
      pausedChanged: pausedChanged,
      paused: widget.paused,
    )) {
      _send(func);
    }
  }

  /// Applies queued state changes and the current state once the iframe is
  /// ready. The iframe URL starts muted, so the current mute flag is sent only
  /// when it differs from the initial value.
  void _flushReady() {
    if (_controller == null) return;
    for (final String func in _pendingCommands.toList()) {
      _sendNow(func);
    }
    _pendingCommands.clear();
    _sendNow(widget.paused ? 'pauseVideo' : 'playVideo');
  }

  void _send(String func) {
    if (!_ready) {
      if (func != 'playVideo' && !_pendingCommands.contains(func)) {
        _pendingCommands.add(func);
      }
      return;
    }
    _sendNow(func);
  }

  void _sendNow(String func) {
    final WebViewController? controller = _controller;
    if (controller == null) return;
    controller.runJavaScript('''
      (function() {
        var frame = document.getElementById('yt');
        if (!frame || !frame.contentWindow) return;
        frame.contentWindow.postMessage(
          JSON.stringify({event: 'command', func: '$func', args: []}), '*');
      })();
    ''');
  }

  @override
  void dispose() {
    _readyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WebViewController? controller = _controller;
    if (controller == null) return const ColoredBox(color: Colors.black);
    return ColoredBox(
      color: Colors.black,
      child: WebViewWidget(controller: controller),
    );
  }
}

/// Commands a mute/pause state change must send to the YouTube iframe.
///
/// Unmuting alone can leave the embed paused on Android WebView, so when the
/// trailer should still be playing `unMute` is followed by `playVideo`.
@visibleForTesting
List<String> trailerEmbedCommands({
  required bool mutedChanged,
  required bool muted,
  required bool pausedChanged,
  required bool paused,
}) {
  final List<String> commands = <String>[];
  if (mutedChanged) commands.add(muted ? 'mute' : 'unMute');
  if (pausedChanged) {
    commands.add(paused ? 'pauseVideo' : 'playVideo');
  } else if (mutedChanged && !muted && !paused) {
    commands.add('playVideo');
  }
  return commands;
}

String _wrapperHtml(
  String videoId, {
  required bool muted,
  required bool controls,
}) {
  final Uri embed = NetworkAllowlist.youtubeEmbed(
    videoId,
    muted: muted,
    controls: controls,
    enableJsApi: true,
  );
  // The JS API rejects postMessage commands without a matching origin on
  // some Android WebViews, which made unmute/pause do nothing.
  final String src = embed
      .replace(
        queryParameters: <String, String>{
          ...embed.queryParameters,
          'origin': 'https://www.youtube-nocookie.com',
        },
      )
      .toString()
      .replaceAll('&', '&amp;');
  return '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<style>
  html, body { margin: 0; padding: 0; height: 100%; background: #000; overflow: hidden; }
  iframe { display: block; width: 100%; height: 100%; border: 0; }
</style>
</head>
<body>
<iframe id="yt" src="$src" title="Official trailer"
  allow="autoplay; encrypted-media; picture-in-picture"
  allowfullscreen></iframe>
</body>
</html>
''';
}
