import 'dart:typed_data';

/// Safe snapshots shared by the inspector, its exports and the debug console.
class HttpLogData {
  static String url(Uri uri) => uri
      .replace(userInfo: '', queryParameters: const {}, fragment: '')
      .removeFragment()
      .toString()
      .replaceFirst(RegExp(r'\?$'), '');

  static Map<String, dynamic> headers(Map<String, dynamic> input) => {
    for (final entry in input.entries.take(40))
      entry.key: _headerValue(entry.key.toLowerCase(), entry.value),
  };

  static Object _headerValue(String name, Object? raw) {
    final value = raw is List && raw.isNotEmpty ? raw.first : raw;
    if (value is String && value.length <= 128) {
      if (name == 'content-length') return int.tryParse(value) ?? '[redacted]';
      if (name == 'content-type') {
        final mime = value.split(';').first.trim();
        if (RegExp(
          r'^[a-z0-9.+-]+/[a-z0-9.+-]+$',
          caseSensitive: false,
        ).hasMatch(mime)) {
          return mime;
        }
      }
    }
    return '[redacted]';
  }

  // Keep JSON structure useful without retaining text, files or stream contents.
  static Object? body(Object? data) {
    var remaining = 40;
    Object? preview(Object? value) {
      remaining--;
      if (value is TypedData) return '[binary]';
      if (value is Map) {
        final result = <String, dynamic>{};
        for (final entry in value.entries) {
          if (remaining <= 0) {
            result['...'] = '[truncated]';
            break;
          }
          final key = entry.key;
          if (key is! String || key.length > 80) {
            result['...'] = '[omitted]';
            break;
          }
          result[key] = preview(entry.value);
        }
        return result;
      }
      if (value is List) {
        final result = <Object?>[];
        for (final item in value) {
          if (remaining <= 0) {
            result.add('[truncated]');
            break;
          }
          result.add(preview(item));
        }
        return result;
      }
      return value == null ? null : '[redacted]';
    }

    return preview(data);
  }
}
