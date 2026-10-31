import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Base URL of our own backend (the BFF), not of the PokeAPI.
///
/// Can be overridden at build time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
class AppConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://localhost:3000';
    // The Android emulator reaches the host machine through 10.0.2.2.
    if (Platform.isAndroid) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }
}
