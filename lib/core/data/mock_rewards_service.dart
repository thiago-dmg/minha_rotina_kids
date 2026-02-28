/// Modelo mock de recompensa. Alinhar com DTO do backend C# quando integrar.
class MockReward {
  const MockReward({required this.id, required this.name, required this.description, required this.points});
  final String id;
  final String name;
  final String description;
  final int points;
}

/// Serviço mock de recompensas. Substituir por RewardsRepository chamando API C#.
class MockRewardsService {
  final List<MockReward> _rewards = [
    const MockReward(id: '1', name: '30 min de tablet', description: 'Usar tablet por 30 minutos', points: 50),
    const MockReward(id: '2', name: 'Sorvete', description: 'Um sorvete na sorveteria', points: 80),
    const MockReward(id: '3', name: 'Parque', description: 'Passeio no parque no fim de semana', points: 150),
  ];

  List<MockReward> getRewards() => List.unmodifiable(_rewards);
}
