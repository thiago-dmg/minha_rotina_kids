import 'package:flutter/material.dart';

import '../../features/auth/confirm_email/confirm_email_screen.dart';
import '../../features/auth/forgot_password/forgot_password_screen.dart';
import '../../features/auth/login/login_screen.dart';
import '../../features/auth/register/register_screen.dart';
import '../../features/auth/reset_password/reset_password_screen.dart';
import '../../features/children/create_child/create_child_screen.dart';
import '../../features/children/list_children/children_list_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/message_of_day/message_of_day_screen.dart';
import '../../features/rewards/rewards_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/privacy/privacy_policy_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/support/support_screen.dart';
import '../../features/tasks/tasks_screen.dart';
import '../../features/donation/donation_screen.dart';
import '../../features/breathing/breathing_screen.dart';
import '../config/initial_route.dart';
import '../constants/app_routes.dart';

/// Configuração de rotas nomeadas. Troque as telas por implementações reais quando integrar API.
class AppRouter {
  AppRouter._();

  /// Observer para que Home e Settings recarreguem dados quando a rota voltar ao topo.
  static final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _build(const SplashScreen());
      case AppRoutes.login:
        return _build(const LoginScreen());
      case AppRoutes.register:
        return _build(const RegisterScreen());
      case AppRoutes.forgotPassword:
        return _build(const ForgotPasswordScreen());
      case AppRoutes.resetPassword:
        return _build(ResetPasswordScreen(
          token: settings.arguments as String?,
        ));
      case AppRoutes.confirmEmail: {
        final args = ConfirmEmailScreen.argsFromSettings(settings) ??
            ConfirmEmailArguments.fromDynamic(getConfirmEmailInitialArgs());
        return _build(ConfirmEmailScreen(
          email: args?.email,
          verified: args?.verified ?? false,
        ));
      }
      case AppRoutes.home:
        return _build(const HomeScreen());
      case AppRoutes.childrenList:
        return _build(const ChildrenListScreen());
      case AppRoutes.createChild:
        return _build(const CreateChildScreen());
      case AppRoutes.tasks:
        return _build(const TasksScreen());
      case AppRoutes.rewards:
        return _build(const RewardsScreen());
      case AppRoutes.settings:
        return _build(const SettingsScreen());
      case AppRoutes.support:
        return _build(const SupportScreen());
      case AppRoutes.privacyPolicy:
        return _build(const PrivacyPolicyScreen());
      case AppRoutes.messageOfDay:
        return _build(const MessageOfDayScreen());
      case AppRoutes.donation:
        return _build(const DonationScreen());
      case AppRoutes.breathing:
        return _build(const BreathingScreen());
      default:
        return _build(
          Scaffold(
            body: Center(
              child: Text('Rota não encontrada: ${settings.name}'),
            ),
          ),
        );
    }
  }

  static MaterialPageRoute<dynamic> _build(Widget page) {
    return MaterialPageRoute<dynamic>(builder: (_) => page);
  }
}
