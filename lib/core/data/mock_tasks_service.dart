/// Modelo mock de tarefa. Alinhar com DTO do backend C# quando integrar.
class MockTask {
  const MockTask({
    required this.id,
    required this.title,
    this.dueTime,
    this.completed = false,
  });
  final String id;
  final String title;
  final String? dueTime;
  final bool completed;
}

/// Serviço mock de tarefas. Substituir por TasksRepository chamando API C#.
class MockTasksService {
  List<MockTask> _tasks = [
    const MockTask(id: '1', title: 'Escovar os dentes', dueTime: '08:00', completed: true),
    const MockTask(id: '2', title: 'Arrumar a cama', dueTime: '08:15', completed: false),
    const MockTask(id: '3', title: 'Ler 15 minutos', dueTime: '19:00', completed: false),
  ];

  List<MockTask> getTasks() => List.unmodifiable(_tasks);

  List<MockTask> toggleTask(String id) {
    _tasks = _tasks.map((t) => t.id == id ? MockTask(id: t.id, title: t.title, dueTime: t.dueTime, completed: !t.completed) : t).toList();
    return _tasks;
  }
}
