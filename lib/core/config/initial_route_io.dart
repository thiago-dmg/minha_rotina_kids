import 'package:flutter/widgets.dart';

import '../constants/app_routes.dart';

/// Em mobile/desktop:
/// - Lançamento normal do app → Splash
/// - Abertura via deep link minharotinakids://... → tela de login
String getInitialRouteFromPlatform() {
  final initial = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  if (initial.startsWith('minharotinakids://')) {
    return AppRoutes.login;
  }
  return AppRoutes.splash;
}

String? getResetPasswordTokenFromUri() => null;

String? getLoginSuccessArgument() => null;

Map<String, dynamic>? getConfirmEmailInitialArgs() => null;
