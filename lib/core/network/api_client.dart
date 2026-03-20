import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../config/env_platform_io.dart' if (dart.library.html) '../config/env_platform_stub.dart' as env_platform;
import '../state/current_child.dart';
import 'auth_storage.dart';
import 'api_client_io.dart' if (dart.library.html) 'api_client_stub.dart' as http_client_impl;

/// Cliente centralizado: todas as requisições passam por aqui.
/// Base URL = Env.apiBaseUrl (produção por padrão). Em dev local: --dart-define=API_BASE_URL=...
/// Adiciona Authorization: Bearer {token} quando [AuthStorage.getToken] retorna valor.
/// Em debug, aceita HTTPS com certificado não confiável (ex.: redirect 307 para HTTPS em dev).
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static final http.Client _httpClient = http_client_impl.createHttpClient();

  String get baseUrl => env_platform.resolveApiBaseUrl(Env.apiBaseUrl);

  /// URL efetiva após redirect (ex.: login 307 -> 7112); usada em todas as requisições até reset.
  static String? _effectiveBaseUrl;

  /// Reseta a base efetiva (chamar no logout e antes do login) para voltar a usar [baseUrl].
  static void resetEffectiveBaseUrl() {
    _effectiveBaseUrl = null;
  }

  String get _base => _effectiveBaseUrl ?? baseUrl;

  Future<Map<String, String>> _headers({bool withAuth = true, String? tokenOverride}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withAuth) {
      final token = tokenOverride ?? await AuthStorage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      } else {
        debugPrint('[API] requisição com withAuth=true mas token vazio');
      }
    }
    return headers;
  }

  /// Só Authorization e Accept (para multipart não enviar Content-Type).
  Future<Map<String, String>> _authOnlyHeaders() async {
    final headers = <String, String>{'Accept': 'application/json'};
    final token = await AuthStorage.getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    } else {
      debugPrint('[API] multipart sem token (withAuth)');
    }
    return headers;
  }

  static const Duration _timeout = Duration(seconds: 40);

  void _logRequest(String method, String url, String? body) {
    debugPrint('[API] $method $url');
    if (body != null && body.length < 500) debugPrint('[API] body: $body');
  }

  /// Em 401 (não autorizado), limpa token e child para forçar novo login.
  /// Não limpa se o token foi definido há menos de 3s (evita limpar logo após login).
  Future<void> _on401() async {
    if (AuthStorage.wasTokenSetRecently()) {
      debugPrint('[API] 401 ignorado: token definido há pouco (login recente)');
      return;
    }
    await AuthStorage.clearAll();
    clearCurrentChild();
    debugPrint('[API] 401: token e cache limpos');
  }

  void _logResponse(http.Response res) {
    debugPrint('[API] <- ${res.statusCode} ${res.reasonPhrase}');
    if (res.statusCode >= 400 || res.statusCode == 307 || res.statusCode == 308) {
      final body = res.body.length > 300 ? '${res.body.substring(0, 300)}...' : res.body;
      debugPrint('[API] body: $body');
      if (res.headers.containsKey('location')) {
        debugPrint('[API] location: ${res.headers['location']}');
      }
    }
  }

  /// Resolve URL do avatar: relativas viram absolutas; em device físico 10.0.2.2 é trocado pelo host da API.
  static String resolveImageUrl(String url) {
    if (url.isEmpty) return url;
    if (url.startsWith('http://') || url.startsWith('https://')) {
      var resolved = env_platform.resolveApiBaseUrl(url);
      final apiHost = Uri.parse(Env.apiBaseUrl).host;
      if (apiHost != '10.0.2.2' && apiHost != 'localhost') {
        if (resolved.contains('10.0.2.2')) resolved = resolved.replaceFirst('10.0.2.2', apiHost);
        if (resolved.contains('localhost')) resolved = resolved.replaceFirst('localhost', apiHost);
      }
      return resolved;
    }
    final base = env_platform.resolveApiBaseUrl(Env.apiBaseUrl);
    final origin = Uri.parse(base).origin;
    return url.startsWith('/') ? '$origin$url' : '$origin/$url';
  }

  /// Baixa imagem de uma URL (absoluta ou relativa). Envia Authorization se houver token.
  static Future<Uint8List?> getImageBytes(String url) async {
    final resolved = resolveImageUrl(url);
    if (resolved.isEmpty) return null;
    final uri = Uri.parse(resolved);
    final headers = <String, String>{};
    final token = await AuthStorage.getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    try {
      final res = await _httpClient
          .get(uri, headers: headers.isEmpty ? null : headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) return res.bodyBytes;
    } catch (_) {}
    return null;
  }

  Future<http.Response> get(
    String path, {
    Map<String, String>? queryParameters,
    bool withAuth = true,
    String? tokenOverride,
  }) async {
    var uri = Uri.parse('$_base$path');
    if (queryParameters != null && queryParameters.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParameters);
    }
    var headers = await _headers(withAuth: withAuth, tokenOverride: tokenOverride);
    var res = await _httpClient.get(uri, headers: headers).timeout(_timeout);
    _logResponse(res);
    if ((res.statusCode == 307 || res.statusCode == 308) && res.headers.containsKey('location')) {
      final location = res.headers['location']!;
      var redirectUri = location.startsWith('http') ? Uri.parse(location) : uri.resolve(location);
      if (redirectUri != uri) {
        debugPrint('[API] GET redirect -> $redirectUri');
        headers = await _headers(withAuth: withAuth, tokenOverride: tokenOverride);
        res = await _httpClient.get(redirectUri, headers: headers).timeout(_timeout);
        _logResponse(res);
        if (res.statusCode >= 200 && res.statusCode < 300) {
          _effectiveBaseUrl = '${redirectUri.origin}/api/v1';
          debugPrint('[API] Base efetiva definida: $_effectiveBaseUrl');
        }
      }
    }
    if (res.statusCode == 401 && withAuth && headers.containsKey('Authorization')) await _on401();
    return res;
  }

  Future<http.Response> post(
    String path, {
    Object? body,
    bool withAuth = true,
  }) async {
    var uri = Uri.parse('$_base$path');
    final bodyEncoded = body != null ? jsonEncode(body) : null;
    _logRequest('POST', uri.toString(), bodyEncoded);
    var headers = await _headers(withAuth: withAuth);
    var res = await _httpClient
        .post(
          uri,
          headers: headers,
          body: bodyEncoded,
        )
        .timeout(_timeout);
    _logResponse(res);
    if ((res.statusCode == 307 || res.statusCode == 308) && res.headers.containsKey('location')) {
      final location = res.headers['location']!;
      var redirectUri = location.startsWith('http') ? Uri.parse(location) : uri.resolve(location);
      final baseUri = Uri.parse(baseUrl);
      if (redirectUri.host == 'localhost' && baseUri.host != 'localhost') {
        redirectUri = redirectUri.replace(host: baseUri.host, port: baseUri.port);
        debugPrint('[API] Redirect apontava para localhost; usando host da base: $redirectUri');
      }
      if (redirectUri != uri) {
        debugPrint('[API] Seguindo redirect $location -> $redirectUri');
        headers = await _headers(withAuth: withAuth);
        res = await _httpClient
            .post(
              redirectUri,
              headers: headers,
              body: bodyEncoded,
            )
            .timeout(_timeout);
        _logResponse(res);
        if (res.statusCode >= 200 && res.statusCode < 300) {
          _effectiveBaseUrl = '${redirectUri.origin}/api/v1';
          debugPrint('[API] Base efetiva definida: $_effectiveBaseUrl');
        }
      }
    }
    if (res.statusCode == 401 && withAuth && headers.containsKey('Authorization')) await _on401();
    return res;
  }

  Future<http.Response> put(
    String path, {
    Object? body,
    bool withAuth = true,
  }) async {
    final uri = Uri.parse('$_base$path');
    final headers = await _headers(withAuth: withAuth);
    final res = await _httpClient
        .put(
          uri,
          headers: headers,
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(_timeout);
    if (res.statusCode == 401 && withAuth && headers.containsKey('Authorization')) await _on401();
    return res;
  }

  Future<http.Response> delete(
    String path, {
    bool withAuth = true,
  }) async {
    final uri = Uri.parse('$_base$path');
    final headers = await _headers(withAuth: withAuth);
    final res = await _httpClient.delete(uri, headers: headers).timeout(_timeout);
    if (res.statusCode == 401 && withAuth && headers.containsKey('Authorization')) await _on401();
    return res;
  }

  /// POST multipart/form-data (Name, BirthDate, avatar opcional). Usado para criar child com foto.
  /// Segue redirect 307/308 (ex.: para HTTPS na porta 7112).
  Future<http.Response> postMultipart(
    String path, {
    required String name,
    required String birthDate,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    var uri = Uri.parse('$_base$path');
    var res = await _sendMultipartOnce(uri, 'POST', name, birthDate, imageBytes, imageFilename);
    if ((res.statusCode == 307 || res.statusCode == 308) && res.headers.containsKey('location')) {
      final location = res.headers['location']!;
      var redirectUri = location.startsWith('http') ? Uri.parse(location) : uri.resolve(location);
      final baseUri = Uri.parse(_base);
      if (redirectUri.host == 'localhost' && baseUri.host != 'localhost') {
        redirectUri = redirectUri.replace(host: baseUri.host, port: redirectUri.port);
      }
      if (redirectUri != uri) {
        debugPrint('[API] Multipart redirect -> $redirectUri');
        res = await _sendMultipartOnce(redirectUri, 'POST', name, birthDate, imageBytes, imageFilename);
        if (res.statusCode >= 200 && res.statusCode < 300) {
          _effectiveBaseUrl = '${redirectUri.origin}/api/v1';
        }
      }
    }
    return res;
  }

  /// PUT multipart para atualizar child (nome, data, avatar opcional).
  Future<http.Response> putMultipart(
    String path, {
    required String name,
    required String birthDate,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final uri = Uri.parse('$_base$path');
    return _sendMultipartOnce(uri, 'PUT', name, birthDate, imageBytes, imageFilename);
  }

  Future<http.Response> _sendMultipartOnce(
    Uri uri,
    String method,
    String name,
    String birthDate,
    List<int>? imageBytes,
    String? imageFilename,
  ) async {
    final request = http.MultipartRequest(method, uri);
    request.fields['Name'] = name;
    request.fields['BirthDate'] = birthDate;
    if (imageBytes != null && imageBytes.isNotEmpty && imageFilename != null && imageFilename.isNotEmpty) {
      request.files.add(http.MultipartFile.fromBytes(
        'avatar',
        imageBytes,
        filename: imageFilename,
      ));
    }
    final authHeaders = await _authOnlyHeaders();
    request.headers.addAll(authHeaders);
    debugPrint('[API] $method (multipart) $uri Name=$name BirthDate=$birthDate');
    final streamed = await _httpClient.send(request).timeout(_timeout);
    final res = await http.Response.fromStream(streamed);
    _logResponse(res);
    if (res.statusCode == 401 && authHeaders.containsKey('Authorization')) await _on401();
    return res;
  }

  /// Lança [ApiException] se response não for 2xx.
  void throwIfNotOk(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    String message = response.body;
    try {
      final map = jsonDecode(response.body) as Map<String, dynamic>?;
      message = map?['message'] as String? ?? map?['title'] as String? ?? response.body;
    } catch (_) {}
    throw ApiException(response.statusCode, message);
  }
}

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);
  final int statusCode;
  final String message;
  @override
  String toString() => 'ApiException($statusCode): $message';
}
