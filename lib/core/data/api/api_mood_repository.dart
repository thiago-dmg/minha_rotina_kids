import 'dart:convert';

import '../../network/api_client.dart' show ApiClient, ApiException;
import '../../network/auth_storage.dart';
import 'api_dtos.dart';
import '../repositories/mood_repository.dart';

class ApiMoodRepository implements MoodRepository {
  final ApiClient _client = ApiClient.instance;

  Future<String?> _childId() => AuthStorage.getSelectedChildId();

  @override
  Future<DailyMoodDto?> saveToday(String moodLabel) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return null;
    final moodIndex = moodLabelToIndex(moodLabel);
    if (moodIndex == null) return null;
    final res = await _client.post(
      '/children/$childId/mood',
      body: CreateDailyMoodRequest(mood: moodIndex).toJson(),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    try {
      final decoded = jsonDecode(res.body);
      final json = _unwrapMood(decoded);
      return json != null ? DailyMoodDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _unwrapMood(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'] ?? decoded['Data'];
      if (data is Map<String, dynamic>) return data;
      return decoded;
    }
    return null;
  }

  @override
  Future<DailyMoodDto?> getToday() async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return null;
    final res = await _client.get('/children/$childId/mood/today');
    if (res.statusCode != 200) return null;
    try {
      final decoded = jsonDecode(res.body);
      final json = _unwrapMood(decoded);
      return json != null ? DailyMoodDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }
}
