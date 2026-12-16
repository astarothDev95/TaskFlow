import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/task.dart';
import '../viewmodel/task_list_viewmodel.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, this.taskId});

  final String? taskId;

  static const List<String> priorities = ['Alta', 'Media', 'Baja'];

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _priority = 'Media';
  DateTime? _dueDate;
  bool _initialized = false;
  bool _taskNotFound = false;
  Task? _editingTask;

  bool get _isEditing => widget.taskId != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    _initialized = true;
    if (!_isEditing) {
      return;
    }
    final id = int.tryParse(widget.taskId!);
    final viewModel = context.read<TaskListViewModel>();
    Task? found;
    if (id != null) {
      for (final task in viewModel.tasks) {
        if (task.id == id) {
          found = task;
          break;
        }
      }
    }
    if (found == null) {
      _taskNotFound = true;
      return;
    }
    _editingTask = found;
    _titleController.text = found.title;
    _descriptionController.text = found.description;
    _priority = TaskFormScreen.priorities.contains(found.priority)
        ? found.priority
        : 'Media';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'El título es obligatorio';
    }
    if (trimmed.length < 3) {
      return 'Mínimo 3 caracteres';
    }
    if (trimmed.length > 80) {
      return 'Máximo 80 caracteres';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length > 200) {
      return 'Máximo 200 caracteres';
    }
    return null;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final viewModel = context.read<TaskListViewModel>();
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    bool saved;
    if (_isEditing) {
      final task = _editingTask;
      if (task == null) {
        return;
      }
      saved = await viewModel.updateTask(
        task.copyWith(
          title: title,
          description: description,
          priority: _priority,
        ),
      );
    } else {
      saved = await viewModel.addTask(
        title,
        description: description,
        priority: _priority,
      );
    }
    if (!mounted) {
      return;
    }
    if (saved) {
      context.pop(true);
    } else {
      final fallback = _isEditing
          ? 'No se pudo actualizar la tarea'
          : 'No se pudo crear la tarea';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(viewModel.errorMessage ?? fallback)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<TaskListViewModel>().isSaving;

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Editar tarea' : 'Nueva tarea')),
      body: _taskNotFound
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
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Título'),
                    textInputAction: TextInputAction.next,
                    validator: _validateTitle,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                    validator: _validateDescription,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _priority,
                    decoration: const InputDecoration(labelText: 'Prioridad'),
                    items: TaskFormScreen.priorities
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _priority = value ?? 'Media'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: isSaving ? null : _pickDueDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      _dueDate == null
                          ? 'Fecha límite (opcional)'
                          : 'Fecha límite: ${_formatDate(_dueDate!)}',
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: isSaving ? null : _submit,
                    child: isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Guardar'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: isSaving ? null : () => context.pop(false),
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
    );
  }
}
