import '../api/api_dtos.dart';

/// Contrato do repositório de recompensas (por child).
abstract class RewardsRepository {
  Future<List<RewardDto>> getRewards();
  Future<int> getPointsBalance();
  Future<RewardDto?> createReward(CreateRewardRequest request);
  Future<RewardDto?> updateReward(String rewardId, CreateRewardRequest request);
  Future<void> deleteReward(String rewardId);
  Future<void> redeemReward(String rewardId);
  /// Extrato do período: tarefas concluídas, recompensas resgatadas, pontos ganhos/gastos, saldo.
  Future<RewardStatementDto?> getStatement(DateTime startDate, DateTime endDate);
}
