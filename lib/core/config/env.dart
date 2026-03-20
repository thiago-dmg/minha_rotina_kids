/// Configuração da API. Base inclui /api/v1 (ex.: /parents, /auth/login ficam sob essa base).
///
/// - Produção (padrão): https://api.minharotinakids.com.br/api/v1
/// - Desenvolvimento local: flutter run --dart-define=API_BASE_URL=http://localhost:5170/api/v1
/// - Emulador Android com API local: localhost vira 10.0.2.2 automaticamente (ou API_BASE_URL=http://10.0.2.2:5170/api/v1)
/// - Celular físico apontando para PC: --dart-define=API_BASE_URL=http://192.168.x.x:5170/api/v1
class Env {
  Env._();

  /// URL base completa da API (inclui /api/v1). Produção por padrão; override com API_BASE_URL para dev local.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.minharotinakids.com.br/api/v1',
  );

  /// true = usa repositórios da API; false = usa mocks (desenvolvimento offline).
  static const bool useApi = bool.fromEnvironment('USE_API', defaultValue: true);
}
