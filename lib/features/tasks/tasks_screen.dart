import 'package:flutter/material.dart';

import '../../core/data/mock_tasks_service.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final MockTasksService _service = MockTasksService();
  late List<MockTask> _tasks;

  @override
  void initState() {
    super.initState();
    _tasks = _service.getTasks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tarefas')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _tasks.length,
        itemBuilder: (context, index) {
          final task = _tasks[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: CheckboxListTile(
              value: task.completed,
              onChanged: (value) {
                setState(() {
                  _tasks = _service.toggleTask(task.id);
                });
              },
              title: Text(
                task.title,
                style: task.completed
                    ? TextStyle(decoration: TextDecoration.lineThrough, color: Theme.of(context).colorScheme.outline)
                    : null,
              ),
              subtitle: task.dueTime != null ? Text(task.dueTime!) : null,
            ),
          );
        },
      ),
    );
  }
}
