import '../api/api_dtos.dart';

/// Contrato do repositório de tarefas (por child).
abstract class TasksRepository {
  Future<List<TaskDto>> getTasks();
  Future<List<TaskDto>> getTasksByDay(DateTime date);
  /// Tarefas do dia com contadores (totalTasks, completedCount, points). Usar na tela principal.
  Future<TasksByDayDto?> getTasksByDayResult(DateTime date);
  Future<TaskDto?> createTask(CreateTaskRequest request);
  Future<void> completeTask(String taskId, DateTime date);
  Future<void> updateTask(String taskId, CreateTaskRequest request);
  Future<void> deleteTask(String taskId);
  /// Reordena persistindo no backend: [tasksInNewOrder] já na ordem desejada; envia PUT com sortOrder 0,1,2...
  Future<void> reorderTasks(String childId, List<TaskDto> tasksInNewOrder);
}
