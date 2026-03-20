import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Overlay em tela cheia ao tocar no ícone da lua/sol: fundo escuro ou claro,
/// sol girando e "Ativando Modo Escuro" / "Ativando Modo Claro".
/// Remove-se sozinho após 800ms.
class ThemeModeLoadingOverlay extends StatefulWidget {
  const ThemeModeLoadingOverlay({
    super.key,
    required this.switchingToDark,
  });

  /// true = indo para dark (fundo escuro, texto branco); false = indo para light.
  final bool switchingToDark;

  @override
  State<ThemeModeLoadingOverlay> createState() => _ThemeModeLoadingOverlayState();
}

class _ThemeModeLoadingOverlayState extends State<ThemeModeLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFF121212);
    const textColor = Colors.white;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: backgroundColor,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RotationTransition(
                turns: _controller,
                child: _buildSun(true),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  widget.switchingToDark
                      ? 'Carregando modo escuro...'
                      : 'Carregando modo claro...',
                  style: AppTextStyles.sectionTitle.copyWith(
                    color: textColor,
                    fontSize: 20,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSun(bool isDark) {
    return Image.asset(
      'assets/images/loading-sun.png',
      width: 100,
      height: 100,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        LucideIcons.sun,
        size: 80,
        color: isDark ? AppColors.yellow : AppColors.yellow,
      ),
    );
  }
}
