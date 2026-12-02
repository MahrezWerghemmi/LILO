import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/study_controller.dart';
import '../../core/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../models/social_models.dart';

/// Lightweight interactive 2.5D room scene. The people shown here come from
/// the authenticated room-members endpoint; the scene never invents presence.
class RoomExperienceScreen extends ConsumerStatefulWidget {
  const RoomExperienceScreen({required this.roomId, super.key});
  final String roomId;

  @override
  ConsumerState<RoomExperienceScreen> createState() =>
      _RoomExperienceScreenState();
}

class _RoomExperienceScreenState extends ConsumerState<RoomExperienceScreen> {
  final _camera = TransformationController();
  bool _alternatePerspective = false;
  bool _showInterface = true;
  bool _busy = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Future<bool> _runRoomAction(
      Future<void> Function(ApiClient api) action, String success) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      final api = await ApiClient.fromStoredSession();
      await action(api);
      ref.invalidate(roomDetailsProvider(widget.roomId));
      ref.invalidate(roomsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _zoom(double factor) {
    final current = _camera.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(.65, 2.6);
    _camera.value = Matrix4.identity()..scaleByDouble(next, next, next, 1);
  }

  void _showParticipant(RoomParticipant participant) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => ListTile(
        leading: CircleAvatar(
          backgroundImage: participant.avatarUrl == null
              ? null
              : NetworkImage(participant.avatarUrl!),
          child: participant.avatarUrl == null
              ? Text(_initial(participant.displayName))
              : null,
        ),
        title: Text(participant.displayName),
        subtitle: Text(participant.isOwner ? 'Room owner' : 'Room member'),
        trailing: participant.isMe ? const Chip(label: Text('You')) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(roomDetailsProvider(widget.roomId));
    return Scaffold(
      backgroundColor: const Color(0xffe9e2d5),
      appBar: _showInterface
          ? AppBar(
              title: details.maybeWhen(
                data: (room) => Text(room.name),
                orElse: () => const Text('Study room'),
              ),
              backgroundColor: const Color(0xfff8f4ec),
              actions: [
                IconButton(
                  tooltip: _showInterface ? 'Hide controls' : 'Show controls',
                  onPressed: () => setState(() => _showInterface = false),
                  icon: const Icon(Icons.visibility_off_outlined),
                ),
              ],
            )
          : null,
      body: details.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _RoomError(
          message: error.toString(),
          onRetry: () => ref.invalidate(roomDetailsProvider(widget.roomId)),
        ),
        data: (room) => Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: _camera,
                minScale: .65,
                maxScale: 2.6,
                constrained: false,
                boundaryMargin: const EdgeInsets.all(500),
                child: SizedBox(
                  width: 1080,
                  height: 680,
                  child: Stack(children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter:
                            _StudyRoomPainter(alternate: _alternatePerspective),
                      ),
                    ),
                    for (var i = 0; i < room.participants.length; i++)
                      _ParticipantDesk(
                        participant: room.participants[i],
                        index: i,
                        total: room.participants.length,
                        alternate: _alternatePerspective,
                        onTap: () => _showParticipant(room.participants[i]),
                      ),
                  ]),
                ),
              ),
            ),
            if (_showInterface)
              Positioned(
                left: 16,
                right: 16,
                top: 14,
                child: _RoomInfoBar(
                  room: room,
                  busy: _busy,
                  onJoin: () => _runRoomAction(
                      (api) => api.joinRoom(room.id), 'You joined the room.'),
                  onLeave: () async {
                    final left = await _runRoomAction(
                        (api) => api.leaveRoom(room.id), 'You left the room.');
                    if (left && context.mounted) context.go('/rooms');
                  },
                  onDelete: () async {
                    final deleted = await _runRoomAction(
                        (api) => api.deleteRoom(room.id), 'Room deleted.');
                    if (deleted && context.mounted) context.go('/rooms');
                  },
                  onCopyCode: room.joinCode == null
                      ? null
                      : () async {
                          await Clipboard.setData(
                              ClipboardData(text: room.joinCode!));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Invite code copied.')),
                            );
                          }
                        },
                ),
              ),
            if (_showInterface)
              Positioned(
                left: 18,
                right: 18,
                bottom: 22,
                child: _CameraControls(
                  count: room.memberCount,
                  perspective: _alternatePerspective,
                  onZoomIn: () => _zoom(1.18),
                  onZoomOut: () => _zoom(1 / 1.18),
                  onReset: () => _camera.value = Matrix4.identity(),
                  onPerspective: () => setState(
                      () => _alternatePerspective = !_alternatePerspective),
                  onHide: () => setState(() => _showInterface = false),
                ),
              )
            else
              Positioned(
                right: 16,
                top: 16,
                child: FloatingActionButton.small(
                  onPressed: () => setState(() => _showInterface = true),
                  child: const Icon(Icons.visibility_outlined),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ParticipantDesk extends StatelessWidget {
  const _ParticipantDesk({
    required this.participant,
    required this.index,
    required this.total,
    required this.alternate,
    required this.onTap,
  });

  final RoomParticipant participant;
  final int index;
  final int total;
  final bool alternate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final columns = math.min(4, math.max(2, total));
    final naturalColumn = index % columns;
    final column = alternate ? columns - 1 - naturalColumn : naturalColumn;
    final row = index ~/ columns;
    final left = 92.0 + column * 238;
    final top = 270.0 + row * 190;
    return Positioned(
      left: left,
      top: top,
      width: 170,
      child: GestureDetector(
        onTap: onTap,
        child: Column(children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: participant.isMe ? AppColors.purple : Colors.white,
            backgroundImage: participant.avatarUrl == null
                ? null
                : NetworkImage(participant.avatarUrl!),
            child: participant.avatarUrl == null
                ? Text(
                    _initial(participant.displayName),
                    style: TextStyle(
                        color: participant.isMe ? Colors.white : AppColors.ink,
                        fontWeight: FontWeight.w900),
                  )
                : null,
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xeefffaf2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${participant.displayName}${participant.isOwner ? ' · Host' : ''}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ]),
      ),
    );
  }
}

