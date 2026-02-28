/// Contrato do repositório de autenticação.
/// Implementar com chamadas HTTP ao backend C# (ex.: POST /auth/login).
abstract class AuthRepository {
  Future<bool> login(String email, String password);
  Future<bool> register(String name, String email, String password);
  Future<void> forgotPassword(String email);
  void logout();
}
