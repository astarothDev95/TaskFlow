enum TaskFailureKind { network, timeout, server, parse }

class TaskFailure implements Exception {
  const TaskFailure(this.message, {this.kind = TaskFailureKind.network});

  final String message;
  final TaskFailureKind kind;

  @override
  String toString() => message;
}
