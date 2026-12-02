import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TimerMode { focus, shortBreak }

class TimerState {
  const TimerState({
    required this.remainingSeconds,
    required this.mode,
    this.isRunning = false,
  });

  final int remainingSeconds;
  final TimerMode mode;
  final bool isRunning;

  String get formattedTime {
    final minutes = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

final timerControllerProvider =
    NotifierProvider<TimerController, TimerState>(TimerController.new);

/// Keeps timer truth in persisted timestamps; the periodic timer only refreshes
/// the display. A suspended process therefore cannot silently lose elapsed time.
class TimerController extends Notifier<TimerState> {
  static const _modeKey = 'timer.mode';
  static const _remainingKey = 'timer.remainingSeconds';
  static const _runningKey = 'timer.isRunning';
  static const _startedAtKey = 'timer.startedAtMs';

  Timer? _ticker;
  DateTime? _startedAt;
  int _remainingAtStart = 25 * 60;

  @override
  TimerState build() {
    ref.onDispose(() => _ticker?.cancel());
    unawaited(_restore());
    return const TimerState(remainingSeconds: 25 * 60, mode: TimerMode.focus);
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final modeIndex = prefs.getInt(_modeKey) ?? TimerMode.focus.index;
    final mode = TimerMode
        .values[modeIndex.clamp(0, TimerMode.values.length - 1).toInt()];
    final savedRemaining = prefs.getInt(_remainingKey) ?? _durationFor(mode);
    final wasRunning = prefs.getBool(_runningKey) ?? false;
    final startedAtMs = prefs.getInt(_startedAtKey);

    var remaining = savedRemaining;
    if (wasRunning && startedAtMs != null) {
      _remainingAtStart = savedRemaining;
      _startedAt = DateTime.fromMillisecondsSinceEpoch(startedAtMs);
      remaining = _remainingNow;
    }

    state = TimerState(
      remainingSeconds: remaining,
      mode: mode,
      isRunning: wasRunning && remaining > 0,
    );
    if (wasRunning && remaining > 0) {
      _startTicker();
    } else {
      _startedAt = null;
      await _persist(isRunning: false, remainingSeconds: remaining, mode: mode);
    }
  }

  int get _remainingNow {
    final startedAt = _startedAt;
    if (startedAt == null) return _remainingAtStart;
    final elapsed = DateTime.now().difference(startedAt).inSeconds;
    return (_remainingAtStart - elapsed).clamp(0, _remainingAtStart).toInt();
  }

  void toggle() {
    if (state.isRunning) {
      final remaining = _remainingNow;
      _ticker?.cancel();
      _startedAt = null;
      state = TimerState(remainingSeconds: remaining, mode: state.mode);
      unawaited(_persist(
        isRunning: false,
        remainingSeconds: remaining,
        mode: state.mode,
      ));
      return;
    }
    if (state.remainingSeconds <= 0) return;
    _remainingAtStart = state.remainingSeconds;
    _startedAt = DateTime.now();
    state = TimerState(
      remainingSeconds: state.remainingSeconds,
      mode: state.mode,
      isRunning: true,
    );
    _startTicker();
    unawaited(_persist(
      isRunning: true,
      remainingSeconds: _remainingAtStart,
      mode: state.mode,
      startedAt: _startedAt,
    ));
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = _remainingNow;
      state = TimerState(
        remainingSeconds: remaining,
        mode: state.mode,
        isRunning: remaining > 0,
      );
      if (remaining == 0) {
        _ticker?.cancel();
        _startedAt = null;
        unawaited(_persist(
          isRunning: false,
          remainingSeconds: 0,
          mode: state.mode,
        ));
      }
    });
  }

  void reset() {
    _ticker?.cancel();
    _startedAt = null;
    final remaining = _durationFor(state.mode);
    _remainingAtStart = remaining;
    state = TimerState(remainingSeconds: remaining, mode: state.mode);
    unawaited(_persist(
      isRunning: false,
      remainingSeconds: remaining,
      mode: state.mode,
    ));
  }

  void selectMode(TimerMode mode) {
    _ticker?.cancel();
    _startedAt = null;
    final remaining = _durationFor(mode);
    _remainingAtStart = remaining;
    state = TimerState(remainingSeconds: remaining, mode: mode);
    unawaited(_persist(
      isRunning: false,
      remainingSeconds: remaining,
      mode: mode,
    ));
  }

  int _durationFor(TimerMode mode) =>
      mode == TimerMode.focus ? 25 * 60 : 5 * 60;

  Future<void> _persist({
    required bool isRunning,
    required int remainingSeconds,
    required TimerMode mode,
    DateTime? startedAt,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_modeKey, mode.index);
    await prefs.setInt(_remainingKey, remainingSeconds);
    await prefs.setBool(_runningKey, isRunning);
    if (startedAt == null) {
      await prefs.remove(_startedAtKey);
    } else {
      await prefs.setInt(_startedAtKey, startedAt.millisecondsSinceEpoch);
    }
  }
}
