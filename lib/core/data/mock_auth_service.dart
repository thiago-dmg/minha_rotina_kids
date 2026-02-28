/// Serviço de autenticação mock. Substituir por chamadas ao backend C# (ex.: AuthRepository).
class MockAuthService {
  Future<bool> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  Future<bool> register(String name, String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return true;
  }

  Future<void> forgotPassword(String email) async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  void logout() {}
}
