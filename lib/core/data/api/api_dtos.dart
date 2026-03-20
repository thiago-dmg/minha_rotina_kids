/// DTOs da API. Ajuste os nomes dos campos se a API usar PascalCase (ex.: Title -> title).
import 'dart:convert';

// ---- Auth ----
class LoginRequest {
  LoginRequest({required this.email, required this.password});
  final String email;
  final String password;
  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

class LoginResponse {
  LoginResponse({this.token});
  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    String? token = _stringFrom(json, 'token') ?? _stringFrom(json, 'Token') ??
        _stringFrom(json, 'accessToken') ?? _stringFrom(json, 'AccessToken') ??
        _stringFrom(json, 'access_token');
    if (token == null || token.isEmpty) {
      final data = json['data'] as Map<String, dynamic>? ?? json['Data'] as Map<String, dynamic>? ?? json['result'] as Map<String, dynamic>?;
      if (data != null) token = _stringFrom(data, 'token') ?? _stringFrom(data, 'Token') ?? _stringFrom(data, 'accessToken');
    }
    if (token == null || token.isEmpty) token = _findJwtInMap(json);
    return LoginResponse(token: token);
  }
  static String? _stringFrom(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v == null) return null;
    if (v is String) return v.isEmpty ? null : v;
    return v.toString();
  }
  static String? _findJwtInMap(Map<String, dynamic> m) {
    for (final key in ['token', 'Token', 'accessToken', 'access_token', 'jwt']) {
      final v = m[key];
      if (v is String && v.length > 50 && v.split('.').length == 3) return v;
    }
    for (final v in m.values) {
      if (v is String && v.length > 50 && v.split('.').length == 3) return v;
    }
    return null;
  }
  final String? token;
}

// ---- Parent (cadastro) ----
class CreateParentRequest {
  CreateParentRequest({required this.name, required this.email, required this.password});
  final String name, email, password;
  Map<String, dynamic> toJson() => {'name': name, 'email': email, 'password': password};
}

// ---- Child ----
class ChildDto {
  ChildDto({
    required this.id,
    required this.name,
    this.birthDate,
    this.avatarUrl,
  });
  factory ChildDto.fromJson(Map<String, dynamic> json) {
    return ChildDto(
      id: ChildDto._stringFromJson(json, 'id', 'Id') ?? '',
      name: ChildDto._stringFromJson(json, 'name', 'Name') ?? '',
      birthDate: ChildDto._stringFromJson(json, 'birthDate', 'BirthDate'),
      avatarUrl: ChildDto._stringFromJson(json, 'avatarUrl', 'AvatarUrl'),
    );
  }
  static String? _stringFromJson(Map<String, dynamic> json, String key, String keyPascal) {
    final v = json[key] ?? json[keyPascal];
    if (v == null) return null;
    if (v is String) return v;
    return v.toString();
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'birthDate': birthDate,
    'avatarUrl': avatarUrl,
  };
  final String id;
  final String name;
  final String? birthDate;
  final String? avatarUrl;
}

class CreateChildRequest {
  CreateChildRequest({required this.name, required this.birthDate, this.avatarUrl = ''});
  final String name;
  final String birthDate; // yyyy-MM-dd
  final String avatarUrl;
  Map<String, dynamic> toJson() => {'name': name, 'birthDate': birthDate, 'avatarUrl': avatarUrl};
}

// ---- Tasks ----
class TaskDto {
  TaskDto({
    required this.id,
    required this.title,
    this.time,
    this.points = 1,
    this.emoji,
    this.audioText,
    this.audioUrl,
    this.sortOrder = 0,
    this.isActive = true,
    this.isDefaultTask = false,
    this.completed,
  });
  factory TaskDto.fromJson(Map<String, dynamic> json) {
    return TaskDto(
      id: json['id'] as String? ?? json['Id'] as String? ?? '',
      title: json['title'] as String? ?? json['Title'] as String? ?? '',
      time: json['time'] as String? ?? json['Time'] as String?,
      points: (json['points'] ?? json['Points'] ?? 1) as int,
      emoji: json['emoji'] as String? ?? json['Emoji'] as String?,
      audioText: json['audioText'] as String? ?? json['AudioText'] as String?,
      audioUrl: json['audioUrl'] as String? ?? json['AudioUrl'] as String?,
      sortOrder: (json['sortOrder'] ?? json['SortOrder'] ?? 0) as int,
      isActive: (json['isActive'] ?? json['IsActive'] ?? true) as bool,
      isDefaultTask: (json['isDefaultTask'] ?? json['IsDefaultTask'] ?? false) as bool,
      completed: json['completed'] as bool? ?? json['Completed'] as bool? ?? json['isCompleted'] as bool? ?? json['IsCompleted'] as bool?,
    );
  }
  final String id;
  final String title;
  final String? time;
  final int points;
  final String? emoji;
  final String? audioText;
  final String? audioUrl;
  final int sortOrder;
  final bool isActive;
  /// true = tarefa padrão do sistema (áudio ElevenLabs via API); false = criada pelo usuário (TTS).
  final bool isDefaultTask;
  final bool? completed;

