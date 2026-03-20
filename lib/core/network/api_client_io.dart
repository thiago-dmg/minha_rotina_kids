import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Cria cliente HTTP que, em debug, aceita certificados HTTPS não confiáveis (ex.: dev/self-signed).
/// Usado quando a API redireciona para HTTPS (ex.: 307 para https://...:7112).
http.Client createHttpClient() {
  if (!kDebugMode) return http.Client();
  final ioClient = HttpClient();
  ioClient.badCertificateCallback = (_, __, ___) => true;
  return IOClient(ioClient);
}
