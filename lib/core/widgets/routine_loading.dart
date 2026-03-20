import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_text_styles.dart';

/// Loading exibido ao carregar dados (tarefas, etc.). Sol gira como na versão web.
class RoutineLoading extends StatefulWidget {
  const RoutineLoading({
    super.key,
    this.title = 'Carregando sua rotina...',
    this.subtitle = 'Preparando suas tarefas especiais',
  });

  final String title;
  final String subtitle;

  @override
  State<RoutineLoading> createState() => _RoutineLoadingState();
}

class _RoutineLoadingState extends State<RoutineLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: isDark ? colorScheme.surface : AppColors.screenBackground,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark ? colorScheme.surfaceContainerHighest : AppColors.cardBackground,
              borderRadius: AppDecorations.borderRadiusLg,
              boxShadow: AppDecorations.cardShadow,
              border: isDark ? Border.all(color: Colors.white, width: 1) : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RotationTransition(
                  turns: _controller,
                  child: _buildSun(),
                ),
                const SizedBox(height: 24),
                Text(
                  widget.title,
                  style: AppTextStyles.sectionTitle.copyWith(
                    color: isDark ? colorScheme.onSurface : AppColors.blue,
                    fontSize: 22,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.subtitle,
                  style: AppTextStyles.bodySecondary.copyWith(
                    color: isDark ? colorScheme.onSurface.withValues(alpha: 0.8) : AppColors.textHint,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSun() {
    return Image.asset(
      'assets/images/loading-sun.png',
      width: 120,
      height: 120,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        LucideIcons.sun,
        size: 100,
        color: AppColors.yellow,
      ),
    );
  }
}
