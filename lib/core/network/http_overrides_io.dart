import 'dart:io';

/// Em debug, permite HTTPS com certificado não confiável (ex.: dev/emulador).
/// Necessário para Image.network carregar avatar de URLs como https://10.0.2.2:7112.
void initHttpOverrides() {
  HttpOverrides.global = _InsecureHttpOverrides();
}

class _InsecureHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (_, __, ___) => true;
  }
}