class _RoomInfoBar extends StatelessWidget {
  const _RoomInfoBar({
    required this.room,
    required this.busy,
    required this.onJoin,
    required this.onLeave,
    required this.onDelete,
    required this.onCopyCode,
  });

  final RoomDetails room;
  final bool busy;
  final VoidCallback onJoin;
  final VoidCallback onLeave;
  final VoidCallback onDelete;
  final VoidCallback? onCopyCode;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xfafbf8f0),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            const Icon(Icons.groups_2_rounded, color: AppColors.purple),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${room.memberCount} ${room.memberCount == 1 ? 'participant' : 'participants'} · ${room.isPrivate ? 'Private' : 'Public'}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            if (busy)
              const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else if (!room.isMember)
              FilledButton(onPressed: onJoin, child: const Text('Join'))
            else if (room.isOwner) ...[
              if (onCopyCode != null)
                IconButton(
                  tooltip: 'Room invite code',
                  onPressed: onCopyCode,
                  icon: const Icon(Icons.key_rounded),
                ),
              IconButton(
                tooltip: 'Delete room',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ] else
              TextButton(onPressed: onLeave, child: const Text('Leave')),
          ]),
        ),
      );
}

class _CameraControls extends StatelessWidget {
  const _CameraControls({
    required this.count,
    required this.perspective,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
    required this.onPerspective,
    required this.onHide,
  });

  final int count;
  final bool perspective;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;
  final VoidCallback onPerspective;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xfafbf8f0),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(children: [
            const SizedBox(width: 8),
            const Icon(Icons.pan_tool_alt_rounded, size: 17),
            const SizedBox(width: 6),
            const Expanded(
                child: Text('Drag to move · Pinch to zoom',
                    style: TextStyle(fontSize: 11))),
            Text('$count here',
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
            IconButton(onPressed: onZoomOut, icon: const Icon(Icons.remove)),
            IconButton(onPressed: onZoomIn, icon: const Icon(Icons.add)),
            IconButton(
              tooltip: perspective ? 'Return to front view' : 'Change view',
              onPressed: onPerspective,
              icon: const Icon(Icons.flip_camera_android_outlined),
            ),
            IconButton(
                tooltip: 'Reset view',
                onPressed: onReset,
                icon: const Icon(Icons.center_focus_strong_outlined)),
            IconButton(
                tooltip: 'Hide controls',
                onPressed: onHide,
                icon: const Icon(Icons.visibility_off_outlined)),
          ]),
        ),
      );
}

