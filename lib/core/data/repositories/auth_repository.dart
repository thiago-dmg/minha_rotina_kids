/// Resultado do cadastro. A API pode retornar mensagem em [message]. [statusCode] ajuda a exibir erro quando o corpo vem em formato inesperado.
class RegisterResult {
  const RegisterResult({required this.success, this.message, this.statusCode});
  final bool success;
  final String? message;
  final int? statusCode;
}

/// Resultado do login. [message] traz o erro retornado pela API. [token] para usar na primeira requisição após login.
class LoginResult {
  const LoginResult({required this.success, this.message, this.token});
  final bool success;
  final String? message;
  final String? token;
}

/// Resultado do "esqueci a senha". [message] traz sucesso ou erro retornado pela API.
class ForgotPasswordResult {
  const ForgotPasswordResult({required this.success, this.message});
  final bool success;
  final String? message;
}

/// Resultado da redefinição de senha (link do e-mail). [message] traz sucesso ou erro.
class ResetPasswordResult {
  const ResetPasswordResult({required this.success, this.message});
  final bool success;
  final String? message;
}

/// Contrato do repositório de autenticação.
/// Implementar com chamadas HTTP ao backend C# (ex.: POST /auth/login).
abstract class AuthRepository {
  Future<LoginResult> login(String email, String password);
  Future<RegisterResult> register(String name, String email, String password);
  Future<ForgotPasswordResult> forgotPassword(String email);
  Future<ResetPasswordResult> resetPassword(String token, String newPassword);
  Future<void> logout();
}
