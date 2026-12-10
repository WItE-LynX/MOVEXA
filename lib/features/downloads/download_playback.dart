import 'package:flutter/material.dart';

import '../catalogue/data/mock_catalogue.dart';
import '../player/local_video_player_screen.dart';
import 'download_service.dart';
import 'local_dash_server.dart';

/// Opens a completed download, including offline DASH folders.
Future<void> openDownloadedEpisode(
  BuildContext context,
  DownloadTask task, {
  CatalogueEntry? entry,
  String? title,
}) async {
  if (task.status != DownloadStatus.completed) return;
  final String? path = task.filePath;
  if (path == null) return;
  final String label = title ?? task.name;
  if (task.isDashDownload) {
    try {
      final String url = await LocalDashServer.instance.serve(path);
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LocalVideoPlayerScreen(
            entry: entry,
            title: label,
            networkUrl: url,
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not open the DASH download: $error')),
        );
    }
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LocalVideoPlayerScreen(
        entry: entry,
        title: label,
        filePath: path,
      ),
    ),
  );
}
