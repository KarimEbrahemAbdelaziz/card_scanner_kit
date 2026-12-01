/// Helpers for reading values received over a platform channel.
///
/// They accept every shape the platforms produce for the same value: Swift
/// and Kotlin may send a whole number as an `int` where Dart expects a
/// `double`, and JSON fixtures decode maps as `Map<String, dynamic>`.
library;

/// [value] as a map, or a [FormatException] naming [type].
Map<Object?, Object?> wireMap(Object? value, String type) {
  if (value is Map<Object?, Object?>) return value;
  throw FormatException('Expected a $type map', value);
}

/// [value] as a list, or a [FormatException] naming [type].
List<Object?> wireList(Object? value, String type) {
  if (value is List<Object?>) return value;
  throw FormatException('Expected a $type list', value);
}

/// The string at [key].
String wireString(Map<Object?, Object?> map, String key) => switch (map[key]) {
  final String value => value,
  final other => throw FormatException('Expected a string at "$key"', other),
};

/// The number at [key] as a double.
double wireDouble(Map<Object?, Object?> map, String key) => switch (map[key]) {
  final num value => value.toDouble(),
  final other => throw FormatException('Expected a number at "$key"', other),
};

/// The number at [key] as a double, or null when absent.
double? wireOptionalDouble(Map<Object?, Object?> map, String key) =>
    switch (map[key]) {
      null => null,
      final num value => value.toDouble(),
      final other => throw FormatException(
        'Expected a number at "$key"',
        other,
      ),
    };

/// The whole number at [key], or [fallback] when absent.
///
/// Throws a [FormatException] when absent without a [fallback].
int wireInt(Map<Object?, Object?> map, String key, {int? fallback}) =>
    switch (map[key]) {
      final int value => value,
      final double value when value == value.roundToDouble() => value.toInt(),
      null when fallback != null => fallback,
      final other => throw FormatException(
        'Expected a whole number at "$key"',
        other,
      ),
    };

/// The boolean at [key], or [fallback] when absent.
bool wireBool(
  Map<Object?, Object?> map,
  String key, {
  required bool fallback,
}) => switch (map[key]) {
  final bool value => value,
  null => fallback,
  final other => throw FormatException('Expected a boolean at "$key"', other),
};
