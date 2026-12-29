/// A decoded JSON object.
typedef Json = Map<String, dynamic>;

/// Lemmy sends UTC timestamps. Versions before 0.19 left the zone off, so a
/// bare timestamp is read as UTC and never as local time.
DateTime? parseDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final zoned = RegExp(r'(Z|[+-]\d\d:?\d\d)$').hasMatch(value);
  return DateTime.tryParse(zoned ? value : '${value}Z');
}

/// Host part of a federated id such as https://lemmy.world/u/someone.
String hostOf(String actorId) => Uri.tryParse(actorId)?.host ?? '';

List<T> parseList<T>(Object? value, T Function(Json) fromJson) => [
  for (final item in value as List? ?? const []) fromJson(item as Json),
];
