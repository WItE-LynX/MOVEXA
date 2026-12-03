import 'dart:io';

/// Lightweight connection-type probe used by the CR-48 image policy and the
/// CR-50 trailer autoplay policy. It reads local interface names only; no
/// network request and no permission beyond the existing INTERNET access.
class ConnectivityProbe {
  const ConnectivityProbe();

  Future<bool> isWifi() async {
    try {
      final List<NetworkInterface> interfaces =
          await NetworkInterface.list(includeLinkLocal: false);
      for (final NetworkInterface interface in interfaces) {
        final String name = interface.name.toLowerCase();
        if (name.startsWith('wlan') || name.startsWith('en')) return true;
      }
      return false;
    } on Object {
      return false;
    }
  }
}
