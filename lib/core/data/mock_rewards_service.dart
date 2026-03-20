import 'package:flutter/material.dart';

/// Modelo mock de recompensa. Alinhar com DTO do backend C# quando integrar.
class MockReward {
  const MockReward({
    required this.id,
    required this.name,
    required this.points,
    this.icon,
    this.iconBgColor,
  });
  final String id;
  final String name;
  final int points;
  final IconData? icon;
  final Color? iconBgColor;
}

/// Serviço mock de recompensas. Substituir por RewardsRepository chamando API C#.
class MockRewardsService {
  final int userPoints = 6;
  final List<MockReward> _rewards = [
    const MockReward(id: '1', name: 'Jogar videogame por 15 minutos', points: 5, icon: Icons.sports_esports_outlined, iconBgColor: Color(0xFFF0E6FF)),
    const MockReward(id: '2', name: 'Escolher o lanche do dia', points: 3, icon: Icons.icecream_outlined, iconBgColor: Color(0xFFFFF0F5)),
    const MockReward(id: '3', name: 'Assistir um desenho', points: 4, icon: Icons.tv_outlined, iconBgColor: Color(0xFFE0FFFF)),
    const MockReward(id: '4', name: 'Brincar no parque', points: 8, icon: Icons.park_outlined, iconBgColor: Color(0xFFF0FFF0)),
    const MockReward(id: '5', name: 'Hora extra de tablet', points: 10, icon: Icons.tablet_outlined, iconBgColor: Color(0xFFFFFACD)),
  ];

  List<MockReward> getRewards() => List.unmodifiable(_rewards);
}
