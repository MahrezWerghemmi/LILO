import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/study_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../models.dart';
import '../../models/social_models.dart';
import '../../widgets/lilo_ui.dart';

class RankingsScreen extends ConsumerStatefulWidget {
  const RankingsScreen({super.key});

  @override
  ConsumerState<RankingsScreen> createState() => _RankingsScreenState();
}

class _RankingsScreenState extends ConsumerState<RankingsScreen> {
  String _period = 'weekly';
  bool _friendsOnly = false;

  @override
  Widget build(BuildContext context) {
    final ranking = ref.watch(_friendsOnly
        ? friendsRankingsProvider(_period)
        : globalRankingsProvider(_period));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study rankings',
            style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
              onPressed: () => _friendsOnly
                  ? ref.invalidate(friendsRankingsProvider(_period))
                  : ref.invalidate(globalRankingsProvider(_period)),
              icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: ranking.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.leaderboard_outlined, size: 44),
              const SizedBox(height: 12),
              const Text('Rankings could not be loaded'),
              Text(error.toString(), textAlign: TextAlign.center),
              TextButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Try again')),
            ]),
          ),
        ),
        data: (page) => _RankingContent(
          page: page,
          period: _period,
          friendsOnly: _friendsOnly,
          onPeriod: (value) => setState(() => _period = value),
          onFriends: (value) => setState(() => _friendsOnly = value),
        ),
      ),
    );
  }
}

class _RankingContent extends StatelessWidget {
  const _RankingContent({
    required this.page,
    required this.period,
    required this.friendsOnly,
    required this.onPeriod,
    required this.onFriends,
  });

  final RankingPage page;
  final String period;
  final bool friendsOnly;
  final ValueChanged<String> onPeriod;
  final ValueChanged<bool> onFriends;

  @override
  Widget build(BuildContext context) {
    final podium = page.entries.take(3).toList();
    if (podium.length == 3) {
      final first = podium[0];
      podium[0] = podium[1];
      podium[1] = first;
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        const LiloCard(
          color: AppColors.lavender,
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('A little progress adds up.',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w900)),
                    SizedBox(height: 6),
                    Text(
                        'Ranked by completed focus time from verified sessions.',
                        style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
            ),
            Icon(Icons.emoji_events_rounded, size: 38, color: AppColors.purple),
          ]),
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, children: [
          for (final option in const ['daily', 'weekly', 'monthly', 'all-time'])
            ChoiceChip(
              label: Text(_periodLabel(option)),
              selected: period == option,
              onSelected: (_) => onPeriod(option),
            ),
        ]),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Friends only',
              style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('Includes you and accepted friends'),
          value: friendsOnly,
          onChanged: onFriends,
        ),
        if (podium.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var index = 0; index < podium.length; index++)
                Expanded(
                  child: _PodiumEntry(
                    entry: podium[index],
                    height: podium[index].rank == 1
                        ? 176
                        : podium[index].rank == 2
                            ? 148
                            : 132,
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (page.entries.isEmpty)
          const LiloCard(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No completed focus time in this period yet.'),
              ),
            ),
          )
        else
          for (final entry in page.entries.skip(3)) _RankingRow(entry: entry),
      ],
    );
  }
}

class _PodiumEntry extends StatelessWidget {
  const _PodiumEntry({required this.entry, required this.height});
  final RankingEntry entry;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = switch (entry.rank) {
      1 => const Color(0xffffd77a),
      2 => const Color(0xffd9e0e7),
      _ => const Color(0xffe7b48d),
    };
    return Column(children: [
      CircleAvatar(
        radius: entry.rank == 1 ? 28 : 23,
        backgroundColor: color,
        backgroundImage:
            entry.avatarUrl == null ? null : NetworkImage(entry.avatarUrl!),
        child: entry.avatarUrl == null
            ? Text(entry.displayName.isEmpty
                ? '?'
                : entry.displayName[0].toUpperCase())
            : null,
      ),
      const SizedBox(height: 7),
      Text(entry.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
      Text(formatDuration(entry.focusSeconds),
          style: const TextStyle(fontSize: 10, color: AppColors.muted)),
      const SizedBox(height: 8),
      Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Center(
          child: Text('#${entry.rank}',
              style:
                  const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
        ),
      ),
    ]);
  }
}

class _RankingRow extends StatelessWidget {
  const _RankingRow({required this.entry});
  final RankingEntry entry;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: entry.isMe ? AppColors.lavender : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          border: entry.isMe
              ? Border.all(color: AppColors.purple.withValues(alpha: .4))
              : null,
        ),
        child: ListTile(
          leading: SizedBox(
            width: 34,
            child: Text('${entry.rank}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
          title: Text(entry.displayName,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('Level ${entry.level}${entry.isMe ? ' · You' : ''}'),
          trailing: Text(formatDuration(entry.focusSeconds),
              style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      );
}

String _periodLabel(String period) => switch (period) {
      'daily' => 'Today',
      'weekly' => 'This week',
      'monthly' => 'This month',
      _ => 'All time',
    };
