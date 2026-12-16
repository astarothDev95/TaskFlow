import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/features/tasks/domain/task.dart';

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

  test('Task.fromJson maps the local isCompleted field', () {
    final task = Task.fromJson({
      'id': 15,
      'title': 'Repasar apuntes',
      'isCompleted': true,
    });

    expect(task.completed, isTrue);
  });

  test('Task.fromJson defaults completed to false when not a bool', () {
    final task = Task.fromJson({
      'id': 16,
      'title': 'Repasar apuntes',
      'completed': 'sí',
    });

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

  test('Task defaults userId to 1', () {
    const task = Task(id: 1, title: 'Comprar pan');

    expect(task.userId, 1);
  });

  test('Task.fromJson maps userId when provided', () {
    final task = Task.fromJson({
      'id': 12,
      'userId': 3,
      'title': 'Preparar la entrega',
      'completed': false,
    });

    expect(task.userId, 3);
  });

  test('Task.fromJson falls back userId to 1 when absent or not an int', () {
    final absent = Task.fromJson({
      'id': 13,
      'title': 'Hacer la compra',
      'completed': false,
    });
    final wrongType = Task.fromJson({
      'id': 14,
      'userId': 'tres',
      'title': 'Hacer la compra',
      'completed': false,
    });

    expect(absent.userId, 1);
    expect(wrongType.userId, 1);
  });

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

  test('Task.copyWith updates userId and keeps it when omitted', () {
    const task = Task(id: 1, title: 'Comprar pan', userId: 2);

    final updated = task.copyWith(userId: 5);
    final kept = task.copyWith(title: 'Comprar leche');

    expect(updated.userId, 5);
    expect(kept.userId, 2);
  });
}