  TaskDto copyWith({bool? completed}) {
    return TaskDto(
      id: id,
      title: title,
      time: time,
      points: points,
      emoji: emoji,
      audioText: audioText,
      audioUrl: audioUrl,
      sortOrder: sortOrder,
      isActive: isActive,
      isDefaultTask: isDefaultTask,
      completed: completed ?? this.completed,
    );
  }
}

/// Resposta do endpoint GET /children/{childId}/tasks/day/{date}.
class TasksByDayDto {
  TasksByDayDto({
    this.date,
    required this.totalTasks,
    required this.completedCount,
    required this.points,
    required this.tasks,
  });
  factory TasksByDayDto.fromJson(Map<String, dynamic> json) {
    final tasksList = json['tasks'] as List<dynamic>? ?? json['Tasks'] as List<dynamic>? ?? [];
    return TasksByDayDto(
      date: json['date'] as String? ?? json['Date'] as String?,
      totalTasks: (json['totalTasks'] ?? json['TotalTasks'] ?? tasksList.length) as int,
      completedCount: (json['completedCount'] ?? json['CompletedCount'] ?? 0) as int,
      points: (json['points'] ?? json['Points'] ?? 0) as int,
      tasks: tasksList.map((e) => TaskDto.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
  final String? date;
  final int totalTasks;
  final int completedCount;
  final int points;
  final List<TaskDto> tasks;
}

class CreateTaskRequest {
  CreateTaskRequest({
    required this.title,
    required this.time,
    required this.points,
    this.emoji = '📌',
    this.sortOrder = 0,
    this.isActive = true,
  });
  final String title;
  final String time; // HH:mm:ss
  final int points;
  final String emoji;
  final int sortOrder;
  final bool isActive;
  Map<String, dynamic> toJson() => {
        'title': title,
        'time': time,
        'points': points,
        'emoji': emoji,
        'sortOrder': sortOrder,
        'isActive': isActive,
      };
}

// ---- Rewards ----
class RewardDto {
  RewardDto({
    required this.id,
    required this.title,
    required this.costPoints,
    this.emoji,
    this.isActive = true,
    this.isDefaultReward = false,
  });
  factory RewardDto.fromJson(Map<String, dynamic> json) {
    return RewardDto(
      id: json['id'] as String? ?? json['Id'] as String? ?? '',
      title: json['title'] as String? ?? json['Title'] as String? ?? '',
      costPoints: (json['costPoints'] ?? json['CostPoints'] ?? 0) as int,
      emoji: json['emoji'] as String? ?? json['Emoji'] as String?,
      isActive: (json['isActive'] ?? json['IsActive'] ?? true) as bool,
      isDefaultReward: (json['isDefaultReward'] ?? json['IsDefaultReward'] ?? false) as bool,
    );
  }
  final String id;
  final String title;
  final int costPoints;
  final String? emoji;
  final bool isActive;
  final bool isDefaultReward;
}

class CreateRewardRequest {
  CreateRewardRequest({
    required this.title,
    required this.costPoints,
    this.emoji = '🎁',
    this.isActive,
  });
  final String title;
  final int costPoints;
  final String emoji;
  /// Incluir como true no update para evitar que o backend faça soft-delete (IsActive = false).
  final bool? isActive;
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{'title': title, 'costPoints': costPoints, 'emoji': emoji};
    if (isActive != null) map['isActive'] = isActive;
    return map;
  }
}

/// Resposta do endpoint /children/:id/rewards/statement?startDate=&endDate=
class RewardStatementDto {
  RewardStatementDto({
    required this.period,
    required this.tasksCompleted,
    required this.rewardsRedeemed,
    required this.pointsEarned,
    required this.pointsSpent,
    required this.balance,
    this.byDay,
  });

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  factory RewardStatementDto.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] ?? json['Data'] ?? json) as Map<String, dynamic>;
    final period = data['period'] as Map<String, dynamic>? ?? data['Period'] as Map<String, dynamic>?;
    DateTime? start;
    DateTime? end;
    if (period != null) {
      final s = period['startDate'] ?? period['StartDate'];
      final e = period['endDate'] ?? period['EndDate'];
      if (s != null) start = DateTime.tryParse(s.toString());
      if (e != null) end = DateTime.tryParse(e.toString());
    }
    List<RewardStatementDayDto>? byDay;
    final byDayRaw = data['byDay'] ?? data['ByDay'];
    if (byDayRaw is List) {
      byDay = byDayRaw
          .map((e) => RewardStatementDayDto.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return RewardStatementDto(
      period: RewardStatementPeriodDto(start: start, end: end),
      tasksCompleted: _toInt(data['tasksCompleted'] ?? data['TasksCompleted']),
      rewardsRedeemed: _toInt(data['rewardsRedeemed'] ?? data['RewardsRedeemed']),
      pointsEarned: _toInt(data['pointsEarned'] ?? data['PointsEarned']),
      pointsSpent: _toInt(data['pointsSpent'] ?? data['PointsSpent']),
      balance: _toInt(data['balance'] ?? data['Balance']),
      byDay: byDay,
    );
  }

  final RewardStatementPeriodDto period;
  final int tasksCompleted;
  final int rewardsRedeemed;
  final int pointsEarned;
  final int pointsSpent;
  final int balance;
  final List<RewardStatementDayDto>? byDay;
}

/// Um dia do extrato (quando a API retorna por dia).
class RewardStatementDayDto {
  RewardStatementDayDto({
    required this.date,
    required this.tasksCompleted,
    required this.rewardsRedeemed,
    required this.pointsEarned,
    required this.pointsSpent,
    required this.balance,
    this.mood,
  });

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  factory RewardStatementDayDto.fromJson(Map<String, dynamic> json) {
    final d = json['date'] ?? json['Date'];
    DateTime? date;
    if (d != null) date = DateTime.tryParse(d.toString());
    return RewardStatementDayDto(
      date: date,
      tasksCompleted: RewardStatementDto._toInt(json['tasksCompleted'] ?? json['TasksCompleted']),
      rewardsRedeemed: RewardStatementDto._toInt(json['rewardsRedeemed'] ?? json['RewardsRedeemed']),
      pointsEarned: RewardStatementDto._toInt(json['pointsEarned'] ?? json['PointsEarned']),
      pointsSpent: RewardStatementDto._toInt(json['pointsSpent'] ?? json['PointsSpent']),
      balance: RewardStatementDto._toInt(json['balance'] ?? json['Balance']),
      mood: json['mood'] is int ? json['mood'] as int? : null,
    );
  }

