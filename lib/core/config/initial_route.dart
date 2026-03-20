import 'initial_route_io.dart' if (dart.library.html) 'initial_route_web.dart' as _ir;

String getInitialRouteFromPlatform() => _ir.getInitialRouteFromPlatform();

String? getResetPasswordTokenFromUri() => _ir.getResetPasswordTokenFromUri();

/// No web: retorna 'email_verified' se a URL tiver ?verified=1 (link de confirmação de e-mail).
String? getLoginSuccessArgument() => _ir.getLoginSuccessArgument();

/// No web: para rota /confirm-email, retorna {verified: true} se ?verified=1.
Map<String, dynamic>? getConfirmEmailInitialArgs() => _ir.getConfirmEmailInitialArgs();
