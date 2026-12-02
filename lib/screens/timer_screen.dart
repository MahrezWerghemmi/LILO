import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/auth_state.dart';

enum TimerMode { focus, pomodoro, stopwatch }

class Scene {
  final String name;
  final String emoji;
  final List<Color> colors;
  const Scene(this.name, this.emoji, this.colors);
}

const scenes = <Scene>[
  Scene('Coffee', '☕', [Color(0xFFFFE4C7), Color(0xFFD9A066)]),
  Scene('Rainy window', '🌧️', [Color(0xFFCFE3F5), Color(0xFF6B8CAE)]),
  Scene('Fireplace', '🔥', [Color(0xFFFFD6A5), Color(0xFFE76F51)]),
  Scene('Matcha', '🍵', [Color(0xFFE3F2D3), Color(0xFF8DB580)]),
  Scene('Sleepy cat', '🐱', [Color(0xFFE9DDF7), Color(0xFFA48BD0)]),
];

class TimerScreen extends ConsumerStatefulWidget {
  const TimerScreen({super.key});

  @override
  ConsumerState<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends ConsumerState<TimerScreen> {
  TimerMode mode = TimerMode.focus;
  Scene scene = scenes.first;

  int focusMinutes = 25;
  static const pomodoroWork = 25;
  static const pomodoroBreak = 5;

  bool running = false;
  bool onBreak = false;
  int phaseElapsed = 0; // seconds in the current phase
  int studied = 0; // seconds of real study in this session
  String? _sessionId;
  DateTime? _phaseStartedAt;
  int _phaseBase = 0;
  int _studiedBase = 0;
  bool _busy = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreTimer());
  }

  int? get target {
    switch (mode) {
      case TimerMode.focus:
        return focusMinutes * 60;
      case TimerMode.pomodoro:
        return (onBreak ? pomodoroBreak : pomodoroWork) * 60;
      case TimerMode.stopwatch:
        return null;
    }
  }

  String get modeName => mode.name; // focus | pomodoro | stopwatch

  Future<void> _start() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final api = ref.read(authStateProvider).api;
      if (!onBreak) {
        if (_sessionId == null) {
          final session = await api.startSession(modeName, note: scene.name);
          _sessionId = session['id'].toString();
        } else {
          await api.resumeSession(_sessionId!);
        }
      }
      _phaseBase = phaseElapsed;
      _studiedBase = studied;
      _phaseStartedAt = DateTime.now();
      setState(() {
        running = true;
        _busy = false;
      });
      await _persistTimer();
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start study session: $error')),
        );
      }
      return;
    }
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  Future<void> _pause() async {
    if (_busy) return;
    _ticker?.cancel();
    _updateElapsed();
    setState(() => _busy = true);
    try {
      if (!onBreak && _sessionId != null) {
        await ref.read(authStateProvider).api.pauseSession(_sessionId!);
      }
      _phaseBase = phaseElapsed;
      _studiedBase = studied;
      _phaseStartedAt = null;
      setState(() {
        running = false;
        _busy = false;
      });
      await _persistTimer();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pause study session: $error')),
      );
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    _updateElapsed();
    final t = target;
    if (t != null && phaseElapsed >= t) {
      unawaited(_completePhase());
    }
  }

  void _updateElapsed() {
    final startedAt = _phaseStartedAt;
    if (startedAt == null) return;
    final elapsed = DateTime.now().difference(startedAt).inSeconds;
    setState(() {
      phaseElapsed = _phaseBase + elapsed;
      studied = _studiedBase + (onBreak ? 0 : elapsed);
    });
    unawaited(_persistTimer());
  }

  Future<void> _completePhase() async {
    if (mode != TimerMode.pomodoro) {
      await _finish();
      return;
    }
    _ticker?.cancel();
    final api = ref.read(authStateProvider).api;
    try {
      if (!onBreak && _sessionId != null) {
        await api.stopSession(_sessionId!);
        _sessionId = null;
      }
      if (onBreak) {
        final session = await api.startSession(modeName, note: scene.name);
        _sessionId = session['id'].toString();
      }
      setState(() {
        onBreak = !onBreak;
        phaseElapsed = 0;
        _phaseBase = 0;
        _studiedBase = studied;
        _phaseStartedAt = DateTime.now();
      });
      await _persistTimer();
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } catch (error) {
      if (!mounted) return;
      setState(() => running = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not continue Pomodoro session: $error')),
      );
    }
  }

  Future<void> _finish() async {
    _ticker?.cancel();
    final api = ref.read(authStateProvider).api;
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_sessionId != null) await api.stopSession(_sessionId!);
      final seconds = studied;
      setState(() {
        running = false;
        onBreak = false;
        phaseElapsed = 0;
        studied = 0;
        _phaseBase = 0;
        _studiedBase = 0;
        _phaseStartedAt = null;
        _sessionId = null;
      });
      await _persistTimer();
      messenger.showSnackBar(
          SnackBar(content: Text('Session saved: ${seconds ~/ 60} min 🎉')));
    } catch (e) {
      messenger.showSnackBar(
          SnackBar(content: Text('Could not finish session: $e')));
    }
  }

  Future<void> _restoreTimer() async {
    final prefs = await SharedPreferences.getInstance();
    final modeIndex = prefs.getInt('study.timer.mode') ?? 0;
    final sceneName = prefs.getString('study.timer.scene');
    final savedAt = prefs.getInt('study.timer.startedAt');
    if (!mounted) return;
    setState(() {
      mode = TimerMode
          .values[modeIndex.clamp(0, TimerMode.values.length - 1).toInt()];
      scene = scenes.firstWhere((item) => item.name == sceneName,
          orElse: () => scenes.first);
      focusMinutes = prefs.getInt('study.timer.focusMinutes') ?? 25;
      onBreak = prefs.getBool('study.timer.onBreak') ?? false;
      phaseElapsed = prefs.getInt('study.timer.phaseElapsed') ?? 0;
      studied = prefs.getInt('study.timer.studied') ?? 0;
      running = prefs.getBool('study.timer.running') ?? false;
      _sessionId = prefs.getString('study.timer.sessionId');
      _phaseBase = phaseElapsed;
      _studiedBase = studied;
      if (running && savedAt != null) {
        _phaseStartedAt = DateTime.fromMillisecondsSinceEpoch(savedAt);
        final elapsed = DateTime.now().difference(_phaseStartedAt!).inSeconds;
        phaseElapsed += elapsed;
        if (!onBreak) studied += elapsed;
        _phaseBase = phaseElapsed;
        _studiedBase = studied;
        _phaseStartedAt = DateTime.now();
      }
    });
    if (running) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }

    // Recover a server-owned active session if local app state was cleared.
    try {
      if (!mounted) return;
      final rows = await ref.read(authStateProvider).api.sessions(take: 100);
      final activeIndex = rows.indexWhere(
        (row) => row['status'] == 'running' || row['status'] == 'paused',
      );
      if (activeIndex < 0 || !mounted) return;
      final active = rows[activeIndex];
      final serverId = active['id'].toString();
      if (_sessionId == serverId) return;
      final serverMode = active['mode'] as String? ?? 'focus';
      final restoredMode = TimerMode.values.firstWhere(
        (value) => value.name == serverMode,
        orElse: () => TimerMode.focus,
      );
      final startedAt =
          DateTime.parse(active['startedAtUtc'] as String).toUtc();
      final pausedSeconds = (active['pausedSeconds'] as num? ?? 0).toInt();
      final pausedAtValue = active['pausedAtUtc'] as String?;
      final pausedSecondsNow = pausedAtValue == null
          ? 0
          : DateTime.now()
              .toUtc()
              .difference(DateTime.parse(pausedAtValue).toUtc())
              .inSeconds;
      final elapsed = (DateTime.now().toUtc().difference(startedAt).inSeconds -
              pausedSeconds -
              pausedSecondsNow)
          .clamp(0, 24 * 60 * 60)
          .toInt();
      _ticker?.cancel();
      setState(() {
        _sessionId = serverId;
        mode = restoredMode;
        onBreak = false;
        phaseElapsed = elapsed;
        studied = elapsed;
        running = active['status'] == 'running';
        _phaseBase = elapsed;
        _studiedBase = elapsed;
        _phaseStartedAt = running ? DateTime.now() : null;
      });
      await _persistTimer();
      if (running) {
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      }
    } catch (_) {
      // The persisted local timestamp remains the recovery source when offline.
    }
  }

  Future<void> _persistTimer() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('study.timer.mode', mode.index);
    await prefs.setString('study.timer.scene', scene.name);
    await prefs.setInt('study.timer.focusMinutes', focusMinutes);
    await prefs.setBool('study.timer.onBreak', onBreak);
    await prefs.setInt('study.timer.phaseElapsed', phaseElapsed);
    await prefs.setInt('study.timer.studied', studied);
    await prefs.setBool('study.timer.running', running);
    if (_sessionId == null) {
      await prefs.remove('study.timer.sessionId');
    } else {
      await prefs.setString('study.timer.sessionId', _sessionId!);
    }
    if (running && _phaseStartedAt != null) {
      await prefs.setInt(
          'study.timer.startedAt', _phaseStartedAt!.millisecondsSinceEpoch);
    } else {
      await prefs.remove('study.timer.startedAt');
    }
  }

  String _clock(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    final h = s ~/ 3600;
    return h > 0
        ? '$h:${((s % 3600) ~/ 60).toString().padLeft(2, '0')}:$sec'
        : '$m:$sec';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = target;
    final shown = t == null ? phaseElapsed : (t - phaseElapsed);
    final progress = t == null ? 0.0 : phaseElapsed / t;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: scene.colors,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SegmentedButton<TimerMode>(
            segments: const [
              ButtonSegment(value: TimerMode.focus, label: Text('Focus')),
              ButtonSegment(value: TimerMode.pomodoro, label: Text('Pomodoro')),
              ButtonSegment(
                  value: TimerMode.stopwatch, label: Text('Stopwatch')),
            ],
            selected: {mode},
            onSelectionChanged: running
                ? null
                : (s) => setState(() {
                      mode = s.first;
                      phaseElapsed = 0;
                      onBreak = false;
                    }),
          ),
          const Spacer(),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 260,
                height: 260,
                child: CircularProgressIndicator(
                  value: t == null ? null : progress,
                  strokeWidth: 10,
                  backgroundColor: Colors.white54,
                  color: Colors.white,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(scene.emoji, style: const TextStyle(fontSize: 64)),
                  Text(_clock(shown),
                      style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  if (mode == TimerMode.pomodoro)
                    Text(onBreak ? 'Break ☕' : 'Work 📖',
                        style: const TextStyle(color: Colors.white)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (mode == TimerMode.focus && !running)
            Slider(
              value: focusMinutes.toDouble(),
              min: 5,
              max: 120,
              divisions: 23,
              label: '$focusMinutes min',
              onChanged: (v) => setState(() => focusMinutes = v.round()),
            ),
          const Spacer(),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final s in scenes)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${s.emoji} ${s.name}'),
                      selected: s == scene,
                      onSelected: (_) => setState(() => scene = s),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : (running ? _pause : _start),
                icon: Icon(running ? Icons.pause : Icons.play_arrow),
                label: Text(running ? 'Pause' : 'Start'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: studied > 0 ? _finish : null,
                icon: const Icon(Icons.stop),
                label: const Text('Finish'),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
