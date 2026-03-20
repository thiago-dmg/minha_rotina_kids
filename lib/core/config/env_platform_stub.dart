/// Retorna a URL da API sem alteração (web ou quando dart:io não está disponível).
String resolveApiBaseUrl(String url) => url;

/// No stub (web) não há dispositivo; não faz nada.
Future<void> initApiBaseUrlForDevice() async {}
