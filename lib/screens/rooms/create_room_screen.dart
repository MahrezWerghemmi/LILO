import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/study_controller.dart';
import '../../core/api_client.dart';
import '../../core/theme/app_colors.dart';

class CreateRoomScreen extends ConsumerStatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  ConsumerState<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends ConsumerState<CreateRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _isPrivate = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final api = await ApiClient.fromStoredSession();
      final room = await api.createRoom(
        _name.text.trim(),
        _description.text.trim(),
        _isPrivate,
      );
      ref.invalidate(roomsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isPrivate
              ? 'Room created. Invite code: ${room.joinCode}'
              : 'Study room created.'),
        ),
      );
      context.go('/rooms/${room.id}');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create room: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Create a study room'),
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
                const Icon(Icons.meeting_room_rounded,
                    size: 42, color: AppColors.purple),
                const SizedBox(height: 10),
                const Text('Make space to focus together',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Room name',
                    hintText: 'Quiet library',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a room name.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLength: 240,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'What are you studying today?',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: SwitchListTile.adaptive(
                    title: const Text('Private room',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(_isPrivate
                        ? 'People need the invite code to join.'
                        : 'Anyone signed in can discover and join.'),
                    value: _isPrivate,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _isPrivate = value),
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add_rounded),
                  label: Text(_saving ? 'Creating…' : 'Create room'),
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
