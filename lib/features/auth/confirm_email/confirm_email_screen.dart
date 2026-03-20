import 'package:flutter/material.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/widgets.dart';

/// Argumentos para a tela de confirmação de e-mail.
class ConfirmEmailArguments {
  const ConfirmEmailArguments({this.email, this.verified = false});

  /// E-mail para o qual foi enviado o link (ex.: após cadastro).
  final String? email;

  /// true quando o usuário já confirmou pelo link (ex.: deep link com ?verified=1).
  final bool verified;

  static ConfirmEmailArguments? fromDynamic(dynamic args) {
    if (args == null) return null;
    if (args is ConfirmEmailArguments) return args;
    if (args is Map) {
      return ConfirmEmailArguments(
        email: args['email'] as String?,
        verified: args['verified'] == true,
      );
    }
    return null;
  }
}

/// Tela exibida após o primeiro cadastro ("Confirme seu e-mail") ou quando
/// o usuário abre o link de confirmação ("E-mail confirmado!").
class ConfirmEmailScreen extends StatelessWidget {
  const ConfirmEmailScreen({super.key, this.email, this.verified = false});

  final String? email;
  final bool verified;

  static ConfirmEmailArguments? argsFromSettings(RouteSettings settings) {
    return ConfirmEmailArguments.fromDynamic(settings.arguments);
  }

  @override
  Widget build(BuildContext context) {
    final args = ConfirmEmailArguments.fromDynamic(
      ModalRoute.of(context)?.settings.arguments,
    );
    final isVerified = verified || (args?.verified ?? false);
    final displayEmail = email ?? args?.email ?? '';

    return Scaffold(
      backgroundColor: AppColors.screenBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: !isVerified,
        leading: isVerified
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 22, color: AppColors.blueDark),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xl),
              Icon(
                isVerified ? Icons.mark_email_read_rounded : Icons.mail_outline_rounded,
                size: 80,
                color: isVerified ? AppColors.green : AppColors.blue.withValues(alpha: 0.8),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                isVerified ? 'E-mail confirmado!' : 'Confirme seu e-mail',
                style: AppTextStyles.sectionTitle.copyWith(color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                isVerified
                    ? 'Sua conta está ativa. Faça login para começar a usar o Minha Rotina Kids.'
                    : displayEmail.isNotEmpty
                        ? 'Enviamos um e-mail para $displayEmail. Clique no link que enviamos para ativar sua conta. Se não encontrar, verifique a pasta de spam.'
                        : 'Enviamos um e-mail de confirmação para o endereço que você informou. Clique no link do e-mail para ativar sua conta. Se não encontrar, verifique a pasta de spam.',
                style: AppTextStyles.body.copyWith(color: AppColors.textSecondary, height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: isVerified ? 'Fazer login' : 'Ir para o login',
                onPressed: () {
                  if (isVerified) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.login,
                      (route) => false,
                      arguments: 'email_verified',
                    );
                  } else {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.login,
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
