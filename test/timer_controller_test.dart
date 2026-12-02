import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lilo_clone/controllers/timer_controller.dart';

void main() {
  test('running timer restores elapsed time from its saved start timestamp',
      () async {
    final startedAt = DateTime.now().subtract(const Duration(seconds: 30));
    SharedPreferences.setMockInitialValues({
      'timer.mode': TimerMode.focus.index,
      'timer.remainingSeconds': 300,
      'timer.isRunning': true,
      'timer.startedAtMs': startedAt.millisecondsSinceEpoch,
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final subscription = container.listen(timerControllerProvider, (_, __) {});
    addTearDown(subscription.close);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final state = container.read(timerControllerProvider);
    expect(state.isRunning, isTrue);
    expect(state.remainingSeconds, inInclusiveRange(268, 270));
  });
}
