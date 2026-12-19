import 'dart:convert';

import 'package:http/http.dart' as http;

/// An automatic Arabic translation of the English label text, for reading only.
///
/// The English text is the source of truth and stays on the screen; this is
/// shown underneath it, labelled as a machine translation. The free MyMemory
/// service needs no key and is rate limited, so a translation that does not
/// come back is reported as unavailable instead of being replaced by anything
/// else.
class TranslationService {
  TranslationService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// MyMemory accepts about 500 characters per request.
  static const int maxChunkLength = 450;
  static const Duration _timeout = Duration(seconds: 20);
  static const String sourceName = 'MyMemory (machine translation)';

  /// Translates [text] from English to Arabic, or returns null when the service
  /// could not answer. Long text is split on sentence boundaries.
  Future<String?> toArabic(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    final parts = <String>[];
    for (final piece in chunk(trimmed, maxChunkLength)) {
      final translated = await _translateChunk(piece);
      if (translated == null) return null;
      parts.add(translated);
    }
    return parts.join('\n\n');
  }

  Future<String?> _translateChunk(String piece) async {
    final uri = Uri.https('api.mymemory.translated.net', '/get', {
      'q': piece,
      'langpair': 'en|ar',
    });
    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final status = decoded['responseStatus'];
      if (status is int && status != 200) return null;
      final data = decoded['responseData'];
      if (data is! Map<String, dynamic>) return null;
      final translated = data['translatedText'];
      if (translated is! String) return null;
      final value = translated.trim();
      if (value.isEmpty) return null;
      return value;
    } on Exception {
      return null;
    }
  }

  /// Splits [text] into pieces of at most [size] characters, ending each piece
  /// at a sentence or a line break where it can, so a translation does not cut
  /// a sentence in half.
  static List<String> chunk(String text, int size) {
    final chunks = <String>[];
    var rest = text.trim();
    while (rest.length > size) {
      var cut = rest.lastIndexOf('. ', size);
      if (cut < size ~/ 2) cut = rest.lastIndexOf('\n', size);
      if (cut < size ~/ 2) cut = rest.lastIndexOf(' ', size);
      if (cut < size ~/ 2) cut = size - 1;
      chunks.add(rest.substring(0, cut + 1).trim());
      rest = rest.substring(cut + 1).trim();
    }
    if (rest.isNotEmpty) chunks.add(rest);
    return chunks;
  }
}
