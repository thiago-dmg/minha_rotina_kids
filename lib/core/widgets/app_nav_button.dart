import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Card de navegação da home: barra de destaque, proporção controlada, hierarquia clara.
/// Design final: estrutura que organiza sem poluir, identidade por cor.
class AppNavButton extends StatelessWidget {
  const AppNavButton({
    super.key,
    required this.title,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    this.accentColor,
    this.iconColor,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  /// Cor da barra lateral (destaque). Se null, usa foregroundColor.
  final Color? accentColor;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = iconColor ?? foregroundColor;
    final accent = accentColor ?? foregroundColor;
    final isLight = backgroundColor == AppColors.cardBackground;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360, minHeight: 64),
          padding: const EdgeInsets.only(left: 16, top: 16, right: 20, bottom: 16),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(20),
            border: isLight ? Border.all(color: AppColors.borderLight, width: 1) : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  margin: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(icon, size: 28, color: fg),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Text(
                          title,
                          style: AppTextStyles.navCardTitle.copyWith(color: foregroundColor),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
