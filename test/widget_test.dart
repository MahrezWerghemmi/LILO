import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lilo_clone/app.dart';
import 'package:lilo_clone/controllers/study_controller.dart';
import 'package:lilo_clone/core/auth_state.dart';
import 'package:lilo_clone/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dashboard renders study progress from the statistics provider',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => AuthState(initialToken: 'test-token', loading: false),
          ),
          studyStatisticsProvider.overrideWith(
            (ref) async => Stats(
              streak: 2,
              totalSeconds: 3600,
              longestSeconds: 1800,
              todaySeconds: 900,
              week: [0, 300, 600, 0, 0, 0, 900],
            ),
          ),
        ],
        child: const LiloApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('2 day streak'), findsOneWidget);
    expect(find.text('15m'), findsOneWidget);
  });
}
