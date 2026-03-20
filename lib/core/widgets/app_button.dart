import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_text_styles.dart';

enum AppButtonVariant { primary, secondary, gradient }

/// Botão padrão do Minha Rotina Kids (pill-shaped, sombra sutil).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final AppButtonVariant variant;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final bool isGradient = variant == AppButtonVariant.gradient;
    final Color bg = backgroundColor ?? _bgColor;
    final Color fg = foregroundColor ?? _fgColor;

    Widget child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 8)],
          Text(label, style: AppTextStyles.button.copyWith(color: fg)),
        ],
      ),
    );

    if (isGradient) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: AppDecorations.borderRadiusPill,
          boxShadow: AppDecorations.buttonShadow,
          gradient: const LinearGradient(
            colors: [Color(0xFFFF69B4), Color(0xFFFF6347)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: AppDecorations.borderRadiusPill,
            child: child,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppDecorations.borderRadiusPill,
        border: variant == AppButtonVariant.secondary
            ? const Border.fromBorderSide(BorderSide(color: AppColors.borderInput))
            : null,
        boxShadow: variant == AppButtonVariant.primary ? AppDecorations.buttonShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: AppDecorations.borderRadiusPill,
          child: child,
        ),
      ),
    );
  }

  Color get _bgColor {
    switch (variant) {
      case AppButtonVariant.primary:
        return AppColors.blueButton;
      case AppButtonVariant.secondary:
        return AppColors.cardBackground;
      case AppButtonVariant.gradient:
        return AppColors.pink;
    }
  }

  Color get _fgColor {
    switch (variant) {
      case AppButtonVariant.primary:
      case AppButtonVariant.gradient:
        return Colors.white;
      case AppButtonVariant.secondary:
        return AppColors.textSecondary;
    }
  }
}
