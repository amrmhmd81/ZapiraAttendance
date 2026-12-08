// Generated Firebase configuration for ZapiraAttendance (zapira-attendance-81).
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBjyKx_yDBByFk0yuwBow-lZQ170NMzexM',
    appId: '1:825126313213:web:6b6c936223afd471f63294',
    messagingSenderId: '825126313213',
    projectId: 'zapira-attendance-81',
    authDomain: 'zapira-attendance-81.firebaseapp.com',
    storageBucket: 'zapira-attendance-81.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDGVSB1xT-ml6Kx45Mxw0mHXasP8lFwzTk',
    appId: '1:825126313213:android:fe956817c528492bf63294',
    messagingSenderId: '825126313213',
    projectId: 'zapira-attendance-81',
    storageBucket: 'zapira-attendance-81.firebasestorage.app',
  );
}
