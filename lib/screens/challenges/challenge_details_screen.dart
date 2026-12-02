import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/study_controller.dart';
import '../../core/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../models/social_models.dart';
import '../../widgets/lilo_ui.dart';

class ChallengeDetailsScreen extends ConsumerWidget {
  const ChallengeDetailsScreen({required this.challengeId, super.key});
  final String challengeId;

  Future<void> _participate(
      BuildContext context, WidgetRef ref, bool joined) async {
    try {
      final api = await ApiClient.fromStoredSession();
      if (joined) {
        await api.leaveChallenge(challengeId);
      } else {
        await api.joinChallenge(challengeId);
      }
      ref.invalidate(challengeDetailsProvider(challengeId));
      ref.invalidate(challengesProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenge = ref.watch(challengeDetailsProvider(challengeId));
    return Scaffold(
      appBar: AppBar(title: const Text('Challenge details')),
      body: challenge.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 42),
              const SizedBox(height: 10),
              const Text('Challenge unavailable'),
              Text(error.toString(), textAlign: TextAlign.center),
              TextButton(
                  onPressed: () =>
                      ref.invalidate(challengeDetailsProvider(challengeId)),
                  child: const Text('Try again')),
            ]),
          ),
        ),
        data: (value) => _ChallengeDetail(
          challenge: value,
          onParticipate: () => _participate(context, ref, value.isJoined),
        ),
      ),
    );
  }
}

class _ChallengeDetail extends StatelessWidget {
  const _ChallengeDetail(
      {required this.challenge, required this.onParticipate});
  final ChallengeDetails challenge;
  final VoidCallback onParticipate;

  @override
  Widget build(BuildContext context) {
    final ratio = challenge.targetMinutes == 0
        ? 0.0
        : (challenge.myProgressMinutes / challenge.targetMinutes)
            .clamp(0.0, 1.0);
    final remaining = challenge.endsAt.difference(DateTime.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
      children: [
        LiloCard(
          color: AppColors.lavender,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.flag_rounded, color: AppColors.purple, size: 30),
            const SizedBox(height: 10),
            Text(challenge.title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            if (challenge.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(challenge.description),
            ],
            const SizedBox(height: 12),
            Text(
                '${challenge.startsAt.toString().substring(0, 10)} — ${challenge.endsAt.toString().substring(0, 10)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: Colors.white,
                color: AppColors.purple,
              ),
            ),
            const SizedBox(height: 8),
            Text(
                '${challenge.myProgressMinutes} / ${challenge.targetMinutes} study minutes · ${remaining.isNegative ? 'Ended' : '${remaining.inDays}d ${remaining.inHours.remainder(24)}h left'}'),
            const SizedBox(height: 14),
            if (!challenge.isJoined)
              FilledButton.tonal(
                onPressed: onParticipate,
                child: const Text('Join challenge'),
              )
            else if (!challenge.isCreator)
              OutlinedButton(
                onPressed: onParticipate,
                child: const Text('Leave challenge'),
              )
            else
              const Chip(label: Text('You created this challenge')),
            const SizedBox(height: 8),
            const Text(
                'Progress is credited by the server from completed focus sessions.',
                style: TextStyle(fontSize: 11, color: AppColors.muted)),
          ]),
        ),
        const SizedBox(height: 20),
        SectionHeading('Participants · ${challenge.participants.length}'),
        const SizedBox(height: 8),
        if (challenge.participants.isEmpty)
          const LiloCard(child: Text('Be the first to join this challenge.'))
        else
          for (final participant in challenge.participants)
            _ChallengeParticipantRow(participant: participant),
      ],
    );
  }
}

class _ChallengeParticipantRow extends StatelessWidget {
  const _ChallengeParticipantRow({required this.participant});
  final ChallengeParticipant participant;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor:
                participant.rank == 1 ? AppColors.yellow : AppColors.mint,
            child: Text('${participant.rank}'),
          ),
          title: Text(
              '${participant.displayName}${participant.isMe ? ' · You' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          trailing: Text('${participant.progressMinutes} min',
              style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      );
}
