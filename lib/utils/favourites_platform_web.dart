import 'dart:html' as html;

/// The saved list on the web build lives in the browser's local storage.
Future<String?> readValue(String key) async => html.window.localStorage[key];

Future<void> writeValue(String key, String value) async {
  html.window.localStorage[key] = value;
}
