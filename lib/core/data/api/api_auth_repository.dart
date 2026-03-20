import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../network/api_client.dart';
import '../../network/auth_storage.dart';
import '../../state/current_child.dart';
import '../api/api_dtos.dart';
import '../repositories/auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  final ApiClient _client = ApiClient.instance;

  @override
  Future<LoginResult> login(String email, String password) async {
    final res = await _client.post(
      '/auth/login',
      body: LoginRequest(email: email.trim(), password: password).toJson(),
      withAuth: false,
    );
    if (res.statusCode != 200) {
      return LoginResult(success: false, message: _extractMessageFromBody(res.body));
    }
    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>?;
      final loginRes = LoginResponse.fromJson(json ?? {});
      if (loginRes.token != null && loginRes.token!.isNotEmpty) {
        await AuthStorage.clearAll();
        clearCurrentChild();
        await AuthStorage.setToken(loginRes.token);
        return LoginResult(success: true, token: loginRes.token);
      }
      final msg = _extractMessageFromBody(res.body);
      return LoginResult(success: false, message: msg ?? 'Resposta da API sem token de acesso.');
    } catch (_) {
      return LoginResult(success: false, message: _extractMessageFromBody(res.body));
    }
  }

  @override
  Future<RegisterResult> register(String name, String email, String password) async {
    final res = await _client.post(
      '/parents',
      body: CreateParentRequest(name: name, email: email, password: password).toJson(),
      withAuth: false,
    );
    final ok = res.statusCode >= 200 && res.statusCode < 300;
    String? message = _extractMessageFromBody(res.body);
    return RegisterResult(success: ok, message: message, statusCode: res.statusCode);
  }

  /// Extrai mensagem do corpo da API (sucesso ou erro). Vários formatos: errors[], message, title, detail.
  static String? _extractMessageFromBody(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final json = jsonDecode(body) as Map<String, dynamic>?;
      if (json == null) return null;
      // errors: ["texto"] (array de strings)
      final errors = json['errors'] ?? json['Errors'];
      if (errors is List && errors.isNotEmpty) {
        final first = errors.first;
        if (first is String) return first;
        if (first is Map && first['message'] != null) return first['message'].toString();
      }
      // message, title, detail
      final msg = json['message'] ?? json['Message'] ?? json['title'] ?? json['Title'] ?? json['detail'];
      if (msg is String && msg.isNotEmpty) return msg;
      // fallback: corpo resumido para debug
      final trimmed = body.trim();
      if (trimmed.length > 300) return trimmed.substring(0, 300) + '…';
      return trimmed;
    } catch (_) {
      final trimmed = body.trim();
      return trimmed.isEmpty ? null : (trimmed.length > 200 ? trimmed.substring(0, 200) + '…' : trimmed);
    }
  }

  @override
  Future<ForgotPasswordResult> forgotPassword(String email) async {
    final res = await _client.post(
      '/auth/forgot-password',
      body: {'email': email.trim()},
      withAuth: false,
    );
    final ok = res.statusCode >= 200 && res.statusCode < 300;
    final message = _extractMessageFromBody(res.body);
    return ForgotPasswordResult(
      success: ok,
      message: message ?? (ok ? 'Se o e-mail estiver cadastrado, você receberá o link de redefinição.' : 'Não foi possível enviar o link. Tente novamente.'),
    );
  }

  @override
  Future<ResetPasswordResult> resetPassword(String token, String newPassword) async {
    final res = await _client.post(
      '/auth/reset-password',
      body: {'token': token, 'newPassword': newPassword},
      withAuth: false,
    );
    final ok = res.statusCode >= 200 && res.statusCode < 300;
    final message = _extractMessageFromBody(res.body);
    return ResetPasswordResult(
      success: ok,
      message: message ?? (ok ? 'Senha alterada. Faça login.' : 'Link inválido ou expirado. Solicite um novo.'),
    );
  }

  @override
  Future<void> logout() async {
    if (kDebugMode) debugPrint('[Auth] logout: clearing all user data + notifier');
    ApiClient.resetEffectiveBaseUrl();
    await AuthStorage.clearAll();
    clearCurrentChild();
  }
}
