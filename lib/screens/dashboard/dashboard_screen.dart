import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/study_controller.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../models.dart';
import '../../widgets/lilo_ui.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(studyStatisticsProvider);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
          children: [
            Row(
              children: [
                const LiloAvatar(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${context.tr('good')} ✨',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 3),
                      Text(context.tr('welcome'),
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () => ref.invalidate(studyStatisticsProvider),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 24),
            stats.when(
              loading: () => const _LoadingCard(),
              error: (error, _) => _ErrorCard(
                message: error.toString(),
                onRetry: () => ref.invalidate(studyStatisticsProvider),
              ),
              data: (value) => _ProgressCard(stats: value),
            ),
            const SizedBox(height: 24),
            SectionHeading(context.tr('yourWeek'),
                action: context.tr('seeAll'),
                onAction: () => context.go('/statistics')),
            const SizedBox(height: 10),
            stats.when(
              loading: () => const _LoadingCard(height: 150),
              error: (error, _) => _ErrorCard(
                message: error.toString(),
                onRetry: () => ref.invalidate(studyStatisticsProvider),
              ),
              data: (value) => _WeekCard(stats: value),
            ),
            const SizedBox(height: 22),
            LiloCard(
              color: AppColors.mint,
              child: Row(
                children: [
                  const Icon(Icons.groups_2_outlined,
                      size: 34, color: AppColors.green),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text('Study with others',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  IconButton(
                    onPressed: () => context.go('/rooms'),
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: LiloCard(
                  color: AppColors.peach,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => context.go('/challenges'),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.flag_rounded, color: AppColors.coral),
                        SizedBox(height: 12),
                        Text('Challenges',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                        SizedBox(height: 3),
                        Text('Set a shared goal',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LiloCard(
                  color: AppColors.yellow,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => context.push('/rankings'),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.emoji_events_rounded,
                            color: AppColors.purple),
                        SizedBox(height: 12),
                        Text('Rankings',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                        SizedBox(height: 3),
                        Text('Verified focus time',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.go('/timer'),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(context.tr('start')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.stats});
  final Stats stats;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
              colors: [Color(0xFF8574DD), Color(0xFF6253B4)]),
          boxShadow: [
            BoxShadow(
                color: AppColors.purple.withValues(alpha: .22),
                blurRadius: 22,
                offset: const Offset(0, 10))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                  child: Text('TODAY',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1))),
              const Icon(Icons.local_fire_department_rounded,
                  color: Color(0xFFFFD98C)),
              const SizedBox(width: 4),
              Text('${stats.streak} day streak',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 15),
            Text(formatDuration(stats.todaySeconds),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            const Text('Focused study time recorded today',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 20),
            Row(children: [
              const Expanded(
                  child: Text('All time',
                      style: TextStyle(color: Colors.white70, fontSize: 12))),
              Text(formatDuration(stats.totalSeconds),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
          ],
        ),
      );
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.stats});
  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final maxDay =
        stats.week.fold<int>(1, (max, value) => value > max ? value : max);
    final firstDate = DateTime.now().subtract(const Duration(days: 6));
    return LiloCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              formatDuration(
                  stats.week.fold<int>(0, (sum, value) => sum + value)),
              style:
                  const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          SizedBox(
            height: 112,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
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
                              height: 75 * stats.week[index] / maxDay,
                              decoration: BoxDecoration(
                                color: index == stats.week.length - 1
                                    ? AppColors.purple
                                    : AppColors.lavender,
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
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
                              color: AppColors.muted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({this.height = 180});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: const Center(child: CircularProgressIndicator()),
      );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => LiloCard(
        color: AppColors.peach,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Study data is unavailable',
              style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                  onPressed: onRetry, child: const Text('Try again'))),
        ]),
      );
}
