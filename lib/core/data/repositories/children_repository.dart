import '../api/api_dtos.dart';

/// Contrato do repositório de crianças (vinculadas ao parent do token).
/// API: um filho por pai; GET /children/me, POST/PUT /children com multipart.
abstract class ChildrenRepository {
  /// Retorna o filho do pai logado (GET /api/v1/children/me). null se não existir ou erro.
  /// [token] opcional: usa este token em vez do storage (ex.: logo após login).
  Future<ChildDto?> getMyChild({String? token});

  Future<List<ChildDto>> getChildren();
  Future<ChildDto?> createChild(String name, int age);
  Future<ChildDto?> createChildWithBirthDate(String name, String birthDate);
  /// Cria child com nome, data de nascimento (yyyy-MM-dd) e opcionalmente foto.
  Future<ChildDto?> createChildWithAvatar(String name, String birthDate, {List<int>? imageBytes, String? imageFilename});
  /// Atualiza o filho do pai logado (nome, birthDate, avatar opcional).
  Future<ChildDto?> updateChildWithAvatar(String name, String birthDate, {List<int>? imageBytes, String? imageFilename});
}
