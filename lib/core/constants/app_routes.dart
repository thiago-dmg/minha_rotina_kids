/// Rotas nomeadas do app. Centralizado para fácil manutenção e integração com deep links.
abstract class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String confirmEmail = '/confirm-email';
  static const String home = '/home';
  static const String childrenList = '/children';
  static const String createChild = '/children/create';
  static const String tasks = '/tasks';
  static const String rewards = '/rewards';
  static const String settings = '/settings';
  static const String support = '/support';
  static const String privacyPolicy = '/privacy-policy';
  static const String messageOfDay = '/message-of-day';
  static const String donation = '/donation';
  static const String breathing = '/breathing';
}
