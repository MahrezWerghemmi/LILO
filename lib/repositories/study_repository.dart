import '../core/api_client.dart';
import '../models/study_statistics.dart';

class StudyRepository {
  StudyRepository(this._api);
  final ApiClient _api;

  Future<StudyStatistics> getStatistics() async {
    final stats = await _api.stats();
    return StudyStatistics(
      todayMinutes: stats.todaySeconds ~/ 60,
      weekMinutes: stats.week.fold<int>(0, (sum, value) => sum + value) ~/ 60,
      currentStreak: stats.streak,
    );
  }
}
