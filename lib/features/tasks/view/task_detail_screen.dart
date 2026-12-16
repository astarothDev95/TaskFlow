import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/task.dart';
import '../viewmodel/task_list_viewmodel.dart';

class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  Task? _findTask(TaskListViewModel viewModel) {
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

  Future<void> _editTask(BuildContext context, Task task) async {
    final updated = await context.push<bool>('/task/${task.id}/edit');
    if (!context.mounted || updated != true) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Tarea actualizada')));
  }

  Future<void> _toggleTask(BuildContext context, int id) async {
    final viewModel = context.read<TaskListViewModel>();
    final ok = await viewModel.toggle(id);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Tarea actualizada'
                : viewModel.errorMessage ?? 'No se pudo actualizar la tarea',
          ),
        ),
      );
  }

  Future<void> _deleteTask(BuildContext context, Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar tarea'),
        content: const Text('¿Eliminar esta tarea?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final viewModel = context.read<TaskListViewModel>();
    final ok = await viewModel.deleteTask(task.id);
    if (!context.mounted) {
      return;
    }
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Tarea eliminada')));
      context.pop();
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              viewModel.errorMessage ?? 'No se pudo eliminar la tarea',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskListViewModel>();
    final task = _findTask(viewModel);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de tarea')),
      body: task == null
          ? Center(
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
            )
          : SingleChildScrollView(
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
                  Text(
                    task.completed ? 'Estado: completada' : 'Estado: pendiente',
                  ),
                  const SizedBox(height: 8),
                  Text('Usuario: ${task.userId}'),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => _toggleTask(context, task.id),
                    child: Text(
                      task.completed
                          ? 'Marcar como pendiente'
                          : 'Marcar como completada',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _editTask(context, task),
                    child: const Text('Editar tarea'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _deleteTask(context, task),
                    child: const Text('Eliminar tarea'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => context.pop(),
                    child: const Text('Volver al listado'),
                  ),
                ],
              ),
            ),
    );
  }
}
