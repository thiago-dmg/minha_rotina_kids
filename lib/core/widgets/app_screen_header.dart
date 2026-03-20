import 'package:flutter/material.dart';

import '../navigation/auth_navigation.dart';
import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_text_styles.dart';

/// Header padrão: seta voltar, título (opcional), botões circulares lua + engrenagem.
class AppScreenHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppScreenHeader({
    super.key,
    this.title,
    this.subtitle,
    this.onBack,
    this.onMoonTap,
    this.onSettingsTap,
    this.showMoon = true,
    this.showSettings = true,
  });

  final String? title;
  final String? subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onMoonTap;
  final VoidCallback? onSettingsTap;
  final bool showMoon;
  final bool showSettings;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 32);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        left: 8,
        right: 8,
        bottom: 12,
      ),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 22,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Theme.of(context).colorScheme.onSurface
                    : AppColors.blueDark,
              ),
              onPressed: onBack,
              padding: const EdgeInsets.all(8),
            )
          else
            const SizedBox(width: 48),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: AppTextStyles.screenTitleCursive.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTextStyles.caption.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.85),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showMoon)
                _CircleButton(
                  backgroundColor: AppColors.bluePastel,
                  icon: Icons.nightlight_round,
                  iconColor: AppColors.blueDark,
                  onTap: onMoonTap ?? () {},
                ),
              if (showMoon && showSettings) const SizedBox(width: 6),
              if (showSettings)
                _CircleButton(
                  backgroundColor: AppColors.bluePastel,
                  icon: Icons.settings,
                  iconColor: AppColors.blueDark,
                  onTap: onSettingsTap ?? () => AuthNavigation.openSettingsOrLogin(context),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.backgroundColor,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final Color backgroundColor;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: Icon(icon, size: 24, color: iconColor),
        ),
      ),
    );
  }
}
