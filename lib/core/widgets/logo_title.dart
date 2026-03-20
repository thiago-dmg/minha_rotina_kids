import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

/// Título "Minha Rotina kids" com cores e tamanhos do design original.
class LogoTitle extends StatelessWidget {
  const LogoTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text('minha ', style: AppTextStyles.logoMinha),
        Text('Rotina', style: AppTextStyles.logoRotina),
        Text(' kids', style: AppTextStyles.logoKids),
      ],
    );
  }
}
