import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_text_styles.dart';
import 'app_button.dart';

/// Conta simples para verificação de adulto (acessível a pais com baixa escolaridade).
class _SimpleMath {
  _SimpleMath(this.text, this.answer);
  final String text;
  final int answer;
}

/// Tabuada do 2 ao 5 (ex.: 2×3, 4×5) — acessível mas não trivial.
_SimpleMath _randomMath() {
  final r = Random();
  final table = 2 + r.nextInt(4); // 2, 3, 4 ou 5
  final n = 1 + r.nextInt(10);    // 1 a 10
  return _SimpleMath('$table × $n = ?', table * n);
}

/// Exibe modal de verificação de adulto (conta simples). Retorna true se acertou, false se cancelou.
Future<bool?> showAdultVerification(BuildContext context) async {
  final math = _randomMath();
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _AdultVerificationDialog(math: math),
  );
}

class _AdultVerificationDialog extends StatefulWidget {
  const _AdultVerificationDialog({required this.math});

  final _SimpleMath math;

  @override
  State<_AdultVerificationDialog> createState() => _AdultVerificationDialogState();
}

class _AdultVerificationDialogState extends State<_AdultVerificationDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _controller.text.trim();
    final answer = int.tryParse(text);
    if (answer == null) {
      setState(() => _error = 'Digite um número');
      return;
    }
    if (answer != widget.math.answer) {
      setState(() => _error = 'Resposta incorreta. Tente de novo.');
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 500),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: AppDecorations.borderRadiusLg,
          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.5)),
          boxShadow: AppDecorations.cardShadow,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Verificação de Adulto',
                      style: AppTextStyles.sectionTitle.copyWith(
                        color: colorScheme.primary,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(false),
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Para acessar as configurações, resolva esta continha:',
                style: AppTextStyles.bodySecondary.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.8),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.15),
                  borderRadius: AppDecorations.borderRadiusMd,
                  border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4)),
                ),
                child: Center(
                  child: Text(
                    widget.math.text,
                    style: AppTextStyles.sectionTitle.copyWith(
                      color: colorScheme.primary,
                      fontSize: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Digite a resposta:',
                style: AppTextStyles.label.copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                onChanged: (_) => setState(() => _error = null),
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  hintText: 'Sua resposta',
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest,
                  border: OutlineInputBorder(borderRadius: AppDecorations.borderRadiusMd),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppDecorations.borderRadiusMd,
                    borderSide: BorderSide(color: colorScheme.outline.withValues(alpha: 0.5)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppDecorations.borderRadiusMd,
                    borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: AppColors.orange),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: AppTextStyles.bodySecondary.copyWith(
                          color: AppColors.orange,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              AppButton(
                label: 'Confirmar',
                onPressed: _confirm,
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  side: BorderSide(color: colorScheme.outline),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDecorations.borderRadiusMd,
                  ),
                ),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
