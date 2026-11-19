import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

void main() => runApp(const LiloApp());

const ink = Color(0xFF24352D);
const moss = Color(0xFF557B5B);
const cream = Color(0xFFF6F5EF);
const paleGreen = Color(0xFFE8EEE4);

class LiloApp extends StatelessWidget {
  const LiloApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Lilo Study Timer',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: cream,
          colorScheme: ColorScheme.fromSeed(seedColor: moss, surface: cream),
          fontFamily: 'Roboto',
        ),
        home: const LiloHome(),
      );
}

class LiloHome extends StatefulWidget {
  const LiloHome({super.key});

  @override
  State<LiloHome> createState() => _LiloHomeState();
}

class _LiloHomeState extends State<LiloHome> {
  int _tab = 0;
  int _seconds = 25 * 60;
  bool _running = false;
  Timer? _ticker;
  String _mode = 'Focus';

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _ticker?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds <= 1) {
        timer.cancel();
        setState(() {
          _seconds = 0;
          _running = false;
        });
      } else {
        setState(() => _seconds--);
      }
    });
  }

  void _resetTimer() {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _seconds = _mode == 'Focus' ? 25 * 60 : 5 * 60;
    });
  }

  void _selectMode(String mode) {
    _ticker?.cancel();
    setState(() {
      _mode = mode;
      _running = false;
      _seconds = mode == 'Focus' ? 25 * 60 : 5 * 60;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _timerPage(),
      _simplePage(Icons.bar_chart_rounded, 'Your progress', 'Small steps add up. Keep showing up for yourself.'),
      _simplePage(Icons.groups_rounded, 'Study together', 'Find a quiet room and work alongside friends.'),
      _simplePage(Icons.flag_rounded, 'Challenges', 'Set a goal with friends and cheer each other on.'),
    ];
    return Scaffold(
      body: SafeArea(child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        height: 72,
        selectedIndex: _tab,
        backgroundColor: Colors.white,
        indicatorColor: paleGreen,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'Timer'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Stats'),
          NavigationDestination(icon: Icon(Icons.weekend_outlined), selectedIcon: Icon(Icons.weekend), label: 'Rooms'),
          NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Challenges'),
        ],
      ),
    );
  }

  Widget _timerPage() {
    final minutes = (_seconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
    final progress = _mode == 'Focus' ? 1 - _seconds / (25 * 60) : 1 - _seconds / (5 * 60);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
          sliver: SliverList.list(children: [
            Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(15)),
                child: const Icon(Icons.spa_rounded, color: moss, size: 25),
              ),
              const SizedBox(width: 11),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Lilo', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: ink, letterSpacing: -.5)),
                Text('A little focus goes a long way', style: TextStyle(fontSize: 11, color: Color(0xFF788078))),
              ]),
              const Spacer(),
              _streakPill(),
              const SizedBox(width: 8),
              IconButton(onPressed: () {}, icon: const Icon(Icons.account_circle_outlined, color: ink, size: 27)),
            ]),
            const SizedBox(height: 28),
            const Text('Good morning, Alex ☀️', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink, letterSpacing: -.8)),
            const SizedBox(height: 5),
            const Text('Ready to make today count?', style: TextStyle(fontSize: 14, color: Color(0xFF737C74))),
            const SizedBox(height: 22),
            _todayCard(),
            const SizedBox(height: 23),
            Center(child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFEAECE5), borderRadius: BorderRadius.circular(30)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _modeChip('Focus'), _modeChip('Break'),
              ]),
            )),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 21, 18, 22),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: [
                BoxShadow(color: ink.withValues(alpha: .045), blurRadius: 22, offset: const Offset(0, 8)),
              ]),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.local_cafe_rounded, color: Color(0xFFA9774B), size: 17),
                  const SizedBox(width: 6),
                  Text(_running ? 'You’re in the zone' : 'Make this time yours', style: const TextStyle(fontSize: 13, color: Color(0xFF6E786F), fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 8),
                SizedBox(
                  width: 208, height: 208,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 8,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFEAEFE7),
                      valueColor: const AlwaysStoppedAnimation(moss),
                    )),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$minutes:$seconds', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700, color: ink, letterSpacing: -2, fontFeatures: [FontFeature.tabularFigures()])),
                      Text(_running ? 'STAY FOCUSED' : 'MINUTES OF FOCUS', style: const TextStyle(fontSize: 10, letterSpacing: 1.5, color: Color(0xFF879087), fontWeight: FontWeight.w700)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 19),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  IconButton(onPressed: _resetTimer, icon: const Icon(Icons.replay_rounded, color: Color(0xFF788078))),
                  const SizedBox(width: 12),
                  SizedBox(height: 54, width: 176, child: FilledButton.icon(
                    onPressed: _toggleTimer,
                    icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 24),
                    label: Text(_running ? 'Pause session' : 'Start focusing', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    style: FilledButton.styleFrom(backgroundColor: moss, foregroundColor: Colors.white, shape: const StadiumBorder()),
                  )),
                ]),
              ]),
            ),
            const SizedBox(height: 19),
            Row(children: [
              const Expanded(child: Text('Around the world 🌍', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ink))),
              TextButton(onPressed: () => setState(() => _tab = 2), child: const Text('Join a room  →', style: TextStyle(color: moss, fontWeight: FontWeight.w700))),
            ]),
            _roomCard(),
            const SizedBox(height: 12),
          ]),
        ),
      ],
    );
  }

  Widget _streakPill() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xFFFFF0DA), borderRadius: BorderRadius.circular(18)),
        child: const Row(children: [Icon(Icons.local_fire_department_rounded, color: Color(0xFFE79039), size: 17), SizedBox(width: 3), Text('4', style: TextStyle(fontWeight: FontWeight.w800, color: ink, fontSize: 13))]),
      );

  Widget _todayCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .75), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.auto_awesome_rounded, color: moss, size: 21)),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Today’s focus', style: TextStyle(fontSize: 12, color: Color(0xFF6B786D), fontWeight: FontWeight.w600)), SizedBox(height: 3), Text('45 of 120 min', style: TextStyle(fontSize: 17, color: ink, fontWeight: FontWeight.w800))])),
          SizedBox(width: 56, height: 56, child: Stack(alignment: Alignment.center, children: [const CircularProgressIndicator(value: .375, strokeWidth: 5, backgroundColor: Color(0xFFD3DDCF), valueColor: AlwaysStoppedAnimation(moss)), Text('38%', style: TextStyle(fontSize: 11, color: ink, fontWeight: FontWeight.w800))])),
        ]),
      );

  Widget _modeChip(String mode) {
    final selected = _mode == mode;
    return GestureDetector(
      onTap: () => _selectMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 10),
        decoration: BoxDecoration(color: selected ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(25), boxShadow: selected ? [BoxShadow(color: ink.withValues(alpha: .07), blurRadius: 7)] : null),
        child: Text(mode, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? ink : const Color(0xFF899087))),
      ),
    );
  }

  Widget _roomCard() => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: const Color(0xFFDDE7DE), borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Container(width: 50, height: 50, decoration: BoxDecoration(color: const Color(0xFFC8D8CB), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.park_rounded, color: moss, size: 26)),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('The quiet garden', style: TextStyle(fontWeight: FontWeight.w800, color: ink, fontSize: 14)), SizedBox(height: 4), Text('12 studying now  ·  calm vibes', style: TextStyle(fontSize: 11, color: Color(0xFF69776B)))])),
          const Icon(Icons.arrow_forward_ios_rounded, color: moss, size: 16),
        ]),
      );

  Widget _simplePage(IconData icon, String title, String subtitle) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 10),
          const Row(children: [Icon(Icons.spa_rounded, color: moss), SizedBox(width: 8), Text('Lilo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 21, color: ink))]),
          const SizedBox(height: 44),
          Container(width: 64, height: 64, decoration: BoxDecoration(color: paleGreen, borderRadius: BorderRadius.circular(20)), child: Icon(icon, color: moss, size: 32)),
          const SizedBox(height: 18),
          Text(title, style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w800, color: ink, letterSpacing: -.8)),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(fontSize: 15, color: Color(0xFF747D74), height: 1.5)),
          const SizedBox(height: 28),
          Container(padding: const EdgeInsets.all(20), width: double.infinity, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Coming up', style: TextStyle(fontSize: 16, color: ink, fontWeight: FontWeight.w800)), SizedBox(height: 7), Text('Your study journey will show up here.', style: TextStyle(color: Color(0xFF7B837B), fontSize: 13))])),
        ]),
      );
}
