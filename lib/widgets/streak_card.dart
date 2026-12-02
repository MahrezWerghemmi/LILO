import 'package:flutter/material.dart';

class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.days});
  final int days;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading:
              const Icon(Icons.local_fire_department, color: Colors.orange),
          title: Text('$days-day streak'),
          subtitle: const Text('Keep your study habit going'),
        ),
      );
}
