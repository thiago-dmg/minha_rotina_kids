import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/initial_route.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/di/repositories.dart';
import '../../../core/navigation/auth_navigation.dart';
import '../../../core/network/auth_storage.dart';
import '../../../core/state/current_child.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decorations.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _hasShownSuccessMessage = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  static bool _isNetworkError(Object e) {
    final s = e.toString();
    if (e is SocketException) return true;
    if (e is http.ClientException) return true;
    if (s.contains('TimeoutException') || s.contains('Future not completed')) return true;
    if (s.contains('SocketException') ||
        s.contains('Failed host lookup') ||
        s.contains('No address associated with hostname') ||
        s.contains('Connection refused') ||
        s.contains('Network is unreachable')) {
      return true;
    }
    return false;
  }

  Future<void> _onLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha e-mail e senha')),
      );
      return;
    }

    final returnToSettings = ModalRoute.of(context)?.settings.arguments == loginReturnToSettings;
    setState(() => _loading = true);
    try {
      var result = await authRepository.login(email, password);
      if (!mounted) return;
      if (result.success) {
        await _handleLoginSuccess(result, returnToSettings);
        return;
      }
      final msg = result.message ?? 'E-mail ou senha incorretos.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e, _) {
      if (!mounted) return;
      if (_isNetworkError(e)) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        try {
          final result = await authRepository.login(email, password);
          if (!mounted) return;
          if (result.success) {
            await _handleLoginSuccess(result, returnToSettings);
            return;
          }
          final msg = result.message ?? 'E-mail ou senha incorretos.';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
          return;
        } catch (e2, _) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível conectar. Verifique sua internet e tente novamente.'),
              duration: Duration(seconds: 5),
            ),
          );
          return;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao entrar: $e'), duration: const Duration(seconds: 5)),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleLoginSuccess(LoginResult result, bool returnToSettings) async {
    final token = result.token;
    if (token == null) return;
    final child = await childrenRepository.getMyChild(token: token);
    if (!mounted) return;
    if (child != null) {
      await AuthStorage.setSelectedChildId(child.id);
      await AuthStorage.setCachedChild(child);
      setCurrentChild(child);
      if (returnToSettings) {
        Navigator.pop(context, true);
      } else {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } else {
      await AuthStorage.setSelectedChildId(null);
      await AuthStorage.setCachedChild(null);
      clearCurrentChild();
      if (returnToSettings) {
        Navigator.pop(context, true);
      } else {
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
        if (!context.mounted) return;
        Navigator.pushNamed(context, AppRoutes.settings);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nenhum perfil de criança encontrado. Crie um em Configurações para usar tarefas e recompensas.',
            ),
          ),
        );
      }
    }
  }

  void _maybeShowSuccessMessage(BuildContext context) {
    if (_hasShownSuccessMessage) return;
    final arg = ModalRoute.of(context)?.settings.arguments ?? getLoginSuccessArgument();
    if (arg == null) return;
    final String? message = switch (arg) {
      'password_reset_success' => 'Senha redefinida com sucesso! Faça login com sua nova senha.',
      'email_verified' => 'E-mail confirmado com sucesso! Faça login para continuar.',
      'accountDeleted' => 'Sua conta foi excluída.',
      _ => null,
    };
    if (message != null) {
      _hasShownSuccessMessage = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    _maybeShowSuccessMessage(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inputTheme = Theme.of(context).inputDecorationTheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Entrar', style: TextStyle(color: isDark ? Colors.white : AppColors.blueDark)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : AppColors.blueDark),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _emailController,
              style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'E-mail',
                hintText: 'seu@email.com',
                filled: inputTheme.filled,
                fillColor: inputTheme.fillColor,
                border: inputTheme.border,
                enabledBorder: inputTheme.enabledBorder,
                focusedBorder: inputTheme.focusedBorder,
                labelStyle: inputTheme.labelStyle,
                hintStyle: inputTheme.hintStyle,
                contentPadding: inputTheme.contentPadding,
              ),
              keyboardType: TextInputType.emailAddress,
              enabled: !_loading,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _passwordController,
              style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Senha',
                hintText: '••••••••',
                filled: inputTheme.filled,
                fillColor: inputTheme.fillColor,
                border: inputTheme.border,
                enabledBorder: inputTheme.enabledBorder,
                focusedBorder: inputTheme.focusedBorder,
                labelStyle: inputTheme.labelStyle,
                hintStyle: inputTheme.hintStyle,
                contentPadding: inputTheme.contentPadding,
              ),
              obscureText: true,
              enabled: !_loading,
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: _loading ? 'Entrando...' : 'Entrar',
              onPressed: _loading ? null : _onLogin,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.register),
              child: Text('Criar conta', style: TextStyle(color: colorScheme.primary)),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
              child: Text('Esqueci a senha', style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7))),
            ),
          ],
        ),
      ),
    );
  }
}
