/// Contrato do repositório de recompensas.
/// Implementar com chamadas HTTP ao backend C# (ex.: GET /rewards).
abstract class RewardsRepository {
  Future<List<dynamic>> getRewards();
}
