import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/user_preferences.dart';
import '../viewmodel/task_list_viewmodel.dart';

class TaskSearchControls extends StatefulWidget {
  const TaskSearchControls({super.key});

  @override
  State<TaskSearchControls> createState() => _TaskSearchControlsState();
}

class _TaskSearchControlsState extends State<TaskSearchControls> {
  late final TextEditingController _search;
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: context.read<TaskListViewModel>().query,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String _statusLabel(TaskStatusFilter filter) => switch (filter) {
    TaskStatusFilter.all => 'Todas',
    TaskStatusFilter.pending => 'Pendientes',
    TaskStatusFilter.completed => 'Completadas',
  };

  @override
  Widget build(BuildContext context) {
    final model = context.watch<TaskListViewModel>();
    if (!_searchFocus.hasFocus && _search.text != model.query) {
      _search.value = TextEditingValue(
        text: model.query,
        selection: TextSelection.collapsed(offset: model.query.length),
      );
    }
    final viewModel = context.read<TaskListViewModel>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            focusNode: _searchFocus,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Buscar por título o descripción',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: viewModel.setQuery,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final filter in TaskStatusFilter.values)
                ChoiceChip(
                  label: Text(_statusLabel(filter)),
                  selected: model.statusFilter == filter,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => viewModel.setStatusFilter(filter),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(64, 48),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: () {
                _search.clear();
                viewModel.clearFilters();
              },
              child: const Text('Limpiar filtros'),
            ),
          ),
        ],
      ),
    );
  }
}
