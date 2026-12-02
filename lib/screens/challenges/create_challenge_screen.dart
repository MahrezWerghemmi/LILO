import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/study_controller.dart';
import '../../core/api_client.dart';
import '../../core/theme/app_colors.dart';

class CreateChallengeScreen extends ConsumerStatefulWidget {
  const CreateChallengeScreen({super.key});

  @override
  ConsumerState<CreateChallengeScreen> createState() =>
      _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends ConsumerState<CreateChallengeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  int _goalHours = 5;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final api = await ApiClient.fromStoredSession();
      await api.createChallenge(
        _title.text.trim(),
        _description.text.trim(),
        _goalHours * 3600,
      );
      ref.invalidate(challengesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Challenge created. It ends in 7 days.')),
      );
      context.go('/challenges');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create challenge: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Create a challenge'),
          leading: IconButton(
            tooltip: 'Cancel',
            onPressed: _saving ? null : () => context.pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                const Icon(Icons.emoji_events_rounded,
                    size: 44, color: AppColors.coral),
                const SizedBox(height: 10),
                const Text('Set a goal and study toward it together',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _title,
                  autofocus: true,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Challenge name',
                    hintText: 'A focused week',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a challenge name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLength: 240,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'What are you working toward?',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(children: [
                      const Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Study goal',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w800)),
                              Text('Total focused time per participant'),
                            ]),
                      ),
                      IconButton(
                        tooltip: 'Reduce goal',
                        onPressed: _saving || _goalHours <= 1
                            ? null
                            : () => setState(() => _goalHours--),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$_goalHours h',
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 16)),
                      IconButton(
                        tooltip: 'Increase goal',
                        onPressed: _saving || _goalHours >= 300
                            ? null
                            : () => setState(() => _goalHours++),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Challenges run for 7 days.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_rounded),
                  label: Text(_saving ? 'Creating…' : 'Create challenge'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _saving ? null : () => context.pop(),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      );
}
