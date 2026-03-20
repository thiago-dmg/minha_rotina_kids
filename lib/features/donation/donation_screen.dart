import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decorations.dart';
import '../../core/theme/app_text_styles.dart';

/// Tela de doação conforme layout: título, texto, chave PIX, aviso e botão Fechar.
class DonationScreen extends StatelessWidget {
  const DonationScreen({super.key});

  static const String _pixKey = 'bussoladev@gmail.com';

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? colorScheme.onSurface : AppColors.blueDarkText;
    final secondaryColor = textColor.withValues(alpha: 0.85);

    return Scaffold(
      backgroundColor: isDark ? colorScheme.surface : AppColors.screenBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
          color: colorScheme.onSurface,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Muito obrigado!',
                    style: AppTextStyles.sectionTitle.copyWith(
                      color: textColor,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.favorite, color: Colors.red.shade400, size: 28),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Sua contribuição nos ajuda a manter o app gratuito e a continuar desenvolvendo novas funcionalidades.',
                style: AppTextStyles.body.copyWith(
                  color: secondaryColor,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark
                      ? colorScheme.surfaceContainerHighest
                      : AppColors.inputBackground,
                  borderRadius: AppDecorations.borderRadiusLg,
                  border: isDark
                      ? Border.all(color: Colors.white24)
                      : Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chave PIX:',
                      style: AppTextStyles.label.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(const ClipboardData(text: _pixKey));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Chave PIX copiada!'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? colorScheme.surface
                              : Colors.white,
                          borderRadius: AppDecorations.borderRadiusMd,
                          border: Border.all(
                            color: isDark
                                ? Colors.white24
                                : AppColors.borderInput,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _pixKey,
                                style: AppTextStyles.body.copyWith(
                                  color: textColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.copy_rounded,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Copie e cole no app do seu banco para doar',
                      style: AppTextStyles.caption.copyWith(
                        color: secondaryColor,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Obs: Toda contribuição é opcional e o app continuará 100% gratuito para todos.',
                style: AppTextStyles.caption.copyWith(
                  color: secondaryColor,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blueButton,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDecorations.borderRadiusMd,
                  ),
                ),
                child: const Text('Fechar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
