import '../api/api_dtos.dart';

/// Contrato do repositório de humor do dia (por criança).
abstract class MoodRepository {
  Future<DailyMoodDto?> saveToday(String mood);
  Future<DailyMoodDto?> getToday();
}
