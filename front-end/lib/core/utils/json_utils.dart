/// Normalizes an API JSON map before passing it to a freezed fromJson:
/// 1. Converts snake_case keys to camelCase
/// 2. Converts integer IDs to strings
/// 3. Replaces null required-String values with ''
/// 4. Replaces null required-DateTime values with current timestamp ISO string
Map<String, dynamic> normalizeJson(dynamic raw) {
  final source = Map<String, dynamic>.from(raw as Map);
  final result = <String, dynamic>{};

  for (final entry in source.entries) {
    final camel = _snakeToCamel(entry.key);
    dynamic value = entry.value;

    // int → String for id fields
    if (value is int && (camel == 'id' || camel.endsWith('Id'))) {
      value = value.toString();
    }

    // null → '' for required String fields
    if (value == null && _requiredStringFields.contains(camel)) {
      value = '';
    }

    // null → current ISO timestamp for required DateTime fields
    if (value == null && _requiredDateTimeFields.contains(camel)) {
      value = DateTime.now().toIso8601String();
    }

    result[camel] = value;
    // Keep original snake_case key for models that already use @JsonKey
    if (camel != entry.key) result[entry.key] = entry.value;
  }

  return result;
}

// Required String fields across the app models that may arrive null
const _requiredStringFields = {
  'vehiclePlate',
  'type',
  'severity',
  'status',
  'title',
  'message',
  'name',
  'riskLevel',
  'plate',
  'brand',
  'model',
  'color',
  'eventType',
};

// Required DateTime fields that may arrive null
const _requiredDateTimeFields = {
  'detectedAt',
  'createdAt',
  'occurredAt',
};

String _snakeToCamel(String key) {
  if (!key.contains('_')) return key;
  final parts = key.split('_');
  return parts[0] +
      parts
          .skip(1)
          .map((p) => p.isEmpty ? '' : p[0].toUpperCase() + p.substring(1))
          .join();
}
