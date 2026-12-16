import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../viewmodel/task_list_viewmodel.dart';
import 'task_summary_panel.dart';

class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key, required this.viewModel});

  final TaskListViewModel viewModel;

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
    return Scaffold(
      appBar: AppBar(title: const Text('TaskFlow')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openCreateForm(context),
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          switch (viewModel.status) {
            case TaskListStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case TaskListStatus.empty:
              return const Center(child: Text('No hay tareas'));
            case TaskListStatus.error:
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      viewModel.errorMessage ??
                          'No se pudieron cargar las tareas',
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: viewModel.load,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              );
            case TaskListStatus.loaded:
              return Column(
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
                        return CheckboxListTile(
                          key: ValueKey(task.id),
                          title: _TappableTaskTitle(
                            task.title,
                            onTap: () => context.push('/task/${task.id}'),
                          ),
                          value: task.completed,
                          onChanged: (_) => viewModel.toggle(task.id),
                        );
                      },
                    ),
                  ),
                ],
              );
          }
        },
      ),
    );
  }
}

/// Text that makes the task row navigate to its detail screen when tapped.
class _TappableTaskTitle extends Text {
  const _TappableTaskTitle(super.data, {required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(width: double.infinity, child: super.build(context)),
    );
  }
}
