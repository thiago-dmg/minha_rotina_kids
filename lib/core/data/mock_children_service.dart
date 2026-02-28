/// Modelo mock de criança. Alinhar com DTO do backend C# quando integrar.
class MockChild {
  const MockChild({required this.id, required this.name, required this.age});
  final String id;
  final String name;
  final int age;
}

/// Serviço mock de crianças. Substituir por ChildrenRepository chamando API C#.
class MockChildrenService {
  final List<MockChild> _children = [
    const MockChild(id: '1', name: 'Maria', age: 8),
    const MockChild(id: '2', name: 'João', age: 6),
  ];

  List<MockChild> getChildren() => List.unmodifiable(_children);

  void addChild(MockChild child) {
    _children.add(child);
  }
}
