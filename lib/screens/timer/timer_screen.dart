import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/timer_controller.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/lilo_ui.dart';

class TimerScreen extends ConsumerWidget {
  const TimerScreen({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final s = ref.watch(timerControllerProvider),
        ctl = ref.read(timerControllerProvider.notifier);
    final total = s.mode == TimerMode.focus ? 1500 : 300;
    final progress = (1 - s.remainingSeconds / total).clamp(0.0, 1.0);
    return Scaffold(
        appBar: AppBar(
            title: Text(c.tr('timer'),
                style: const TextStyle(fontWeight: FontWeight.w900)),
            actions: [
              IconButton(
                  onPressed: ctl.reset, icon: const Icon(Icons.refresh_rounded))
            ]),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
            children: [
              Center(
                  child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          color: AppColors.lavender,
                          borderRadius: BorderRadius.circular(16)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        _Mode(c.tr('focus'), s.mode == TimerMode.focus,
                            () => ctl.selectMode(TimerMode.focus)),
                        _Mode(c.tr('break'), s.mode == TimerMode.shortBreak,
                            () => ctl.selectMode(TimerMode.shortBreak))
                      ]))),
              const SizedBox(height: 20),
              Container(
                  height: 365,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF29263D), Color(0xFF51466F)])),
                  child: Column(children: [
                    const Spacer(),
                    Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .08),
                            border:
                                Border.all(color: Colors.white24, width: 2)),
                        child: Stack(alignment: Alignment.center, children: [
                          SizedBox(
                              width: 170,
                              height: 170,
                              child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 7,
                                  backgroundColor: Colors.white12,
                                  color: const Color(0xFFFFD49C))),
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            const Text('☕', style: TextStyle(fontSize: 35)),
                            const SizedBox(height: 8),
                            Text(s.formattedTime,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 35,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1)),
                            const Text('FOCUS SESSION',
                                style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 9,
                                    letterSpacing: 1.5,
                                    fontWeight: FontWeight.w800))
                          ])
                        ])),
                    const Spacer(),
                    Text(c.tr('quote'),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 20),
                    Row(children: [
                      Expanded(
                          child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white30),
                                  minimumSize: const Size(0, 52)),
                              onPressed: ctl.reset,
                              icon: const Icon(Icons.restart_alt),
                              label: const Text('Reset'))),
                      const SizedBox(width: 12),
                      Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFD49C),
                                  foregroundColor: AppColors.ink,
                                  minimumSize: const Size(0, 52)),
                              onPressed: ctl.toggle,
                              icon: Icon(s.isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded),
                              label:
                                  Text(s.isRunning ? 'Pause' : c.tr('start'))))
                    ])
                  ])),
              const SizedBox(height: 25),
              SectionHeading(c.tr('chooseScene')),
              SizedBox(
                  height: 112,
                  child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: const [
                        _Scene('☕', 'Coffee shop', AppColors.peach, true),
                        _Scene('🌧️', 'Rainy window', AppColors.blue),
                        _Scene('🔥', 'Fireplace', AppColors.yellow),
                        _Scene('🌲', 'Forest cabin', AppColors.mint)
                      ]))
            ]));
  }
}

class _Mode extends StatelessWidget {
  const _Mode(this.label, this.selected, this.tap);
  final String label;
  final bool selected;
  final VoidCallback tap;
  @override
  Widget build(BuildContext c) => GestureDetector(
      onTap: tap,
      child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
          decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12)),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: selected ? AppColors.purpleDark : AppColors.muted))));
}

class _Scene extends StatelessWidget {
  const _Scene(this.emoji, this.title, this.color, [this.selected = false]);
  final String emoji, title;
  final Color color;
  final bool selected;
  @override
  Widget build(BuildContext c) => Container(
      width: 116,
      margin: const EdgeInsets.only(right: 11),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          border:
              selected ? Border.all(color: AppColors.purple, width: 2) : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 27)),
        const Spacer(),
        Text(title,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800))
      ]));
}
