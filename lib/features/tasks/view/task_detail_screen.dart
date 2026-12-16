import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/task.dart';
import '../viewmodel/task_list_viewmodel.dart';

class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({
    super.key,
    required this.viewModel,
    required this.taskId,
  });

  final TaskListViewModel viewModel;
  final String taskId;

  Task? _findTask() {
    final id = int.tryParse(taskId);
    if (id == null) {
      return null;
    }
    for (final task in viewModel.tasks) {
      if (task.id == id) {
        return task;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de tarea')),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final task = _findTask();
          if (task == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Tarea no encontrada'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.pop(),
                    child: const Text('Volver al listado'),
                  ),
                ],
              ),
            );
          }
          final statusLabel = task.completed ? 'completada' : 'pendiente';
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  task.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(task.description),
                ],
                const SizedBox(height: 16),
                Text('Prioridad: ${task.priority}'),
                const SizedBox(height: 8),
                Text('Estado: $statusLabel'),
                const SizedBox(height: 8),
                Text('Usuario: ${task.userId}'),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => viewModel.toggle(task.id),
                  child: Text(
                    task.completed
                        ? 'Marcar como pendiente'
                        : 'Marcar como completada',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.pop(),
                  child: const Text('Volver al listado'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
