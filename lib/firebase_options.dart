// Firebase configuration for this app.
//
// The web entry points at the demo Firebase project that hosts the live demo.
// The Android, iOS, macOS and Windows apps are not registered in that project
// yet, so their entries are intentionally absent. Register the apps in the
// Firebase console and run `flutterfire configure` to generate them before
// building for those platforms.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are only configured for the web build. '
      'The mobile and desktop apps are not registered in the Firebase project '
      'yet; run flutterfire configure to add them.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB76OLXJTR2pnM1vtA7XGsJtag6m14TAXU',
    appId: '1:323765613929:web:917eb24333a7e1bdf179f8',
    messagingSenderId: '323765613929',
    projectId: 'medical-appointment-demo-19795',
    authDomain: 'medical-appointment-demo-19795.firebaseapp.com',
    storageBucket: 'medical-appointment-demo-19795.firebasestorage.app',
  );
}
