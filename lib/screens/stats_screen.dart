import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_state.dart';
import '../models.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late Future<Stats> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<AuthState>().api.stats();
  }

  void _reload() {
    final future = context.read<AuthState>().api.stats();
    setState(() {
      _future = future;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () => context.read<AuthState>().logout(),
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
          ),
        ],
      ),
      body: FutureBuilder<Stats>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final s = snap.data!;
          final maxDay = s.week.fold<int>(1, (a, b) => b > a ? b : a);
          const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  _tile('🔥', '${s.streak}', 'day streak'),
                  _tile('📚', formatDuration(s.totalSeconds), 'total'),
                  _tile('⏰', formatDuration(s.longestSeconds), 'longest'),
                ],
              ),
              const SizedBox(height: 24),
              Text('This week', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              SizedBox(
                height: 140,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              height: 100 * (s.week[i] / maxDay),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(days[i], style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Card(
                child: ListTile(
                  leading: const Text('🐻', style: TextStyle(fontSize: 32)),
                  title: Text('Level ${s.level} / 101'),
                  subtitle: LinearProgressIndicator(
                    value: ((s.totalSeconds % (5 * 3600)) / (5 * 3600))
                        .clamp(0.0, 1.0),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(String emoji, String value, String label) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 28)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                Text(label, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
      );
}
