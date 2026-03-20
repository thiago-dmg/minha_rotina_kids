import 'package:flutter/material.dart';

import '../config/env.dart';
import '../data/api/api_auth_repository.dart';
import '../state/current_child.dart';
import '../data/api/api_children_repository.dart';
import '../data/api/api_dtos.dart';
import '../data/api/api_messages_repository.dart';
import '../data/api/api_mood_repository.dart';
import '../data/api/api_rewards_repository.dart';
import '../data/api/api_tasks_repository.dart';
import '../data/default_messages.dart';
import '../data/mock_auth_service.dart';
import '../data/mock_children_service.dart';
import '../data/mock_rewards_service.dart';
import '../data/mock_tasks_service.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/children_repository.dart';
import '../data/repositories/messages_repository.dart';
import '../data/repositories/mood_repository.dart';
import '../data/repositories/rewards_repository.dart';
import '../data/repositories/tasks_repository.dart';
import '../network/auth_storage.dart';

AuthRepository get authRepository =>
    Env.useApi ? ApiAuthRepository() : _MockAuthRepository();

ChildrenRepository get childrenRepository =>
    Env.useApi ? ApiChildrenRepository() : _MockChildrenRepository();

TasksRepository get tasksRepository =>
    Env.useApi ? ApiTasksRepository() : _MockTasksRepository();

RewardsRepository get rewardsRepository =>
    Env.useApi ? ApiRewardsRepository() : _MockRewardsRepository();

MessagesRepository get messagesRepository =>
    Env.useApi ? ApiMessagesRepository() : _MockMessagesRepository();

MoodRepository get moodRepository =>
    Env.useApi ? ApiMoodRepository() : _MockMoodRepository();

class _MockAuthRepository implements AuthRepository {
  final _mock = MockAuthService();
  @override
  Future<LoginResult> login(String email, String password) async {
    final ok = await _mock.login(email, password);
    if (ok) {
      await AuthStorage.clearAll();
      clearCurrentChild();
      await AuthStorage.setToken('mock_token');
    }
    return LoginResult(success: ok);
  }
  @override
  Future<RegisterResult> register(String name, String email, String password) async {
    final ok = await _mock.register(name, email, password);
    return RegisterResult(success: ok);
  }
  @override
  Future<ForgotPasswordResult> forgotPassword(String email) => _mock.forgotPassword(email);
  @override
  Future<ResetPasswordResult> resetPassword(String token, String newPassword) => _mock.resetPassword(token, newPassword);
  @override
  Future<void> logout() async {
    _mock.logout();
    await AuthStorage.clearAll();
    clearCurrentChild();
  }
}

class _MockChildrenRepository implements ChildrenRepository {
  final _mock = MockChildrenService.instance;
  @override
  Future<ChildDto?> getMyChild({String? token}) async {
    final list = await getChildren();
    return list.isNotEmpty ? list.first : null;
  }
  @override
  Future<List<ChildDto>> getChildren() async {
    final current = _mock.currentChild;
    if (current != null) return [current];
    final list = _mock.getChildren();
    return list.map((c) => ChildDto(id: c.id, name: c.name, birthDate: '${DateTime.now().year - c.age}-01-01')).toList();
  }
  @override
  Future<ChildDto?> createChild(String name, int age) async {
    final birthDate = '${DateTime.now().year - age}-01-01';
    final dto = ChildDto(id: DateTime.now().millisecondsSinceEpoch.toString(), name: name, birthDate: birthDate);
    _mock.setCurrentChild(dto);
    return dto;
  }
  @override
  Future<ChildDto?> createChildWithBirthDate(String name, String birthDate) async {
    final dto = ChildDto(id: DateTime.now().millisecondsSinceEpoch.toString(), name: name, birthDate: birthDate);
    _mock.setCurrentChild(dto);
    return dto;
  }
  @override
  Future<ChildDto?> createChildWithAvatar(String name, String birthDate, {List<int>? imageBytes, String? imageFilename}) async {
    final dto = await createChildWithBirthDate(name, birthDate);
    if (dto != null) _mock.setCurrentChild(dto);
    return dto;
  }
  @override
  Future<ChildDto?> updateChildWithAvatar(String name, String birthDate, {List<int>? imageBytes, String? imageFilename}) async {
    final dto = await createChildWithBirthDate(name, birthDate);
    if (dto != null) _mock.setCurrentChild(dto);
    return dto;
  }
}

