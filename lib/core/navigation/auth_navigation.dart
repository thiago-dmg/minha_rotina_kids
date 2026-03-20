import 'package:flutter/material.dart';

import '../constants/app_routes.dart';
import '../network/auth_storage.dart';
import '../widgets/widgets.dart';

/// Argumento passado para a tela de login quando o usuário veio da engrenagem.
/// Após login com sucesso, o app deve abrir Configurações em vez da Home.
const String loginReturnToSettings = 'settings';

/// Navegação que exige login para abrir Configurações.
class AuthNavigation {
  AuthNavigation._();

  /// Só abre Configurações se houver token. Sem token, abre Login; após sucesso abre Settings.
  static Future<void> openSettingsOrLogin(BuildContext context) async {
    final token = await AuthStorage.getToken();
    if (token == null || token.isEmpty) {
      final result = await Navigator.pushNamed(
        context,
        AppRoutes.login,
        arguments: loginReturnToSettings,
      );
      if (!context.mounted) return;
      if (result == true) {
        Navigator.pushNamed(context, AppRoutes.settings);
      }
    } else {
      if (!context.mounted) return;
      final verified = await showAdultVerification(context);
      if (!context.mounted) return;
      if (verified == true) {
        Navigator.pushNamed(context, AppRoutes.settings);
      }
    }
  }
}
