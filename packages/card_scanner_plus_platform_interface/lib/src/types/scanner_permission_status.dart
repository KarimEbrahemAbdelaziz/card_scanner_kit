/// The state of the camera permission.
///
/// On the wire it is the enum value's name, for example `"granted"`.
enum ScannerPermissionStatus {
  /// The user hasn't been asked yet.
  notDetermined,

  /// The app may use the camera.
  granted,

  /// The user declined, but the app may ask again (Android only).
  denied,

  /// Only the system Settings app can grant access now: on iOS after any
  /// denial, on Android after "Don't ask again".
  permanentlyDenied,

  /// A device policy, such as parental controls, blocks the camera. The user
  /// can't grant access (iOS only).
  restricted;

  /// Decodes a wire name. Unknown names read as [denied].
  static ScannerPermissionStatus fromWire(Object? value) =>
      values.asNameMap()[value] ?? denied;

  /// Encodes as the wire name.
  String toWire() => name;

  /// Whether asking with a system prompt can still change the status.
  bool get canRequest => this == notDetermined || this == denied;
}
