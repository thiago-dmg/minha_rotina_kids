import 'dart:convert';

import '../../network/api_client.dart' show ApiClient, ApiException;
import '../../network/auth_storage.dart';
import '../api/api_dtos.dart';
import '../repositories/rewards_repository.dart';

class ApiRewardsRepository implements RewardsRepository {
  final ApiClient _client = ApiClient.instance;

  Future<String?> _childId() => AuthStorage.getSelectedChildId();

  @override
  Future<List<RewardDto>> getRewards() async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return [];
    final res = await _client.get('/children/$childId/rewards');
    if (res.statusCode != 200) return [];
    try {
      final list = jsonDecode(res.body) as List<dynamic>? ?? [];
      return list.map((e) => RewardDto.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<int> getPointsBalance() async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return 0;
    final res = await _client.get('/children/$childId/rewards/points');
    if (res.statusCode != 200) return 0;
    try {
      final json = jsonDecode(res.body);
      if (json is int) return json;
      if (json is Map<String, dynamic>) {
        return (json['available'] ?? json['Available'] ?? json['points'] ?? json['Points'] ?? 0) as int;
      }
    } catch (_) {}
    return 0;
  }

  @override
  Future<RewardDto?> createReward(CreateRewardRequest request) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return null;
    final res = await _client.post('/children/$childId/rewards', body: request.toJson());
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>?;
      return json != null ? RewardDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<RewardDto?> updateReward(String rewardId, CreateRewardRequest request) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return null;
    final res = await _client.put('/children/$childId/rewards/$rewardId', body: request.toJson());
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>?;
      return json != null ? RewardDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteReward(String rewardId) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return;
    final res = await _client.delete('/children/$childId/rewards/$rewardId');
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    throw ApiException(res.statusCode, res.body);
  }

  @override
  Future<void> redeemReward(String rewardId) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return;
    final res = await _client.post('/children/$childId/rewards/$rewardId/redeem');
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    throw ApiException(res.statusCode, res.body);
  }

  static String _dateToApi(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<RewardStatementDto?> getStatement(DateTime startDate, DateTime endDate) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return null;
    final res = await _client.get(
      '/children/$childId/rewards/statement',
      queryParameters: {
        'startDate': _dateToApi(startDate),
        'endDate': _dateToApi(endDate),
      },
    );
    if (res.statusCode != 200) return null;
    try {
      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return null;
      return RewardStatementDto.fromJson(body);
    } catch (_) {
      return null;
    }
  }
}
