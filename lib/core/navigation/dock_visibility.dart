import 'package:flutter/widgets.dart';

/// CR-55: one collapse state for every scrolling surface in the root shell.
///
/// The pill dock animates into the fixed round section-switcher button when a
/// vertical list scrolls down and comes back on scroll up. The round button is
/// painted by [ShellDock] outside the animated child, so it never moves.
class DockVisibilityController extends ChangeNotifier {
  DockVisibilityController({bool enabled = true, this.collapseAfter = 0})
      : _enabled = enabled;

  bool _enabled;
  bool _collapsed = false;

  /// The feed offset that must be passed before scrolling down tucks the
  /// dock. The root shell sets this to the hero height so every tab keeps the
  /// Home rule: small nudges and the hero itself never hide the pill.
  double collapseAfter;

  bool get enabled => _enabled;
  bool get collapsed => _collapsed;

  /// Turning the setting off always restores the pill. The setter only
  /// notifies when the visual state actually changes, so it is safe to call
  /// from `didChangeDependencies`.
  set enabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    if (!value && _collapsed) {
      _collapsed = false;
      notifyListeners();
    }
  }

  void expand() {
    if (!_collapsed) return;
    _collapsed = false;
    notifyListeners();
  }

  void collapse() {
    if (_collapsed || !_enabled) return;
    _collapsed = true;
    notifyListeners();
  }

  void setCollapsed(bool value) => value ? collapse() : expand();

  /// Handles one bubbled [ScrollNotification]. Returns false so the
  /// notification keeps travelling to any screen-level listener.
  bool onScroll(ScrollNotification notification) {
    if (!_enabled || notification.metrics.axis != Axis.vertical) return false;
    if (notification.metrics.pixels <= 0) {
      expand();
      return false;
    }
    if (notification is! ScrollUpdateNotification) return false;
    final double delta = notification.scrollDelta ?? 0;
    if (delta.abs() < 2) return false;
    if (delta > 0 && notification.metrics.pixels > collapseAfter) {
      collapse();
    } else if (delta < 0) {
      expand();
    }
    return false;
  }
}

/// Exposes the root shell's dock controller to descendant screens and tests.
class DockVisibilityScope extends InheritedNotifier<DockVisibilityController> {
  const DockVisibilityScope({
    super.key,
    required DockVisibilityController controller,
    required super.child,
  }) : super(notifier: controller);

  static DockVisibilityController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<DockVisibilityScope>()
        ?.notifier;
  }
}
