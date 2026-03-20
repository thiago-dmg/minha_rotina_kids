import 'repositories/auth_repository.dart';

/// Serviço de autenticação mock. Substituir por chamadas ao backend C# (ex.: AuthRepository).
class MockAuthService {
  /// TODO: quando integrar autenticação real, validar contra o backend.
  /// Por enquanto aceita qualquer e-mail e senha (desenvolvimento).
  Future<bool> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  Future<bool> register(String name, String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  Future<ForgotPasswordResult> forgotPassword(String email) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return const ForgotPasswordResult(success: true, message: 'Link enviado.');
  }

  Future<ResetPasswordResult> resetPassword(String token, String newPassword) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return const ResetPasswordResult(success: true, message: 'Senha alterada.');
  }

  void logout() {}
}