  final DateTime? date;
  final int tasksCompleted;
  final int rewardsRedeemed;
  final int pointsEarned;
  final int pointsSpent;
  final int balance;
  final int? mood;
}

class RewardStatementPeriodDto {
  RewardStatementPeriodDto({this.start, this.end});
  final DateTime? start;
  final DateTime? end;
}

// ---- Message (Mensagem do Dia) ----
class MessageDto {
  MessageDto({
    required this.id,
    this.text,
    this.reference,
    this.isDefault = false,
  });
  factory MessageDto.fromJson(Map<String, dynamic> json) {
    return MessageDto(
      id: _stringFrom(json, 'id', 'Id') ?? '',
      text: json['text'] as String? ?? json['Text'] as String?,
      reference: json['reference'] as String? ?? json['Reference'] as String?,
      isDefault: (json['isDefault'] ?? json['IsDefault'] ?? false) as bool,
    );
  }
  static String? _stringFrom(Map<String, dynamic> m, String k, String kPascal) {
    final v = m[k] ?? m[kPascal];
    if (v == null) return null;
    if (v is String) return v;
    return v.toString();
  }
  final String id;
  final String? text;
  final String? reference;
  final bool isDefault;
}

class CreateMessageRequest {
  CreateMessageRequest({
    required this.text,
    required this.reference,
    this.isDefault = false,
  });
  final String text;
  final String reference;
  final bool isDefault;
  Map<String, dynamic> toJson() => {
        'text': text,
        'reference': reference,
        'isDefault': isDefault,
      };
}

class UpdateMessageRequest {
  UpdateMessageRequest({
    required this.text,
    required this.reference,
    this.isDefault = false,
  });
  final String text;
  final String reference;
  final bool isDefault;
  Map<String, dynamic> toJson() => {
        'text': text,
        'reference': reference,
        'isDefault': isDefault,
      };
}

// ---- Daily Mood (humor do dia) ----
/// Ordem dos humores na API (1-based). Deve bater com a UI em _MoodSection.moods.
const List<String> dailyMoodLabels = ['Feliz', 'Triste', 'Animado', 'Cansado', 'Bravo'];

int? moodLabelToIndex(String label) {
  final i = dailyMoodLabels.indexOf(label);
  return i >= 0 ? i + 1 : null;
}

String moodIndexToLabel(dynamic value) {
  if (value is int && value >= 1 && value <= dailyMoodLabels.length) {
    return dailyMoodLabels[value - 1];
  }
  if (value is String && value.isNotEmpty) return value;
  return '';
}

class DailyMoodDto {
  DailyMoodDto({
    required this.id,
    required this.childId,
    required this.mood,
    required this.date,
  });
  factory DailyMoodDto.fromJson(Map<String, dynamic> json) {
    final moodRaw = json['mood'] ?? json['Mood'];
    return DailyMoodDto(
      id: MessageDto._stringFrom(json, 'id', 'Id') ?? '',
      childId: MessageDto._stringFrom(json, 'childId', 'ChildId') ?? '',
      mood: moodIndexToLabel(moodRaw),
      date: json['date'] as String? ?? json['Date'] as String? ?? '',
    );
  }
  final String id;
  final String childId;
  final String mood;
  final String date;
}

class CreateDailyMoodRequest {
  CreateDailyMoodRequest({required this.mood});
  final int mood;
  Map<String, dynamic> toJson() => {'mood': mood};
}
