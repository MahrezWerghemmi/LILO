import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/study_controller.dart';
import '../../core/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../models.dart';
import '../../widgets/lilo_ui.dart';

class ChallengesScreen extends ConsumerWidget {
  const ChallengesScreen({super.key});

  Future<void> _joinChallenge(
      BuildContext context, WidgetRef ref, Challenge challenge) async {
    try {
      final api = await ApiClient.fromStoredSession();
      await api.joinChallenge(challenge.id);
      ref.invalidate(challengesProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not join challenge: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenges = ref.watch(challengesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Challenges',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              onPressed: () => ref.invalidate(challengesProvider),
              icon: const Icon(Icons.refresh_rounded)),
          IconButton(
              tooltip: 'Create challenge',
              onPressed: () => context.push('/challenges/create'),
              icon: const Icon(Icons.add_circle_outline_rounded)),
        ],
      ),
      body: challenges.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 42),
              const SizedBox(height: 10),
              const Text('Challenges could not be loaded',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(error.toString(), textAlign: TextAlign.center),
              TextButton(
                  onPressed: () => ref.invalidate(challengesProvider),
                  child: const Text('Try again')),
            ]),
          ),
        ),
        data: (items) => items.isEmpty
            ? _EmptyChallenges(
                onCreate: () => context.push('/challenges/create'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                children: [
                  const LiloCard(
                    color: AppColors.peach,
                    child: Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('STUDY TOGETHER',
                                style: TextStyle(
                                    color: AppColors.coral,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2)),
                            SizedBox(height: 8),
                            Text('Make your next goal a shared one.',
                                style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w900)),
                          ])),
                      Icon(Icons.groups_rounded,
                          color: AppColors.coral, size: 42),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  for (final challenge in items)
                    _ChallengeCard(
                      challenge: challenge,
                      onOpen: () => context.push('/challenges/${challenge.id}'),
                      onJoin: challenge.joined
                          ? null
                          : () => _joinChallenge(context, ref, challenge),
                    ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/challenges/create'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create'),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard(
      {required this.challenge, required this.onJoin, required this.onOpen});
  final Challenge challenge;
  final VoidCallback? onJoin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final progress = challenge.goalSeconds == 0
        ? 0.0
        : (challenge.myProgressSeconds / challenge.goalSeconds).clamp(0.0, 1.0);
    final hoursRemaining = challenge.endsAt.difference(DateTime.now()).inHours;
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: AppColors.lavender, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(challenge.title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w900))),
            Text('${challenge.participantCount} joined',
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ]),
          if (challenge.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(challenge.description,
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.white,
                color: AppColors.purple),
          ),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(
                child: Text(
                    '${formatDuration(challenge.myProgressSeconds)} / ${formatDuration(challenge.goalSeconds)}',
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w800))),
            Text(hoursRemaining <= 0 ? 'Ended' : '$hoursRemaining h left',
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ]),
          if (onJoin != null) ...[
            const SizedBox(height: 12),
            Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                    onPressed: onJoin, child: const Text('Join challenge'))),
          ] else if (challenge.joined) ...[
            const SizedBox(height: 8),
            const Align(
                alignment: Alignment.centerRight,
                child: Text('You joined',
                    style: TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w800,
                        fontSize: 11))),
          ],
        ]),
      ),
    );
  }
}

class _EmptyChallenges extends StatelessWidget {
  const _EmptyChallenges({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.emoji_events_outlined,
                size: 52, color: AppColors.coral),
            const SizedBox(height: 14),
            const Text('No challenges yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Create one and invite your study friends.',
                textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create challenge')),
          ]),
        ),
      );
}
