import 'task.dart';

class TaskRepository {
  Future<List<Task>> getTasks() async {
    return const [
      Task(id: 1, title: 'Estudiar Flutter'),
      Task(id: 2, title: 'Preparar la entrega'),
      Task(id: 3, title: 'Revisar el correo', completed: true),
      Task(id: 4, title: 'Hacer la compra'),
      Task(id: 5, title: 'Llamar al médico'),
    ];
  }
}
