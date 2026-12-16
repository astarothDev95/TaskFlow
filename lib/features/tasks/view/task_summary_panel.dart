import 'package:flutter/material.dart';

import '../viewmodel/task_list_viewmodel.dart';

class TaskSummaryPanel extends StatelessWidget {
  const TaskSummaryPanel({
    super.key,
    required this.pendingCount,
    required this.completedToday,
  });

  final int pendingCount;
  final int completedToday;

  String get _statusMessage => pendingCount == 0
      ? '¡Excelente! No tienes tareas pendientes.'
      : 'Aún tienes tareas por organizar.';

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.pending_actions),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tareas pendientes: $pendingCount'),
                  const SizedBox(height: 4),
                  Text(_statusMessage),
                  const SizedBox(height: 4),
                  Text(
                    'Completadas hoy: $completedToday de '
                    '${TaskListViewModel.dailyGoal}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
