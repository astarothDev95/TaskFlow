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
}
