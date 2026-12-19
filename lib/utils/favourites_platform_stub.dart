/// Platforms with no local storage keep the list for as long as the app runs.
library;

String? _memory;

Future<String?> readValue(String key) async => _memory;

Future<void> writeValue(String key, String value) async {
  _memory = value;
}
