import 'package:flutter/material.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/di/repositories.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/widgets.dart';

/// Tela "Esqueci minha senha": usuário informa o e-mail e recebe o link de redefinição.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe seu e-mail')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await authRepository.forgotPassword(email);
      if (!mounted) return;
      if (result.success) {
        setState(() => _sent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Link enviado. Verifique seu e-mail.'),
            backgroundColor: AppColors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message ?? 'Não foi possível enviar o link. Tente novamente.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao enviar: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inputTheme = Theme.of(context).inputDecorationTheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 22, color: isDark ? Colors.white : AppColors.blueDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Esqueci minha senha',
          style: AppTextStyles.screenTitleCursive.copyWith(color: isDark ? Colors.white : AppColors.blueDark),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xl),
              Icon(
                Icons.mail_outline_rounded,
                size: 64,
                color: AppColors.blue.withValues(alpha: 0.8),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                _sent ? 'Verifique seu e-mail' : 'Recuperar senha',
                style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _sent
                    ? 'Se o e-mail estiver cadastrado, você receberá um link para redefinir sua senha. Verifique também a pasta de spam.'
                    : 'Informe o e-mail da sua conta para receber um link de redefinição de senha.',
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.85)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (!_sent) ...[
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
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  label: _loading ? 'Enviando...' : 'Enviar link',
                  onPressed: _loading ? null : _onSend,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              TextButton(
                onPressed: _loading ? null : () => Navigator.pushReplacementNamed(context, AppRoutes.login),
                child: Text(
                'Voltar ao login',
                style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 15),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
