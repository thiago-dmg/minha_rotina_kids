import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_text_styles.dart';

/// Modal temporário exibido quando a criança completa todas as tarefas do dia.
/// Fecha sozinho após [autoCloseDuration] ou ao tocar em OK.
class CongratsModal extends StatefulWidget {
  const CongratsModal({
    super.key,
    this.autoCloseDuration = const Duration(seconds: 4),
    this.onClose,
  });

  final Duration autoCloseDuration;
  final VoidCallback? onClose;

  @override
  State<CongratsModal> createState() => _CongratsModalState();
}

class _CongratsModalState extends State<CongratsModal> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.autoCloseDuration, _close);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _close() {
    _timer?.cancel();
    widget.onClose?.call();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final borderColor = isDark
        ? AppColors.bluePastel.withValues(alpha: 0.5)
        : AppColors.bluePastel.withValues(alpha: 0.8);
    return Dialog(
      backgroundColor: surfaceColor,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: AppDecorations.borderRadiusLg,
          border: Border.all(color: borderColor),
          boxShadow: AppDecorations.cardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/trofeu.png',
              width: 140,
              height: 140,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                Icons.emoji_events_rounded,
                size: 100,
                color: AppColors.yellowStar,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Parabéns! 🎉',
              style: AppTextStyles.sectionTitle.copyWith(
                color: isDark ? AppColors.blueLight : AppColors.blueDark,
                fontSize: 28,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Você completou todas as tarefas!',
              style: AppTextStyles.body.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 18,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _close,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('OK'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
