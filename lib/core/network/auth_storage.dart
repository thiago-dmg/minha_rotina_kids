import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/api_dtos.dart';

/// Armazena token e selectedChildId. Cache do child só é escrito pela API (create/update/get).
/// Sempre limpar com [clearAllUserData] no logout e antes do login.
class AuthStorage {
  AuthStorage._();
  static const _keyToken = 'auth_token';
  static const _keyChildId = 'selected_child_id';
  static const _keyCachedChild = 'cached_child';
  static const _keyRebuildMessageSeen = 'rebuild_message_seen';

  /// Token em memória: disponível na hora após setToken, sem depender do SharedPreferences.
  static String? _memoryToken;
  static DateTime? _tokenSetAt;

  /// ChildId em memória: após criar criança em Configurações, Tasks/Recompensas leem na hora.
  static String? _memoryChildId;

  /// Alias para [clearAllUserData]. Limpar no logout.
  static Future<void> clearAll() => clearAllUserData();

  /// Remove todos os dados do usuário (token, childId, cache). Chamar no logout.
  static Future<void> clearAllUserData() async {
    _memoryToken = null;
    _tokenSetAt = null;
    _memoryChildId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyChildId);
    await prefs.remove(_keyCachedChild);
  }

  /// Limpa só token e selectedChildId; mantém cache para fallback após login (mesmo usuário).
  static Future<void> clearTokenAndChildId() async {
    _memoryToken = null;
    _tokenSetAt = null;
    _memoryChildId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyChildId);
  }

  static Future<void> setToken(String? token) async {
    _memoryToken = token;
    _tokenSetAt = token != null ? DateTime.now() : null;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_keyToken);
    } else {
      await prefs.setString(_keyToken, token);
    }
  }

  static Future<String?> getToken() async {
    if (_memoryToken != null && _memoryToken!.isNotEmpty) return _memoryToken;
    final prefs = await SharedPreferences.getInstance();
    final fromPrefs = prefs.getString(_keyToken);
    if (fromPrefs != null && fromPrefs.isNotEmpty) _memoryToken = fromPrefs;
    return fromPrefs;
  }

  /// True se o token foi definido há menos de [within] (evita limpar token recém-setado em 401).
  static bool wasTokenSetRecently([Duration within = const Duration(seconds: 60)]) {
    if (_tokenSetAt == null) return false;
    return DateTime.now().difference(_tokenSetAt!) < within;
  }

  static Future<void> setSelectedChildId(String? childId) async {
    _memoryChildId = childId;
    final prefs = await SharedPreferences.getInstance();
    if (childId == null) {
      await prefs.remove(_keyChildId);
    } else {
      await prefs.setString(_keyChildId, childId);
    }
  }

  static Future<String?> getSelectedChildId() async {
    if (_memoryChildId != null && _memoryChildId!.isNotEmpty) return _memoryChildId;
    final prefs = await SharedPreferences.getInstance();
    final fromPrefs = prefs.getString(_keyChildId);
    if (fromPrefs != null && fromPrefs.isNotEmpty) _memoryChildId = fromPrefs;
    return fromPrefs;
  }

  static Future<void> setCachedChild(ChildDto? child) async {
    final prefs = await SharedPreferences.getInstance();
    if (child == null) {
      await prefs.remove(_keyCachedChild);
    } else {
      await prefs.setString(_keyCachedChild, jsonEncode(child.toJson()));
    }
  }

  static Future<ChildDto?> getCachedChild() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keyCachedChild);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>?;
      if (map == null) return null;
      return ChildDto.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  /// Mensagem de reconstrução do app (exibida uma vez na primeira abertura).
  static Future<bool> getRebuildMessageSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyRebuildMessageSeen) ?? false;
  }

  static Future<void> setRebuildMessageSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyRebuildMessageSeen, true);
  }
}