class _MockTasksRepository implements TasksRepository {
  final _mock = MockTasksService();
  @override
  Future<List<TaskDto>> getTasks() async {
    final list = _mock.getTasks();
    return list.map((t) => TaskDto(id: t.id, title: t.title, time: t.dueTime, points: t.points, completed: t.completed)).toList();
  }
  @override
  Future<List<TaskDto>> getTasksByDay(DateTime date) => getTasks();
  @override
  Future<TasksByDayDto?> getTasksByDayResult(DateTime date) async {
    final list = await getTasks();
    final completed = list.where((t) => t.completed == true).length;
    final points = list.where((t) => t.completed == true).fold<int>(0, (s, t) => s + t.points);
    return TasksByDayDto(totalTasks: list.length, completedCount: completed, points: points, tasks: list);
  }
  @override
  Future<TaskDto?> createTask(CreateTaskRequest request) async {
    final id = 't_${DateTime.now().millisecondsSinceEpoch}';
    _mock.addTask(MockTask(id: id, title: request.title, dueTime: request.time.length >= 5 ? request.time : '${request.time}:00', points: request.points, icon: Icons.task_alt_outlined));
    return TaskDto(id: id, title: request.title, time: request.time, points: request.points);
  }
  @override
  Future<void> completeTask(String taskId, DateTime date) async {
    _mock.toggleTask(taskId);
  }
  @override
  Future<void> updateTask(String taskId, CreateTaskRequest request) => Future.value();
  @override
  Future<void> deleteTask(String taskId) => Future.value();
  @override
  Future<void> reorderTasks(String childId, List<TaskDto> tasksInNewOrder) async {
    if (tasksInNewOrder.isEmpty) return;
    _mock.reorderByOrder(tasksInNewOrder.map((t) => t.id).toList());
  }
}

class _MockRewardsRepository implements RewardsRepository {
  final _mock = MockRewardsService();
  @override
  Future<List<RewardDto>> getRewards() async {
    final list = _mock.getRewards();
    return list.map((r) => RewardDto(id: r.id, title: r.name, costPoints: r.points, emoji: '🎁')).toList();
  }
  @override
  Future<int> getPointsBalance() async => _mock.userPoints;
  @override
  Future<RewardDto?> createReward(CreateRewardRequest request) => Future.value(null);
  @override
  Future<RewardDto?> updateReward(String rewardId, CreateRewardRequest request) => Future.value(null);
  @override
  Future<void> deleteReward(String rewardId) => Future.value();
  @override
  Future<void> redeemReward(String rewardId) => Future.value();
  @override
  Future<RewardStatementDto?> getStatement(DateTime startDate, DateTime endDate) => Future.value(null);
}

class _MockMessagesRepository implements MessagesRepository {
  late List<MessageDto> _list;

  _MockMessagesRepository() {
    var i = 0;
    _list = DefaultMessages.verses
        .map((v) => MessageDto(
              id: 'msg_${i++}',
              text: v.text,
              reference: v.reference,
              isDefault: v.isDefault,
            ))
        .toList();
  }

  @override
  Future<List<MessageDto>> getAll() async => List.from(_list);

  @override
  Future<MessageDto?> getById(String id) async {
    try {
      return _list.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<MessageDto?> getRandom() async {
    if (_list.isEmpty) return null;
    _list.shuffle();
    return _list.first;
  }

  @override
  Future<MessageDto?> getNext(String currentId) async {
    if (_list.isEmpty) return null;
    final idx = _list.indexWhere((m) => m.id == currentId);
    if (idx == -1 || idx == _list.length - 1) return _list.first;
    return _list[idx + 1];
  }

  @override
  Future<MessageDto?> create(CreateMessageRequest request) async {
    final id = 'msg_${DateTime.now().millisecondsSinceEpoch}';
    final dto = MessageDto(
      id: id,
      text: request.text,
      reference: request.reference,
      isDefault: request.isDefault,
    );
    _list.add(dto);
    return dto;
  }

  @override
  Future<MessageDto?> update(String id, UpdateMessageRequest request) async {
    final idx = _list.indexWhere((m) => m.id == id);
    if (idx == -1) return null;
    final dto = MessageDto(
      id: id,
      text: request.text,
      reference: request.reference,
      isDefault: request.isDefault,
    );
    _list[idx] = dto;
    return dto;
  }

  @override
  Future<void> delete(String id) async {
    _list.removeWhere((m) => m.id == id);
  }

  @override
  Future<void> ensureDefaultMessages() async {
    if (_list.isNotEmpty) return;
    var i = 0;
    _list = DefaultMessages.verses
        .map((v) => MessageDto(
              id: 'msg_${i++}',
              text: v.text,
              reference: v.reference,
              isDefault: v.isDefault,
            ))
        .toList();
  }
}

class _MockMoodRepository implements MoodRepository {
  DailyMoodDto? _today;

  @override
  Future<DailyMoodDto?> saveToday(String mood) async {
    _today = DailyMoodDto(
      id: 'mood_${DateTime.now().millisecondsSinceEpoch}',
      childId: '',
      mood: mood,
      date: DateTime.now().toIso8601String().substring(0, 10),
    );
    return _today;
  }

  @override
  Future<DailyMoodDto?> getToday() async => _today;
}
