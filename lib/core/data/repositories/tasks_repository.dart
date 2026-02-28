/// Contrato do repositório de tarefas.
/// Implementar com chamadas HTTP ao backend C# (ex.: GET /tasks, PATCH /tasks/:id).
abstract class TasksRepository {
  Future<List<dynamic>> getTasks();
  Future<void> toggleTask(String id);
}
