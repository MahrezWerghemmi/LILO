import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/study_controller.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/api_client.dart';
import '../../models/study_task.dart';
import '../../widgets/lilo_ui.dart';

class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  Future<void> _editTask(
    BuildContext context,
    WidgetRef ref, {
    StudyTask? task,
  }) async {
    final title = TextEditingController(text: task?.title ?? '');
    final description = TextEditingController(text: task?.description ?? '');
    DateTime? dueDate = task?.dueDate;
    var priority = task?.priority ?? 'medium';
    final draft = await showDialog<_TaskDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(task == null ? 'Add a task' : 'Edit task'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: title,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Task title'),
              ),
              TextField(
                controller: description,
                maxLength: 500,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
              DropdownButtonFormField<String>(
                initialValue: priority,
                decoration: const InputDecoration(labelText: 'Priority'),
                items: const [
                  DropdownMenuItem(value: 'low', child: Text('Low')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'high', child: Text('High')),
                ],
                onChanged: (value) =>
                    setDialogState(() => priority = value ?? 'medium'),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: Text(dueDate == null
                        ? 'No deadline'
                        : 'Due ${_formatDate(dueDate!)}')),
                TextButton(
                  onPressed: () async {
                    final value = await showDatePicker(
                      context: context,
                      initialDate: dueDate ?? DateTime.now(),
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 3650)),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (value != null) setDialogState(() => dueDate = value);
                  },
                  child: const Text('Choose'),
                ),
                if (dueDate != null)
                  IconButton(
                    tooltip: 'Clear deadline',
                    onPressed: () => setDialogState(() => dueDate = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ]),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isNotEmpty) {
                  Navigator.pop(
                    dialogContext,
                    _TaskDraft(
                      title: title.text.trim(),
                      description: description.text.trim(),
                      dueDate: dueDate,
                      priority: priority,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    description.dispose();
    if (draft == null || !context.mounted) return;
    if (task != null &&
        draft.title == task.title &&
        draft.description == task.description &&
        draft.priority == task.priority &&
        _sameCalendarDate(draft.dueDate, task.dueDate)) {
      return;
    }
    try {
      final api = await ApiClient.fromStoredSession();
      if (task == null) {
        await api.createTask(
          title: draft.title,
          description: draft.description,
          dueDate: draft.dueDate,
          priority: draft.priority,
        );
      } else {
        await api.updateTask(
          task,
          isCompleted: task.isCompleted,
          title: draft.title,
          description: draft.description,
          dueDate: draft.dueDate,
          priority: draft.priority,
          clearDueDate: draft.dueDate == null,
        );
      }
      ref.invalidate(tasksProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save task: $error')));
      }
    }
  }

  Future<void> _toggleTask(BuildContext context, WidgetRef ref, StudyTask task,
      bool completed) async {
    try {
      final api = await ApiClient.fromStoredSession();
      await api.updateTask(task, isCompleted: completed);
      ref.invalidate(tasksProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not update task: $error')));
      }
    }
  }

  Future<void> _deleteTask(
      BuildContext context, WidgetRef ref, StudyTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this task?'),
        content: Text('“${task.title}” will be removed from your planner.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final api = await ApiClient.fromStoredSession();
      await api.deleteTask(task.id);
      ref.invalidate(tasksProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not delete task: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(tasksProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('todayPlan'),
            style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
              tooltip: 'Refresh',
              onPressed: () => ref.invalidate(tasksProvider),
              icon: const Icon(Icons.refresh_rounded)),
          IconButton(
              tooltip: 'Add task',
              onPressed: () => _editTask(context, ref),
              icon: const Icon(Icons.add_circle_outline_rounded)),
        ],
      ),
      body: tasks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 42),
              const SizedBox(height: 10),
              const Text('Planner could not be loaded',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(error.toString(), textAlign: TextAlign.center),
              TextButton(
                  onPressed: () => ref.invalidate(tasksProvider),
                  child: const Text('Try again')),
            ]),
          ),
        ),
        data: (items) => items.isEmpty
            ? _EmptyPlanner(onAdd: () => _editTask(context, ref))
            : _TaskList(
                tasks: items,
                onToggle: (task, value) =>
                    _toggleTask(context, ref, task, value),
                onEdit: (task) => _editTask(context, ref, task: task),
                onDelete: (task) => _deleteTask(context, ref, task),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editTask(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('add')),
      ),
    );
  }
}

class _TaskList extends StatelessWidget {
  const _TaskList(
      {required this.tasks,
      required this.onToggle,
      required this.onEdit,
      required this.onDelete});
  final List<StudyTask> tasks;
  final void Function(StudyTask, bool) onToggle;
  final ValueChanged<StudyTask> onEdit;
  final ValueChanged<StudyTask> onDelete;

  @override
  Widget build(BuildContext context) {
    final completedCount = tasks.where((task) => task.isCompleted).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      children: [
        LiloCard(
          color: AppColors.lavender,
          child: Row(children: [
            const Text('🗓️', style: TextStyle(fontSize: 34)),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(DateTime.now().toLocal().toString().split(' ').first,
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: AppColors.purpleDark,
                          letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(
                      '$completedCount / ${tasks.length} ${context.tr('done')}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900)),
                ])),
            const Icon(Icons.auto_awesome, color: AppColors.purple),
          ]),
        ),
        const SizedBox(height: 22),
        SectionHeading(context.tr('upNext')),
        const SizedBox(height: 8),
        for (final task in tasks)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              leading: Checkbox(
                value: task.isCompleted,
                onChanged: (value) => onToggle(task, value ?? false),
                activeColor: AppColors.green,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6)),
              ),
              title: Text(
                task.title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  decoration:
                      task.isCompleted ? TextDecoration.lineThrough : null,
                  color: task.isCompleted ? AppColors.muted : null,
                ),
              ),
              subtitle: Text(
                [
                  if (task.dueDate != null) 'Due ${_formatDate(task.dueDate!)}',
                  task.priority.toUpperCase()
                ].join(' · '),
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
              onTap: () => onEdit(task),
              trailing: PopupMenuButton<String>(
                onSelected: (value) =>
                    value == 'delete' ? onDelete(task) : onEdit(task),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyPlanner extends StatelessWidget {
  const _EmptyPlanner({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.event_note_rounded,
                size: 54, color: AppColors.purple),
            const SizedBox(height: 14),
            const Text('Your planner is clear',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text(
                'Add a task and give your next study session a direction.',
                textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add a task')),
          ]),
        ),
      );
}

class _TaskDraft {
  const _TaskDraft(
      {required this.title,
      required this.description,
      required this.dueDate,
      required this.priority});
  final String title;
  final String description;
  final DateTime? dueDate;
  final String priority;
}

String _formatDate(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

bool _sameCalendarDate(DateTime? first, DateTime? second) => first == null
    ? second == null
    : second != null &&
        first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
