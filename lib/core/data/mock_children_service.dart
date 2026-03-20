import 'api/api_dtos.dart';

/// Modelo mock de criança. Alinhar com DTO do backend C# quando integrar.
class MockChild {
  const MockChild({required this.id, required this.name, required this.age});
  final String id;
  final String name;
  final int age;
}

/// Serviço mock de crianças. Singleton para que Settings e Login usem o mesmo estado.
/// Guarda o child criado/atualizado para getChildren() retornar após novo login.
class MockChildrenService {
  MockChildrenService._();
  static final MockChildrenService instance = MockChildrenService._();

  final List<MockChild> _children = [
    const MockChild(id: '1', name: 'Maria', age: 8),
    const MockChild(id: '2', name: 'João', age: 6),
  ];

  /// Child atual (criado ou atualizado nas configurações). Retornado por getChildren() em prioridade.
  ChildDto? _currentChild;

  ChildDto? get currentChild => _currentChild;

  void setCurrentChild(ChildDto child) {
    _currentChild = child;
  }

  List<MockChild> getChildren() => List.unmodifiable(_children);

  void addChild(MockChild child) {
    _children.add(child);
  }
}
