import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/data/api/api_dtos.dart';
import '../../core/theme/app_colors.dart';

/// Recompensas padrão para criar na API quando a lista vem vazia (nova criança).
final List<CreateRewardRequest> defaultRewardsForApi = [
  CreateRewardRequest(title: 'Jogar videogame', costPoints: 10, emoji: '🎮'),
  CreateRewardRequest(title: 'Escolher o lanche', costPoints: 5, emoji: '🍦'),
  CreateRewardRequest(title: 'Assistir desenho', costPoints: 8, emoji: '📺'),
  CreateRewardRequest(title: 'Brincar no parque', costPoints: 15, emoji: '🌳'),
  CreateRewardRequest(title: 'Hora extra de brincadeira', costPoints: 20, emoji: '🎁'),
];

/// Lista de recompensas padrão como [RewardDto] para exibição (preview sem login).
List<RewardDto> getDefaultRewardsAsDto() {
  return [
    RewardDto(id: 'preview_1', title: 'Jogar videogame', costPoints: 10, emoji: '🎮', isDefaultReward: true),
    RewardDto(id: 'preview_2', title: 'Escolher o lanche', costPoints: 5, emoji: '🍦', isDefaultReward: true),
    RewardDto(id: 'preview_3', title: 'Assistir desenho', costPoints: 8, emoji: '📺', isDefaultReward: true),
    RewardDto(id: 'preview_4', title: 'Brincar no parque', costPoints: 15, emoji: '🌳', isDefaultReward: true),
    RewardDto(id: 'preview_5', title: 'Hora extra de brincadeira', costPoints: 20, emoji: '🎁', isDefaultReward: true),
  ];
}

/// Títulos das 5 recompensas padrão (igual ao rewardIconMap da versão web).
/// Usado para escolher ícone/cor quando a API retorna IsDefaultReward = true.
const Set<String> defaultRewardTitles = {
  'Jogar videogame',
  'Escolher o lanche',
  'Assistir desenho',
  'Brincar no parque',
  'Hora extra de brincadeira',
};

/// Retorna true se a recompensa é padrão (vem da API com IsDefaultReward = true, como IsDefaultTask nas tarefas).
bool isDefaultReward(RewardDto reward) => reward.isDefaultReward;

/// Ícone Lucide para a recompensa padrão; retorna null se for customizada (usa emoji).
/// Quando isDefaultReward vem da API, o ícone é resolvido pelo título (mesmo padrão das tarefas).
IconData? getRewardIcon(RewardDto reward) {
  if (!reward.isDefaultReward) return null;
  return _getRewardIconByTitle(reward.title.trim());
}

IconData? _getRewardIconByTitle(String title) {
  switch (title) {
    case 'Jogar videogame':
      return LucideIcons.gamepad2;
    case 'Escolher o lanche':
      return LucideIcons.iceCream;
    case 'Assistir desenho':
      return LucideIcons.tv;
    case 'Brincar no parque':
      return LucideIcons.treePine;
    case 'Hora extra de brincadeira':
      return LucideIcons.gift;
    default:
      return null;
  }
}

/// Cor de fundo do ícone (estilo referência: purple, pink, blue, green, yellow).
Color getRewardIconBackgroundColor(RewardDto reward) {
  if (!reward.isDefaultReward) return AppColors.bluePastel;
  return _getRewardIconBgByTitle(reward.title.trim());
}

Color _getRewardIconBgByTitle(String title) {
  switch (title) {
    case 'Jogar videogame':
      return const Color(0xFFF3E8FF);
    case 'Escolher o lanche':
      return const Color(0xFFFCE7F3);
    case 'Assistir desenho':
      return const Color(0xFFDBEAFE);
    case 'Brincar no parque':
      return const Color(0xFFDCFCE7);
    case 'Hora extra de brincadeira':
      return const Color(0xFFFEF9C3);
    default:
      return AppColors.bluePastel;
  }
}

/// Cor do ícone (stroke/fill).
Color getRewardIconColor(RewardDto reward) {
  if (!reward.isDefaultReward) return AppColors.blue;
  return _getRewardIconFgByTitle(reward.title.trim());
}

Color _getRewardIconFgByTitle(String title) {
  switch (title) {
    case 'Jogar videogame':
      return const Color(0xFF9333EA);
    case 'Escolher o lanche':
      return const Color(0xFFDB2777);
    case 'Assistir desenho':
      return const Color(0xFF2563EB);
    case 'Brincar no parque':
      return const Color(0xFF16A34A);
    case 'Hora extra de brincadeira':
      return const Color(0xFFCA8A04);
    default:
      return AppColors.blue;
  }
}
