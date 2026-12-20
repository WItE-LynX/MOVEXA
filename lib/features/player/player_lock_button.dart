import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Floating lock affordance on the left-middle edge of the player.
///
/// Kept out of the top bar so it stays reachable in one thumb movement while
/// landscape controls are visible and does not compete with the title row.
class PlayerLockOverlay extends StatelessWidget {
  const PlayerLockOverlay({super.key, required this.onLock});

  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.x3),
          child: IconButton(
            key: const ValueKey<String>('player-lock'),
            tooltip: 'Lock controls',
            style: IconButton.styleFrom(
              minimumSize: const Size(46, 46),
              backgroundColor: Colors.white.withValues(alpha: 0.09),
              foregroundColor: Colors.white,
            ),
            onPressed: onLock,
            icon: const Icon(Icons.lock_open_rounded, size: 22),
          ),
        ),
      ),
    );
  }
}
