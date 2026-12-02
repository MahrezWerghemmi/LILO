import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/study_controller.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models.dart';
import '../../widgets/lilo_ui.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(studyStatisticsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('statsTitle'),
            style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
              tooltip: 'Study rankings',
              onPressed: () => context.push('/rankings'),
              icon: const Icon(Icons.emoji_events_outlined)),
          IconButton(
              onPressed: () => ref.invalidate(studyStatisticsProvider),
              icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: stats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 42),
              const SizedBox(height: 12),
              const Text('Statistics could not be loaded',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(error.toString(), textAlign: TextAlign.center),
              TextButton(
                  onPressed: () => ref.invalidate(studyStatisticsProvider),
                  child: const Text('Try again')),
            ]),
          ),
        ),
        data: (value) => _StatisticsContent(stats: value),
      ),
    );
  }
}

class _StatisticsContent extends StatelessWidget {
  const _StatisticsContent({required this.stats});
  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final totalWeek = stats.week.fold<int>(0, (sum, value) => sum + value);
    final maxDay =
        stats.week.fold<int>(1, (max, value) => value > max ? value : max);
    final firstDate = DateTime.now().subtract(const Duration(days: 6));
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        Row(children: [
          Expanded(
              child: _Metric(
                  '🔥', '${stats.streak}', 'DAY STREAK', AppColors.peach)),
          const SizedBox(width: 10),
          Expanded(
              child: _Metric('📚', formatDuration(stats.totalSeconds),
                  'TOTAL STUDY', AppColors.lavender)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: _Metric('⏱️', formatDuration(stats.longestSeconds),
                  'LONGEST', AppColors.mint)),
          const SizedBox(width: 10),
          Expanded(
              child: _Metric('☀️', formatDuration(stats.todaySeconds), 'TODAY',
                  AppColors.yellow)),
        ]),
        const SizedBox(height: 22),
        SectionHeading(context.tr('yourWeek')),
        const SizedBox(height: 10),
        LiloCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(formatDuration(totalWeek),
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const SizedBox(height: 18),
            SizedBox(
              height: 150,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var index = 0; index < stats.week.length; index++)
                  Expanded(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 18,
                                height: 120 * stats.week[index] / maxDay,
                                decoration: BoxDecoration(
                                  color: index == stats.week.length - 1
                                      ? AppColors.purple
                                      : AppColors.lavender,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            [
                              'M',
                              'T',
                              'W',
                              'T',
                              'F',
                              'S',
                              'S'
                            ][firstDate.add(Duration(days: index)).weekday - 1],
                            style: const TextStyle(
                                fontSize: 10, color: AppColors.muted),
                          ),
                        ]),
                  ),
              ]),
            ),
          ]),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.value, this.label, this.color);
  final String icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => LiloCard(
        color: color,
        padding: const EdgeInsets.all(15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(icon, style: const TextStyle(fontSize: 23)),
          const SizedBox(height: 13),
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700)),
        ]),
      );
}
