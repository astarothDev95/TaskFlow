import 'package:flutter/material.dart';

import '../data/task_repository.dart';
import '../viewmodel/task_list_viewmodel.dart';
import 'task_form_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key, required this.repository});

  final TaskRepository repository;

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  late final TaskListViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = TaskListViewModel(widget.repository);
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TaskFormScreen(viewModel: _viewModel),
      ),
    );
    if (!mounted || created != true) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tarea creada')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TaskFlow')),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateForm,
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          switch (_viewModel.status) {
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
                      _viewModel.errorMessage ??
                          'No se pudieron cargar las tareas',
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _viewModel.load,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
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
