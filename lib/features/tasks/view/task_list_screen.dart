import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/user_preferences_controller.dart';
import '../viewmodel/task_list_viewmodel.dart';
import 'task_card.dart';
import 'task_search_controls.dart';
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

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskListViewModel>();
    final preferences = context.watch<UserPreferencesController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('TaskFlow'),
        actions: [
          IconButton(
            tooltip: 'Actualizar tareas',
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            onPressed: viewModel.status == TaskListStatus.loading
                ? null
                : () => context.read<TaskListViewModel>().load(),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Configuración',
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva tarea'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Hola, ${preferences.name}'),
            ),
          ),
          Expanded(
            child: switch (viewModel.status) {
              TaskListStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              TaskListStatus.empty => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('No hay tareas'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<TaskListViewModel>().load(),
                      child: const Text('Actualizar'),
                    ),
                  ],
                ),
              ),
              TaskListStatus.error => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      viewModel.errorMessage ??
                          'No se pudieron cargar las tareas',
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<TaskListViewModel>().load(),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
              TaskListStatus.loaded => RefreshIndicator(
                onRefresh: () => context.read<TaskListViewModel>().load(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TaskSummaryPanel(
                          pendingCount: viewModel.pendingCount,
                          completedToday: viewModel.completedToday,
                        ),
                        const TaskSearchControls(),
                        if (viewModel.visibleTasks.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                              child: Text(
                                'No hay resultados para estos filtros.',
                              ),
                            ),
                          )
                        else
                          for (final task in viewModel.visibleTasks)
                            TaskCard(
                              key: ValueKey(task.id),
                              task: task,
                              onTap: () => context.push('/task/${task.id}'),
                              onToggle: () => _toggleTask(context, task.id),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}
