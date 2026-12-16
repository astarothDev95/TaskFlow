import 'package:flutter/material.dart';

import '../viewmodel/task_list_viewmodel.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TaskListViewModel _viewModel = TaskListViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TaskFlow')),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          switch (_viewModel.status) {
            case TaskListStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case TaskListStatus.empty:
              return const Center(child: Text('No hay tareas'));
            case TaskListStatus.error:
              return const Center(
                child: Text('No se pudieron cargar las tareas'),
              );
            case TaskListStatus.loaded:
              return ListView.builder(
                itemCount: _viewModel.tasks.length,
                itemBuilder: (context, index) {
                  final task = _viewModel.tasks[index];
                  return CheckboxListTile(
                    key: ValueKey(task.id),
                    title: Text(task.title),
                    value: task.completed,
                    onChanged: (_) => _viewModel.toggle(task.id),
                  );
                },
              );
          }
        },
      ),
    );
  }
}
