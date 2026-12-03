/// Single gate for remote artwork. It starts closed so tests and the offline
/// sample catalogue never attempt an image request. `MetadataService`
/// configures it from the user's Online metadata and Load images settings.
class NetworkImageGate {
  const NetworkImageGate._();

  static bool Function() isAllowed = _never;
  static bool Function() get allowed => isAllowed;

  static bool _never() => false;
}
