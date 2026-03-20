import '../api/api_dtos.dart';

/// Contrato do repositório de mensagens (template para Mensagem do Dia).
abstract class MessagesRepository {
  Future<List<MessageDto>> getAll();
  Future<MessageDto?> getById(String id);
  Future<MessageDto?> getRandom();
  Future<MessageDto?> getNext(String currentId);
  Future<MessageDto?> create(CreateMessageRequest request);
  Future<MessageDto?> update(String id, UpdateMessageRequest request);
  Future<void> delete(String id);
  /// Garante 5 mensagens padrão (versículos) quando a lista estiver vazia.
  Future<void> ensureDefaultMessages();
}
