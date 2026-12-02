import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_state.dart';
import '../models.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  late Future<List<Challenge>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<AuthState>().api.challenges();
  }

  void _reload() {
    final future = context.read<AuthState>().api.challenges();
    setState(() {
      _future = future;
    });
  }

  Future<void> _create() async {
    final api = context.read<AuthState>().api;
    final messenger = ScaffoldMessenger.of(context);
    final title = TextEditingController();
    final description = TextEditingController();
    final hours = TextEditingController(text: '10');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New challenge'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title')),
            TextField(
              controller: description,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
            TextField(
              controller: hours,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Goal (hours or days)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create')),
        ],
      ),
    );
    if (ok != true) return;
    if (title.text.trim().isEmpty || description.text.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
            content: Text('Enter a challenge title and description.')),
      );
      return;
    }
    final goal = (int.tryParse(hours.text) ?? 1) * 3600;
    try {
      await api.createChallenge(
        title.text.trim(),
        description.text.trim(),
        goal,
      );
      _reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _join(Challenge c) async {
    final api = context.read<AuthState>().api;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.joinChallenge(c.id);
      _reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challenges')),
      floatingActionButton: FloatingActionButton(
          onPressed: _create, child: const Icon(Icons.add)),
      body: FutureBuilder<List<Challenge>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          final list = snap.data!;
          if (list.isEmpty) {
            return const Center(child: Text('No challenges yet. Create one!'));
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final c = list[i];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.title,
                            style: Theme.of(context).textTheme.titleMedium),
                        if (c.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(c.description),
                        ],
                        const SizedBox(height: 8),
                        Text(
                            'Goal ${formatDuration(c.goalSeconds)} · ${c.participantCount} participants'),
                        const SizedBox(height: 4),
                        Text('Ends ${c.endsAt}'),
                        if (c.joined) ...[
                          const SizedBox(height: 10),
                          Text(
                              'Your progress: ${formatDuration(c.myProgressSeconds)}'),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: c.goalSeconds == 0
                                ? 0
                                : (c.myProgressSeconds / c.goalSeconds)
                                    .clamp(0.0, 1.0),
                          ),
                        ],
                        if (!c.joined)
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton(
                              onPressed: () => _join(c),
                              child: const Text('Join'),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
