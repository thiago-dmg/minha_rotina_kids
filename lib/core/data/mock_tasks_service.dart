import 'package:flutter/material.dart';

/// Modelo mock de tarefa. Alinhar com DTO do backend C# quando integrar.
class MockTask {
  const MockTask({
    required this.id,
    required this.title,
    this.dueTime,
    this.completed = false,
    this.points = 1,
    this.icon,
  });
  final String id;
  final String title;
  final String? dueTime;
  final bool completed;
  final int points;
  final IconData? icon;
}

/// Serviço mock de tarefas. Substituir por TasksRepository chamando API C#.
class MockTasksService {
  List<MockTask> _tasks = [
    const MockTask(id: '1', title: 'Acordar', dueTime: '07:00', points: 1, icon: Icons.wb_sunny_outlined),
    const MockTask(id: '2', title: 'Escovar os dentes', dueTime: '07:15', points: 1, icon: Icons.face_retouching_natural_outlined),
    const MockTask(id: '3', title: 'Tomar café', dueTime: '07:30', points: 1, icon: Icons.coffee_outlined),
    const MockTask(id: '4', title: 'Brincar', dueTime: '08:00', points: 1, icon: Icons.favorite_border),
    const MockTask(id: '5', title: 'Almoçar', dueTime: '12:00', points: 1, icon: Icons.restaurant_outlined),
  ];

  List<MockTask> getTasks() => List.unmodifiable(_tasks);

  List<MockTask> toggleTask(String id) {
    _tasks = _tasks.map((t) => t.id == id ? MockTask(id: t.id, title: t.title, dueTime: t.dueTime, completed: !t.completed, points: t.points, icon: t.icon) : t).toList();
    return _tasks;
  }

  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) newIndex -= 1;
    final item = _tasks.removeAt(oldIndex);
    _tasks.insert(newIndex, item);
  }

  /// Reordena a lista para bater com a ordem dos [orderedIds].
  void reorderByOrder(List<String> orderedIds) {
    final idToTask = {for (final t in _tasks) t.id: t};
    _tasks = orderedIds.map((id) => idToTask[id]).whereType<MockTask>().toList();
  }

  void addTask(MockTask task) {
    _tasks = [..._tasks, task];
  }
}
