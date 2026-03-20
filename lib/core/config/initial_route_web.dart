import 'dart:html' as html;

/// No web, a rota inicial vem da URL (ex.: /reset-password?token=xxx).
String getInitialRouteFromPlatform() {
  final path = html.window.location.pathname ?? '';
  return path.isEmpty ? '/' : path;
}

String? getResetPasswordTokenFromUri() {
  return Uri.parse(html.window.location.href).queryParameters['token'];
}

String? getLoginSuccessArgument() {
  return Uri.parse(html.window.location.href).queryParameters['verified'] == '1'
      ? 'email_verified'
      : null;
}

/// Para rota /confirm-email?verified=1 (link de confirmação de e-mail).
Map<String, dynamic>? getConfirmEmailInitialArgs() {
  final q = Uri.parse(html.window.location.href).queryParameters;
  if (q['verified'] == '1') {
    return {'verified': true, 'email': q['email']};
  }
  return null;
}
