import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../network/api_client.dart';
import '../../network/auth_storage.dart';
import '../../state/current_child.dart';
import '../api/api_dtos.dart';
import '../repositories/children_repository.dart';

class ApiChildrenRepository implements ChildrenRepository {
  final ApiClient _client = ApiClient.instance;

  @override
  Future<ChildDto?> getMyChild({String? token}) async {
    final list = await _fetchChildrenFromPath('/children/me', token: token);
    return list.isNotEmpty ? list.first : null;
  }

  /// API: apenas GET /children/me (o backend não expõe GET /children).
  @override
  Future<List<ChildDto>> getChildren() async {
    return _fetchChildrenFromPath('/children/me');
  }

  Future<List<ChildDto>> _fetchChildrenFromPath(String path, {String? token}) async {
    final res = await _client.get(path, tokenOverride: token);
    if (kDebugMode) {
      final bodyPreview = res.body.length > 200 ? '${res.body.substring(0, 200)}...' : res.body;
      debugPrint('[Child] GET $path -> ${res.statusCode} bodyLen=${res.body.length} body=$bodyPreview');
    }
    if (res.statusCode != 200) return [];
    try {
      final decoded = jsonDecode(res.body);
      final Map<String, dynamic>? json = _extractChildJson(decoded);
      if (json != null) {
        final child = ChildDto.fromJson(json);
        if (kDebugMode) debugPrint('[Child] parsed name=${child.name} id=${child.id} avatarUrl=${child.avatarUrl != null}');
        return [child];
      }
      if (decoded is List && decoded.isNotEmpty) {
        final out = <ChildDto>[];
        for (final e in decoded) {
          final map = _extractChildJson(e);
          if (map != null) out.add(ChildDto.fromJson(map));
        }
        return out;
      }
    } catch (e, st) {
      if (kDebugMode) debugPrint('[Child] parse error: $e\n$st');
    }
    return [];
  }

  /// API espera [FromForm]; envia multipart como no createChildWithAvatar.
  @override
  Future<ChildDto?> createChild(String name, int age) async {
    final birthYear = DateTime.now().year - age;
    final birthDate = '$birthYear-01-01';
    return createChildWithAvatar(name, birthDate);
  }

  @override
  Future<ChildDto?> createChildWithBirthDate(String name, String birthDate) async {
    return createChildWithAvatar(name, birthDate);
  }

  static String _errorMessageFromResponse(String body) {
    if (body.trim().isEmpty) return 'Erro ao comunicar com o servidor.';
    try {
      final map = jsonDecode(body) as Map<String, dynamic>?;
      if (map != null) {
        final msg = map['message'] as String? ?? map['Message'] as String? ?? map['title'] as String? ?? map['Title'] as String?;
        if (msg != null && msg.isNotEmpty) return msg;
      }
    } catch (_) {}
    return body.length > 200 ? '${body.substring(0, 200)}...' : body;
  }

  static String _safeAvatarFilename(String? imageFilename) {
    if (imageFilename == null || imageFilename.isEmpty) return 'avatar.jpg';
    if (!imageFilename.contains('.')) return 'avatar.jpg';
    final ext = imageFilename.split('.').last.toLowerCase();
    if (ext.length > 4 || !RegExp(r'^[a-z0-9]+$').hasMatch(ext)) return 'avatar.jpg';
    return imageFilename;
  }

  @override
  Future<ChildDto?> createChildWithAvatar(String name, String birthDate, {List<int>? imageBytes, String? imageFilename}) async {
    final res = await _client.postMultipart(
      '/children',
      name: name,
      birthDate: birthDate,
      imageBytes: imageBytes,
      imageFilename: imageBytes != null && imageBytes.isNotEmpty ? _safeAvatarFilename(imageFilename) : null,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, _errorMessageFromResponse(res.body));
    }
    try {
      final body = res.body.trim();
      if (body.isEmpty) return null;
      final decoded = jsonDecode(body);
      final Map<String, dynamic>? json = _extractChildJson(decoded);
      if (json != null) {
        final child = ChildDto.fromJson(json);
        await AuthStorage.setSelectedChildId(child.id);
        setCurrentChild(child);
        return child;
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      return null;
    }
    return null;
  }

  static Map<String, dynamic>? _extractChildJson(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      if (decoded.containsKey('id') || decoded.containsKey('Id')) return decoded;
      for (final key in ['data', 'Data', 'value', 'Value', 'result', 'Result', 'item', 'Item']) {
        final inner = decoded[key];
        if (inner is Map<String, dynamic>) return inner;
        if (inner is Map) return Map<String, dynamic>.from(inner as Map);
      }
    }
    if (decoded is List && decoded.isNotEmpty) {
      final first = decoded.first;
      if (first is Map<String, dynamic>) return first;
      if (first is Map) return Map<String, dynamic>.from(first as Map);
    }
    if (decoded is Map) return Map<String, dynamic>.from(decoded as Map);
    return null;
  }

  @override
  Future<ChildDto?> updateChildWithAvatar(String name, String birthDate, {List<int>? imageBytes, String? imageFilename}) async {
    final res = await _client.putMultipart(
      '/children',
      name: name,
      birthDate: birthDate,
      imageBytes: imageBytes,
      imageFilename: imageBytes != null && imageBytes.isNotEmpty ? _safeAvatarFilename(imageFilename) : null,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, _errorMessageFromResponse(res.body));
    }
    try {
      final body = res.body.trim();
      if (body.isEmpty) return null;
      final decoded = jsonDecode(body);
      final Map<String, dynamic>? json = _extractChildJson(decoded);
      if (json != null) {
        final child = ChildDto.fromJson(json);
        setCurrentChild(child);
        return child;
      }
    } catch (e) {
      if (e is ApiException) rethrow;
    }
    return null;
  }
}
