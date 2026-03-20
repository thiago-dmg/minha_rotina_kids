import '../config/env.dart';
import '../config/env_platform_io.dart'
    if (dart.library.html) '../config/env_platform_stub.dart' as env_platform;

/// URLs públicas de storage (wwwroot/storage) servidas via UseStaticFiles.
///
/// Convenção com o backend:
/// - TTS: {base}/storage/tts/{file}.mp3
/// - Avatar: {base}/storage/avatars/{userId}/avatar (sem extensão)
///
/// O backend pode retornar path relativo (ex.: /storage/avatars/xyz/avatar.png)
/// ou URL completa; use [resolve] ou [ApiClient.resolveImageUrl] para normalizar.
class StorageUrls {
  StorageUrls._();

  static String get _origin {
    final base = env_platform.resolveApiBaseUrl(Env.apiBaseUrl);
    return Uri.parse(base).origin;
  }

  /// URL base do storage (ex.: https://minharotina-api-....azurewebsites.net).
  static String get storageBase => _origin;

  /// Monta URL do áudio TTS: {base}/storage/tts/{filename}.mp3
  static String tts(String filename) {
    final name = filename.startsWith('storage/') ? filename : 'storage/tts/$filename';
    return '$_origin/${name.startsWith('/') ? name.substring(1) : name}';
  }

  /// Monta URL do avatar: {base}/storage/avatars/{userId}/avatar
  static String avatar(String userId) {
    return '$_origin/storage/avatars/$userId/avatar';
  }

  /// Converte path relativo ou absoluto em URL completa (mesma lógica de resolveImageUrl).
  static String resolve(String pathOrUrl) {
    if (pathOrUrl.isEmpty) return pathOrUrl;
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return env_platform.resolveApiBaseUrl(pathOrUrl);
    }
    return pathOrUrl.startsWith('/') ? '$_origin$pathOrUrl' : '$_origin/$pathOrUrl';
  }
}
