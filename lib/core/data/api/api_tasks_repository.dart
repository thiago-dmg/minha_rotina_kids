import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../network/api_client.dart' show ApiClient, ApiException;
import '../../network/auth_storage.dart';
import '../api/api_dtos.dart';
import '../repositories/tasks_repository.dart';

class ApiTasksRepository implements TasksRepository {
  final ApiClient _client = ApiClient.instance;

  Future<String?> _childId() => AuthStorage.getSelectedChildId();

  /// Extrai lista de tarefas do body: array direto ou objeto com chave data/items.
  static List<dynamic> _parseTaskList(dynamic body) {
    if (body is List<dynamic>) return body;
    if (body is Map<String, dynamic>) {
      final list = body['data'] ?? body['Data'] ?? body['items'] ?? body['Items'];
      if (list is List<dynamic>) return list;
    }
    return [];
  }

  @override
  Future<List<TaskDto>> getTasks() async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return [];
    final res = await _client.get('/children/$childId/tasks');
    if (kDebugMode) {
      debugPrint('[Tasks] GET /children/$childId/tasks -> ${res.statusCode} bodyLen=${res.body.length}');
    }
    if (res.statusCode != 200) return [];
    try {
      final decoded = jsonDecode(res.body);
      final list = _parseTaskList(decoded);
      final tasks = list.map((e) => TaskDto.fromJson(e as Map<String, dynamic>)).toList();
      if (kDebugMode) debugPrint('[Tasks] parsed ${tasks.length} tasks for childId=$childId');
      return tasks;
    } catch (e) {
      if (kDebugMode) debugPrint('[Tasks] parse error: $e');
      return [];
    }
  }

  @override
  Future<List<TaskDto>> getTasksByDay(DateTime date) async {
    final result = await getTasksByDayResult(date);
    return result?.tasks ?? [];
  }

  @override
  Future<TasksByDayDto?> getTasksByDayResult(DateTime date) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return null;
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final res = await _client.get('/children/$childId/tasks/day/$dateStr');
    if (kDebugMode) {
      debugPrint('[Tasks] GET /children/$childId/tasks/day/$dateStr -> ${res.statusCode}');
    }
    if (res.statusCode != 200) return null;
    try {
      final decoded = jsonDecode(res.body) as Map<String, dynamic>?;
      if (decoded == null) return null;
      return TasksByDayDto.fromJson(decoded);
    } catch (e) {
      if (kDebugMode) debugPrint('[Tasks] getTasksByDayResult parse error: $e');
      return null;
    }
  }

  @override
  Future<TaskDto?> createTask(CreateTaskRequest request) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return null;
    final body = request.toJson();
    body.remove('sortOrder');
    final res = await _client.post('/children/$childId/tasks', body: body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = _extractMessage(res.body);
      throw ApiException(res.statusCode, msg ?? res.body);
    }
    try {
      final json = jsonDecode(res.body) as Map<String, dynamic>?;
      return json != null ? TaskDto.fromJson(json) : null;
    } catch (_) {
      return null;
    }
  }

  static String? _extractMessage(String body) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>?;
      if (map == null) return null;
      return map['message'] as String? ?? map['Message'] as String? ?? map['title'] as String?;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> completeTask(String taskId, DateTime date) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return;
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final res = await _client.post('/children/$childId/tasks/$taskId/complete', body: {'date': dateStr});
    if (res.statusCode == 200 || res.statusCode == 409) return;
    throw ApiException(res.statusCode, res.body);
  }

  @override
  Future<void> updateTask(String taskId, CreateTaskRequest request) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return;
    final res = await _client.put('/children/$childId/tasks/$taskId', body: request.toJson());
    if (res.statusCode >= 400) throw ApiException(res.statusCode, res.body);
  }

  /// Body para PUT conforme backend: title, time, points, sortOrder, isActive, isDefaultTask (+ emoji, audioText).
  static Map<String, dynamic> _taskToUpdateBody(TaskDto task, int sortOrder) {
    var time = task.time ?? '00:00:00';
    if (time.length == 5) time = '$time:00';
    return {
      'title': task.title,
      'time': time,
      'points': task.points,
      'sortOrder': sortOrder,
      'isActive': task.isActive,
      'isDefaultTask': task.isDefaultTask,
      if (task.emoji != null) 'emoji': task.emoji,
      if (task.audioText != null) 'audioText': task.audioText,
    };
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final childId = await _childId();
    if (childId == null || childId.isEmpty) return;
    await _client.delete('/children/$childId/tasks/$taskId');
  }

  @override
  Future<void> reorderTasks(String childId, List<TaskDto> tasksInNewOrder) async {
    if (childId.isEmpty || tasksInNewOrder.isEmpty) return;
    for (var i = 0; i < tasksInNewOrder.length; i++) {
      final task = tasksInNewOrder[i];
      final body = _taskToUpdateBody(task, i);
      final res = await _client.put('/children/$childId/tasks/${task.id}', body: body);
      if (res.statusCode >= 400) throw ApiException(res.statusCode, res.body);
    }
  }
}