class _RoomError extends StatelessWidget {
  const _RoomError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.meeting_room_outlined, size: 48),
            const SizedBox(height: 12),
            const Text('Could not enter this room'),
            Text(message, textAlign: TextAlign.center),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ]),
        ),
      );
}

String _initial(String name) => name.isEmpty ? '?' : name[0].toUpperCase();

class _StudyRoomPainter extends CustomPainter {
  const _StudyRoomPainter({required this.alternate});
  final bool alternate;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (alternate) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final room = Rect.fromLTWH(24, 24, size.width - 48, size.height - 48);
    final wall = Paint()..color = const Color(0xffefe3d1);
    final floor = Paint()..color = const Color(0xffbb9470);
    final ink = Paint()..color = const Color(0xff76583e);
    final glass = Paint()..color = const Color(0xffb9d8d0);
    canvas.drawRRect(
        RRect.fromRectAndRadius(room, const Radius.circular(28)), wall);
    final floorRect = Rect.fromLTWH(
        24, size.height * .57, size.width - 48, size.height * .43 - 24);
    canvas.drawRRect(
        RRect.fromRectAndRadius(floorRect, const Radius.circular(25)), floor);
    canvas.drawRect(const Rect.fromLTWH(64, 64, 230, 150), glass);
    canvas.drawRect(const Rect.fromLTWH(174, 64, 8, 150), ink);
    canvas.drawRect(const Rect.fromLTWH(64, 134, 230, 8), ink);

    // Shelves and book spines.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(790, 72, 210, 150), const Radius.circular(8)),
        ink);
    for (var shelf = 0; shelf < 3; shelf++) {
      final y = 91.0 + shelf * 42;
      canvas.drawRect(Rect.fromLTWH(802, y + 28, 186, 5),
          Paint()..color = const Color(0xffb98e61));
      for (var book = 0; book < 9; book++) {
        final x = 806.0 + book * 20;
        final color = [
          const Color(0xff668476),
          const Color(0xffc67e68),
          const Color(0xffe4c88f),
          const Color(0xff8b7da9),
        ][(book + shelf) % 4];
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, 15, 27), const Radius.circular(3)),
            Paint()..color = color);
      }
    }

    // Long communal desks with visible legs and warm pools of lamplight.
    for (var row = 0; row < 2; row++) {
      final y = 344.0 + row * 170;
      for (var column = 0; column < 4; column++) {
        final x = 74.0 + column * 244;
        final desk = Paint()..color = const Color(0xff76583e);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, 186, 24), const Radius.circular(9)),
            desk);
        canvas.drawRect(Rect.fromLTWH(x + 15, y + 20, 9, 68), ink);
        canvas.drawRect(Rect.fromLTWH(x + 162, y + 20, 9, 68), ink);
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x + 70, y - 18, 49, 10),
                const Radius.circular(4)),
            Paint()..color = const Color(0xff32444a));
        canvas.drawCircle(Offset(x + 145, y - 34), 17,
            Paint()..color = const Color(0xffe9c889).withValues(alpha: .62));
        canvas.drawLine(
            Offset(x + 145, y - 19),
            Offset(x + 145, y - 2),
            Paint()
              ..color = const Color(0xff5f4c3a)
              ..strokeWidth = 4);
      }
    }

    // Two leafy plants add depth without external image assets.
    for (final base in [const Offset(48, 554), const Offset(1012, 554)]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(base.dx, base.dy, 44, 48),
              const Radius.circular(8)),
          Paint()..color = const Color(0xffbd8064));
      for (var leaf = 0; leaf < 5; leaf++) {
        final direction = leaf - 2.0;
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(base.dx + 22 + direction * 11,
                    base.dy - 18 - (2 - direction.abs()) * 10),
                width: 16,
                height: 38),
            Paint()..color = const Color(0xff5b8065));
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StudyRoomPainter oldDelegate) =>
      oldDelegate.alternate != alternate;
}
