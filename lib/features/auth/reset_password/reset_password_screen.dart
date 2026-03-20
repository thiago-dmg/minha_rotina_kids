import 'package:flutter/material.dart';

import '../../../core/config/initial_route.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/di/repositories.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_decorations.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/logo_title.dart';
import '../../../core/widgets/widgets.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.token});

  /// Token do link do e-mail. Se null, tenta obter da URL (web) ou dos argumentos da rota.
  final String? token;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  String? get _token =>
      widget.token ?? ModalRoute.of(context)?.settings.arguments as String? ?? getResetPasswordTokenFromUri();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final token = _token;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link inválido. Solicite um novo em "Esqueci a senha".')),
      );
      return;
    }
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    if (password.isEmpty || password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite uma senha com pelo menos 6 caracteres')),
      );
      return;
    }
    if (password != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('As senhas não coincidem')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await authRepository.resetPassword(token, password);
      if (!mounted) return;
      if (result.success) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
          arguments: 'password_reset_success',
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message ?? 'Erro ao alterar.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao alterar senha: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasToken = _token != null && _token!.isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColors.screenBackgroundBlue,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.auto_awesome, size: 20, color: AppColors.blueAccent),
                      const SizedBox(width: 8),
                      const LogoTitle(),
                      const SizedBox(width: 8),
                      Icon(Icons.auto_awesome, size: 20, color: AppColors.blueAccent),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Redefinir sua senha',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 20,
                      color: AppColors.blueDark,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Digite sua nova senha abaixo',
                    style: AppTextStyles.bodySecondary.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!hasToken) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Link inválido ou expirado. Use "Esqueci a senha" na tela de login para receber um novo.',
                      style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ] else ...[
                    const SizedBox(height: 28),
                    TextField(
                      controller: _passwordController,
                      style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Nova Senha',
                        hintText: '••••••••',
                        prefixIcon: Icon(Icons.lock_outline, size: 20, color: AppColors.blueAccent),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 22,
                            color: AppColors.textHint,
                          ),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                        filled: true,
                        fillColor: AppColors.inputBackgroundAlt,
                        border: OutlineInputBorder(borderRadius: AppDecorations.borderRadiusMd),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppDecorations.borderRadiusMd,
                          borderSide: BorderSide(color: AppColors.borderLight),
                        ),
                      ),
                      obscureText: _obscurePassword,
                      enabled: !_loading,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _confirmController,
                      style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Confirmar Nova Senha',
                        hintText: 'Confirme sua nova senha',
                        prefixIcon: Icon(Icons.lock_outline, size: 20, color: AppColors.blueAccent),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 22,
                            color: AppColors.textHint,
                          ),
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
                        filled: true,
                        fillColor: AppColors.inputBackgroundAlt,
                        border: OutlineInputBorder(borderRadius: AppDecorations.borderRadiusMd),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppDecorations.borderRadiusMd,
                          borderSide: BorderSide(color: AppColors.borderLight),
                        ),
                      ),
                      obscureText: _obscureConfirm,
                      enabled: !_loading,
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        label: _loading ? 'Redefinindo...' : 'Redefinir Senha',
                        onPressed: _loading ? null : _onSubmit,
                        backgroundColor: AppColors.blueAccent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: _loading ? null : () => Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false),
                    child: Text(
                      'Voltar para Configurações',
                      style: AppTextStyles.bodySecondary.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.privacyPolicy),
                    child: Text(
                      'Política de Privacidade',
                      style: AppTextStyles.caption.copyWith(
                        color: colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
