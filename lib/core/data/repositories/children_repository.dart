/// Contrato do repositório de crianças.
/// Implementar com chamadas HTTP ao backend C# (ex.: GET /children, POST /children).
abstract class ChildrenRepository {
  Future<List<dynamic>> getChildren();
  Future<void> createChild(String name, int age);
}
