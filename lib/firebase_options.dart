// ignore_for_file: lines_longer_than_80_chars
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// ⚠️ مهم: تم تحديث القيم بنجاح بناءً على ملف google-services.json الخاص بك
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) throw UnsupportedError('Web not supported');
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('Platform not supported');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD-ZhZyo9d8zYfNSLvZ4Xd3Sg6SFuAIRfU',
    appId: '1:644558513520:android:dfe0d65d9a28a61cf41bb5',
    messagingSenderId: '644558513520',
    projectId: 'center-app-df3fc',
    storageBucket: 'center-app-df3fc.appspot.com',
  );
}
