import 'package:flutter/material.dart';

import '../../features/auth/forgot_password/forgot_password_screen.dart';
import '../../features/auth/login/login_screen.dart';
import '../../features/auth/register/register_screen.dart';
import '../../features/children/create_child/create_child_screen.dart';
import '../../features/children/list_children/children_list_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/rewards/rewards_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/tasks/tasks_screen.dart';
import '../constants/app_routes.dart';

/// Configuração de rotas nomeadas. Troque as telas por implementações reais quando integrar API.
class AppRouter {
  AppRouter._();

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
