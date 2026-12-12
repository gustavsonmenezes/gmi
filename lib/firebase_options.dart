import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions não foi configurado para esta plataforma. '
          'Registre o app no Firebase ou execute flutterfire configure.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions não suporta esta plataforma.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBgLqtdPvTwp_-SeH6tvRrahV4TDElth1o',
    appId: '1:950652052422:web:56755ac5f9c4ae25a248c7',
    messagingSenderId: '950652052422',
    projectId: 'gmi-gestaomunicipal',
    authDomain: 'gmi-gestaomunicipal.firebaseapp.com',
    storageBucket: 'gmi-gestaomunicipal.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCjbiqv7tfdyxsB0YUHLJOyj6DY_w2WpJU',
    appId: '1:950652052422:android:bbfee37231beb21ba248c7',
    messagingSenderId: '950652052422',
    projectId: 'gmi-gestaomunicipal',
    storageBucket: 'gmi-gestaomunicipal.firebasestorage.app',
  );
}
