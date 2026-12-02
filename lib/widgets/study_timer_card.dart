import 'package:flutter/material.dart';

class StudyTimerCard extends StatelessWidget {
  const StudyTimerCard({
    super.key,
    required this.time,
    required this.progress,
    required this.isRunning,
    required this.onToggle,
    required this.onReset,
  });

  final String time;
  final double progress;
  final bool isRunning;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              SizedBox(
                width: 190,
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress.clamp(0, 1),
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Text(time,
                        style: Theme.of(context).textTheme.headlineLarge),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                      onPressed: onReset, icon: const Icon(Icons.replay)),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: onToggle,
                    icon: Icon(isRunning ? Icons.pause : Icons.play_arrow),
                    label: Text(isRunning ? 'Pause' : 'Start'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}
