import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/data/task.dart';

void main() {
  test('Task.fromJson maps id, title and completed', () {
    final task = Task.fromJson({
      'id': 7,
      'userId': 1,
      'title': 'Comprar pan',
      'completed': true,
    });

    expect(task.id, 7);
    expect(task.title, 'Comprar pan');
    expect(task.completed, isTrue);
  });

  test('Task.fromJson maps an incomplete task', () {
    final task = Task.fromJson({
      'id': 8,
      'title': 'Llamar al médico',
      'completed': false,
    });

    expect(task.id, 8);
    expect(task.title, 'Llamar al médico');
    expect(task.completed, isFalse);
  });

  test('Task defaults description to empty and priority to Media', () {
    const task = Task(id: 1, title: 'Comprar pan');

    expect(task.description, '');
    expect(task.priority, 'Media');
  });

  test('Task.fromJson maps description and priority when provided', () {
    final task = Task.fromJson({
      'id': 9,
      'title': 'Preparar la entrega',
      'completed': false,
      'description': 'Revisar el checklist',
      'priority': 'Alta',
    });

    expect(task.description, 'Revisar el checklist');
    expect(task.priority, 'Alta');
  });

  test('Task.fromJson falls back when description/priority are absent', () {
    final task = Task.fromJson({
      'id': 10,
      'title': 'Hacer la compra',
      'completed': false,
    });

    expect(task.description, '');
    expect(task.priority, 'Media');
  });

  test(
    'Task.fromJson falls back when description/priority are not strings',
    () {
      final task = Task.fromJson({
        'id': 11,
        'title': 'Hacer la compra',
        'completed': false,
        'description': 42,
        'priority': null,
      });

      expect(task.description, '');
      expect(task.priority, 'Media');
    },
  );

  test('Task.copyWith updates description and priority', () {
    const task = Task(
      id: 1,
      title: 'Comprar pan',
      description: 'Ir al mercado',
      priority: 'Baja',
    );

    final updated = task.copyWith(
      description: 'Ir al supermercado',
      priority: 'Alta',
    );

    expect(updated.id, 1);
    expect(updated.title, 'Comprar pan');
    expect(updated.description, 'Ir al supermercado');
    expect(updated.priority, 'Alta');
    expect(updated.completed, isFalse);
  });
}
