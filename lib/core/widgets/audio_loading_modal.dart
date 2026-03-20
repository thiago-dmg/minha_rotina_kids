import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_text_styles.dart';

/// Modal exibido ao tocar no ícone de áudio da tarefa (igual ao AudioLoadingModal da web).
/// [taskName] nome da tarefa; [pointsEarned] 0 = já completou hoje, senão pontos ganhos.
/// [onRequestClose] chamado ao tocar em Fechar — a tela que abriu o dialog deve fazer Navigator.pop(contextDoDialog) aqui para remover só o dialog e permanecer na tela atual (ex.: Minha Rotina).
class AudioLoadingModal extends StatefulWidget {
  const AudioLoadingModal({
    super.key,
    required this.taskName,
    required this.pointsEarned,
    required this.onClose,
    this.onRequestClose,
  });

  final String taskName;
  final int pointsEarned;
  final VoidCallback onClose;
  /// Callback para fechar apenas o dialog (evita voltar para a tela inicial).
  final VoidCallback? onRequestClose;

  @override
  State<AudioLoadingModal> createState() => _AudioLoadingModalState();
}

class _AudioLoadingModalState extends State<AudioLoadingModal>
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
    final alreadyCompleted = widget.pointsEarned == 0;
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: AppDecorations.borderRadiusLg,
          border: Border.all(color: colorScheme.outline.withValues(alpha: 0.5)),
          boxShadow: AppDecorations.cardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RotationTransition(
              turns: _controller,
              child: _buildSun(),
            ),
            const SizedBox(height: 20),
            Text(
              'Ouvindo a tarefa...',
              style: AppTextStyles.sectionTitle.copyWith(
                color: colorScheme.primary,
                fontSize: 22,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '"${widget.taskName}"',
              style: AppTextStyles.cardTitle.copyWith(
                color: colorScheme.onSurface,
                fontSize: 18,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (alreadyCompleted) ...[
              Text(
                'Você já completou essa tarefa hoje!',
                style: AppTextStyles.bodySecondary.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Aguarde até amanhã para ganhar mais pontos.',
                style: AppTextStyles.bodySecondary.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.star, size: 20, color: AppColors.yellowStar),
                  const SizedBox(width: 6),
                  Text(
                    'Você ganhou ${widget.pointsEarned} ponto${widget.pointsEarned > 1 ? 's' : ''}!',
                    style: AppTextStyles.sectionTitle.copyWith(
                      color: colorScheme.primary,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(LucideIcons.star, size: 20, color: AppColors.yellowStar),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Aguarde o áudio terminar 🎵',
              style: AppTextStyles.bodySecondary.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                widget.onClose();
                widget.onRequestClose?.call();
              },
              icon: const Icon(LucideIcons.x, size: 20),
              label: const Text('Fechar'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.onSurface,
                side: BorderSide(color: colorScheme.outline),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSun() {
    return Image.asset(
      'assets/images/loading-sun.png',
      width: 100,
      height: 100,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        LucideIcons.sun,
        size: 80,
        color: AppColors.yellow,
      ),
    );
  }
}
