import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/auth_state.dart';
import '../models.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  late Future<List<Room>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<AuthState>().api.rooms();
  }

  void _reload() {
    final future = context.read<AuthState>().api.rooms();
    setState(() {
      _future = future;
    });
  }

  Future<void> _create() async {
    final api = context.read<AuthState>().api;
    final messenger = ScaffoldMessenger.of(context);
    final name = TextEditingController();
    final description = TextEditingController();
    var isPrivate = false;
    final room = await showDialog<Room>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('New study room'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Room name'),
              ),
              TextField(
                controller: description,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              SwitchListTile(
                title: const Text('Private (join with a code)'),
                value: isPrivate,
                onChanged: (value) => setLocal(() => isPrivate = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty ||
                    description.text.trim().isEmpty) {
                  return;
                }
                try {
                  final created = await api.createRoom(
                    name.text.trim(),
                    description.text.trim(),
                    isPrivate,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, created);
                } catch (error) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('$error')),
                    );
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (room == null) {
      if (name.text.trim().isEmpty || description.text.trim().isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Enter a room name and description.')),
        );
      }
      return;
    }
    _reload();
    if (room.isPrivate && room.joinCode.isNotEmpty && mounted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Room created'),
          content: SelectableText('Share this join code: ${room.joinCode}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _joinByCode() async {
    final api = context.read<AuthState>().api;
    final messenger = ScaffoldMessenger.of(context);
    final code = TextEditingController();
    final shouldJoin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Join with a code'),
        content: TextField(
          controller: code,
          decoration: const InputDecoration(labelText: 'Room code'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Join'),
          ),
        ],
      ),
    );
    if (shouldJoin != true) return;
    try {
      final room = await api.joinRoomByCode(code.text.trim());
      _reload();
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Joined ${room.name}.')));
      }
    } catch (error) {
      if (mounted) messenger.showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void _showRoom(Room room) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(room.name),
        content: Text(
          '${room.description}\n\n${room.memberCount} member(s)'
          '${room.isMember ? '\nYou are a member of this room.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study rooms'),
        actions: [
          IconButton(
            onPressed: _joinByCode,
            icon: const Icon(Icons.key),
            tooltip: 'Join with code',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _create,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Room>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final rooms = snapshot.data ?? const <Room>[];
          if (rooms.isEmpty) {
            return const Center(child: Text('No study rooms yet. Create one!'));
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              itemCount: rooms.length,
              itemBuilder: (context, index) {
                final room = rooms[index];
                return ListTile(
                  leading: Icon(
                    room.isPrivate ? Icons.lock_outline : Icons.public,
                  ),
                  title: Text(room.name),
                  subtitle: Text('${room.memberCount} studying'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showRoom(room),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
