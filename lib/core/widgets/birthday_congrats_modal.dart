import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_text_styles.dart';

class BirthdayCongratsModal extends StatefulWidget {
  const BirthdayCongratsModal({
    super.key,
    required this.childName,
    this.autoCloseDuration = const Duration(seconds: 5),
  });

  final String childName;
  final Duration autoCloseDuration;

  @override
  State<BirthdayCongratsModal> createState() => _BirthdayCongratsModalState();
}

class _BirthdayCongratsModalState extends State<BirthdayCongratsModal> {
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
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final borderColor = isDark
        ? AppColors.bluePastel.withValues(alpha: 0.55)
        : AppColors.bluePastel.withValues(alpha: 0.85);

    return Dialog(
      backgroundColor: surfaceColor,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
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
              'assets/images/icon_birthdate.png',
              width: 120,
              height: 120,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.cake_rounded,
                size: 110,
                color: AppColors.yellowStar,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Feliz aniversário! 🎉',
              style: AppTextStyles.sectionTitle.copyWith(
                color: isDark ? AppColors.blueLight : AppColors.blueDark,
                fontSize: 28,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              '${widget.childName}, hoje é seu dia especial!',
              style: AppTextStyles.body.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.92),
                fontSize: 18,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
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

