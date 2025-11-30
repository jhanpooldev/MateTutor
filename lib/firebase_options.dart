// File: lib/firebase_options.dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Web configuration not found for this target.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'iOS configuration not found for this target.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'macOS configuration not found for this target.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'Windows configuration not found for this target.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'Linux configuration not found for this target.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // --- CONFIGURACIÓN PARA ANDROID (Actualizada con tus datos) ---
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCnL5zGrF3aPVvZIBkzVqSx3cvnKcFI-Ts',
    appId: '1:187216843088:android:01328c74aba9ffbac11c55',
    messagingSenderId: '187216843088',
    projectId: 'matetutor-990bf',
    storageBucket: 'matetutor-990bf.firebasestorage.app',
  );
}