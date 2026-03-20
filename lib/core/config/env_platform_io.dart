import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';

/// Em Android emulador, 10.0.2.2 = localhost do PC. Em celular físico, não.
/// Só trocamos localhost por 10.0.2.2 quando [isAndroidEmulator] é true (ou null = compat).
bool? _isAndroidEmulator;

/// Chamar no main() antes de runApp para que celular físico use a URL correta.
Future<void> initApiBaseUrlForDevice() async {
  if (!Platform.isAndroid) return;
  try {
    final android = await DeviceInfoPlugin().androidInfo;
    _isAndroidEmulator = !android.isPhysicalDevice;
  } catch (_) {
    _isAndroidEmulator = null;
  }
}

/// No Android emulador: localhost vira 10.0.2.2. No celular físico ou se não souber: mantém a URL
/// (no celular use --dart-define=API_BASE_URL=http://IP_DO_SEU_PC:5170/api/v1).
String resolveApiBaseUrl(String url) {
  if (Platform.isAndroid && url.contains('localhost') && _isAndroidEmulator == true) {
    return url.replaceFirst('localhost', '10.0.2.2');
  }
  return url;
}
