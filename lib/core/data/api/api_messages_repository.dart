import 'dart:convert';

import '../../network/api_client.dart' show ApiClient, ApiException;
import '../../network/auth_storage.dart';
import 'api_dtos.dart';
import '../repositories/messages_repository.dart';
import '../default_messages.dart';

class ApiMessagesRepository implements MessagesRepository {
  final ApiClient _client = ApiClient.instance;

  @override
  Future<List<MessageDto>> getAll() async {
    final res = await _client.get('/messages');
    if (res.statusCode != 200) return [];
    try {
      final decoded = jsonDecode(res.body);
      List<dynamic> list;
      if (decoded is List) {
        list = decoded;
      } else if (decoded is Map<String, dynamic>) {
        list = decoded['data'] as List<dynamic>? ??
            decoded['Data'] as List<dynamic>? ??
            decoded['items'] as List<dynamic>? ??
            [];
      } else {
        list = [];
      }
      return list.map((e) => MessageDto.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<MessageDto?> getById(String id) async {
    final res = await _client.get('/messages/$id');
    if (res.statusCode != 200) return null;
    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>?;
      return json != null ? MessageDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _unwrapSingle(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'] ?? decoded['Data'];
      if (data is Map<String, dynamic>) return data;
      return decoded;
    }
    return null;
  }

  @override
  Future<MessageDto?> getRandom() async {
    final res = await _client.get('/message/random');
    if (res.statusCode != 200) return null;
    try {
      final decoded = jsonDecode(res.body);
      final json = _unwrapSingle(decoded);
      return json != null ? MessageDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<MessageDto?> getNext(String currentId) async {
    final res = await _client.get('/message/next', queryParameters: {'currentId': currentId});
    if (res.statusCode != 200) return null;
    try {
      final decoded = jsonDecode(res.body);
      final json = _unwrapSingle(decoded);
      return json != null ? MessageDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<MessageDto?> create(CreateMessageRequest request) async {
    final res = await _client.post('/messages', body: request.toJson());
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>?;
      return json != null ? MessageDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<MessageDto?> update(String id, UpdateMessageRequest request) async {
    final res = await _client.put('/messages/$id', body: request.toJson());
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>?;
      return json != null ? MessageDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(String id) async {
    final res = await _client.delete('/messages/$id');
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    throw ApiException(res.statusCode, res.body);
  }

  /// Garante que existam as 5 mensagens padrão (versículos). Se a API retornar vazia, cria-as.
  Future<void> ensureDefaultMessages() async {
    final list = await getAll();
    if (list.isNotEmpty) return;
    for (final msg in DefaultMessages.verses) {
      await create(CreateMessageRequest(
        text: msg.text,
        reference: msg.reference,
        isDefault: msg.isDefault,
      ));
    }
  }
}
