// Firebase configuration for this app.
//
// No Firebase key is committed to this repository. The web configuration is
// supplied at build time, for example:
//
//   flutter build web --release \
//     --dart-define=FIREBASE_API_KEY=... \
//     --dart-define=FIREBASE_APP_ID=... \
//     --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
//     --dart-define=FIREBASE_PROJECT_ID=... \
//     --dart-define=FIREBASE_AUTH_DOMAIN=... \
//     --dart-define=FIREBASE_STORAGE_BUCKET=...
//
// The Android, iOS, macOS and Windows apps are not configured here. Register
// the app in the Firebase project and run `flutterfire configure` to generate
// their options.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String _messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _authDomain =
      String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const String _storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static FirebaseOptions get currentPlatform {
    if (!kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions are only configured for the web build. '
        'Run flutterfire configure to add the mobile and desktop apps.',
      );
    }
    if (_apiKey.isEmpty || _appId.isEmpty || _projectId.isEmpty) {
      throw StateError(
        'Firebase web configuration is missing. Build with '
        '--dart-define=FIREBASE_API_KEY, FIREBASE_APP_ID, '
        'FIREBASE_MESSAGING_SENDER_ID, FIREBASE_PROJECT_ID, '
        'FIREBASE_AUTH_DOMAIN and FIREBASE_STORAGE_BUCKET.',
      );
    }
    return web;
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: _apiKey,
    appId: _appId,
    messagingSenderId: _messagingSenderId,
    projectId: _projectId,
    authDomain: _authDomain,
    storageBucket: _storageBucket,
  );
}
