import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/study_controller.dart';
import '../../core/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../models.dart';
import '../../widgets/lilo_ui.dart';

class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key});

  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  final _search = TextEditingController();
  String _filter = 'all';
  bool _popularFirst = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _joinRoom(BuildContext context, WidgetRef ref) async {
    final code = TextEditingController();
    final join = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Join a private room'),
        content: TextField(
            controller: code,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Room code')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Join')),
        ],
      ),
    );
    final roomCode = code.text.trim();
    code.dispose();
    if (join != true || roomCode.isEmpty || !context.mounted) return;
    try {
      final api = await ApiClient.fromStoredSession();
      final room = await api.joinRoomByCode(roomCode);
      ref.invalidate(roomsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Joined ${room.name}')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not join room: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final rooms = ref.watch(roomsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study rooms',
            style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
              tooltip: 'Join with code',
              onPressed: () => _joinRoom(context, ref),
              icon: const Icon(Icons.key_rounded)),
          IconButton(
              tooltip: 'Create room',
              onPressed: () => context.push('/rooms/create'),
              icon: const Icon(Icons.add_circle_outline_rounded)),
          IconButton(
              tooltip: 'Refresh',
              onPressed: () => ref.invalidate(roomsProvider),
              icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: rooms.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 42),
              const SizedBox(height: 10),
              const Text('Rooms could not be loaded',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(error.toString(), textAlign: TextAlign.center),
              TextButton(
                  onPressed: () => ref.invalidate(roomsProvider),
                  child: const Text('Try again')),
            ]),
          ),
        ),
        data: (items) => items.isEmpty
            ? _EmptyRooms(onCreate: () => context.push('/rooms/create'))
            : _RoomDiscovery(
                rooms: items,
                query: _search.text,
                filter: _filter,
                popularFirst: _popularFirst,
                searchController: _search,
                onChanged: () => setState(() {}),
                onFilter: (value) => setState(() => _filter = value),
                onSort: () => setState(() => _popularFirst = !_popularFirst),
              ),
      ),
    );
  }
}

class _EmptyRooms extends StatelessWidget {
  const _EmptyRooms({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.groups_2_outlined,
                size: 54, color: AppColors.purple),
            const SizedBox(height: 14),
            const Text('No rooms yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('Create a room or join one with an invite code.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create room'),
            ),
          ]),
        ),
      );
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room, required this.onTap});
  final Room room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LiloCard(
        color: room.isPrivate ? AppColors.lavender : AppColors.mint,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Row(children: [
            CircleAvatar(
              backgroundColor: Colors.white.withValues(alpha: .75),
              child: Icon(
                  room.isPrivate
                      ? Icons.lock_outline_rounded
                      : Icons.menu_book_rounded,
                  color: AppColors.ink),
            ),
            const SizedBox(width: 13),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(room.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(
                      room.description.isEmpty
                          ? 'A shared place to focus.'
                          : room.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 8),
                  Text(
                      '${room.memberCount} members${room.isMember ? ' · Joined' : ''}',
                      style: const TextStyle(
                          color: AppColors.green,
                          fontWeight: FontWeight.w700,
                          fontSize: 11)),
                ])),
            Column(children: [
              Icon(
                room.isMember
                    ? Icons.check_circle_rounded
                    : Icons.arrow_forward_rounded,
                color: room.isMember ? AppColors.green : AppColors.purple,
              ),
              const SizedBox(height: 4),
              Text(room.isMember ? 'ENTER' : 'VIEW',
                  style: const TextStyle(
                      fontSize: 8, fontWeight: FontWeight.w900)),
            ]),
          ]),
        ),
      );
}

class _RoomDiscovery extends StatelessWidget {
  const _RoomDiscovery({
    required this.rooms,
    required this.query,
    required this.filter,
    required this.popularFirst,
    required this.searchController,
    required this.onChanged,
    required this.onFilter,
    required this.onSort,
  });

  final List<Room> rooms;
  final String query;
  final String filter;
  final bool popularFirst;
  final TextEditingController searchController;
  final VoidCallback onChanged;
  final ValueChanged<String> onFilter;
  final VoidCallback onSort;

  @override
  Widget build(BuildContext context) {
    final loweredQuery = query.trim().toLowerCase();
    final visible = rooms.where((room) {
      final matchesSearch = room.name.toLowerCase().contains(loweredQuery) ||
          room.description.toLowerCase().contains(loweredQuery);
      final matchesFilter = filter == 'all' ||
          (filter == 'private' ? room.isPrivate : !room.isPrivate);
      return matchesSearch && matchesFilter;
    }).toList()
      ..sort((a, b) => popularFirst
          ? b.memberCount.compareTo(a.memberCount)
          : a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: [
        TextField(
          controller: searchController,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            hintText: 'Find a study room',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: popularFirst ? 'Sort by name' : 'Sort by participants',
              onPressed: onSort,
              icon: const Icon(Icons.swap_vert_rounded),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (final option in const ['all', 'public', 'private'])
            ChoiceChip(
              label: Text(option[0].toUpperCase() + option.substring(1)),
              selected: filter == option,
              onSelected: (_) => onFilter(option),
            ),
        ]),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: Text('No rooms match these filters.')),
          )
        else
          for (final room in visible) ...[
            _RoomCard(
              room: room,
              onTap: () => context.push('/rooms/${room.id}'),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}
