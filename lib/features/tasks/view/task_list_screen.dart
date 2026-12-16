import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../viewmodel/task_list_viewmodel.dart';
import 'task_card.dart';
import 'task_summary_panel.dart';

class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key});

  Future<void> _openCreateForm(BuildContext context) async {
    final created = await context.push<bool>('/new');
    if (!context.mounted || created != true) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Tarea creada')));
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskListViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('TaskFlow')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openCreateForm(context),
        child: const Icon(Icons.add),
      ),
      body: switch (viewModel.status) {
        TaskListStatus.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        TaskListStatus.empty => const Center(child: Text('No hay tareas')),
        TaskListStatus.error => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                viewModel.errorMessage ?? 'No se pudieron cargar las tareas',
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: viewModel.load,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
        TaskListStatus.loaded => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TaskSummaryPanel(
                pendingCount: viewModel.pendingCount,
                completedToday: viewModel.completedToday,
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: viewModel.tasks.length,
                itemBuilder: (context, index) {
                  final task = viewModel.tasks[index];
                  return TaskCard(
                    key: ValueKey(task.id),
                    task: task,
                    onTap: () => context.push('/task/${task.id}'),
                    onToggle: () => viewModel.toggle(task.id),
                  );
                },
              ),
            ),
          ],
        ),
      },
    );
  }
}
