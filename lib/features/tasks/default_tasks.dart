import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/data/api/api_dtos.dart';

/// Títulos exatos das 8 tarefas padrão (igual à versão web). Áudio só via ElevenLabs (audioUrl).
const Set<String> defaultTaskTitles = {
  'Acordar',
  'Escovar os dentes',
  'Tomar café',
  'Brincar',
  'Almoçar',
  'Descansar',
  'Jantar',
  'Dormir',
};

/// Retorna true se a tarefa é uma das 8 padrão (cliente não pode editar, apenas excluir; áudio é ElevenLabs).
bool isDefaultTask(TaskDto task) => defaultTaskTitles.contains(task.title.trim());

/// Tarefas padrão exibidas ao iniciar o app pela primeira vez (lista vazia).
/// Criadas no app e persistidas via API; não precisam vir do backend.
final List<CreateTaskRequest> defaultTasks = [
  CreateTaskRequest(title: 'Acordar', time: '07:00:00', points: 1, emoji: '☀️', sortOrder: 1),
  CreateTaskRequest(title: 'Escovar os dentes', time: '07:15:00', points: 1, emoji: '😊', sortOrder: 2),
  CreateTaskRequest(title: 'Tomar café', time: '07:30:00', points: 1, emoji: '☕', sortOrder: 3),
  CreateTaskRequest(title: 'Brincar', time: '09:00:00', points: 1, emoji: '❤️', sortOrder: 4),
  CreateTaskRequest(title: 'Almoçar', time: '12:00:00', points: 1, emoji: '🍴', sortOrder: 5),
  CreateTaskRequest(title: 'Descansar', time: '14:00:00', points: 1, emoji: '🛏️', sortOrder: 6),
  CreateTaskRequest(title: 'Jantar', time: '19:00:00', points: 1, emoji: '🍽️', sortOrder: 7),
  CreateTaskRequest(title: 'Dormir', time: '21:00:00', points: 1, emoji: '🌙', sortOrder: 8),
];

/// Lista de tarefas padrão como [TaskDto] para exibição (ex.: preview sem login).
List<TaskDto> getDefaultTasksAsDto() {
  return defaultTasks
      .map((r) => TaskDto(
            id: 'preview_${r.sortOrder}',
            title: r.title,
            time: r.time,
            points: r.points,
            emoji: r.emoji,
            sortOrder: r.sortOrder,
            completed: false,
          ))
      .toList();
}

/// Ícones Lucide para as tarefas padrão (igual ao taskIconMap da versão web).
/// Retorna IconData Lucide para o título; tarefas customizadas continuam usando emoji.
IconData? getTaskIcon(String title) {
  switch (title) {
    case 'Acordar':
      return LucideIcons.sun;
    case 'Escovar os dentes':
      return LucideIcons.smile;
    case 'Tomar café':
      return LucideIcons.coffee;
    case 'Brincar':
      return LucideIcons.heart;
    case 'Almoçar':
      return LucideIcons.utensils;
    case 'Descansar':
      return LucideIcons.bed;
    case 'Jantar':
      return LucideIcons.utensilsCrossed;
    case 'Dormir':
      return LucideIcons.moon;
    default:
      return null;
  }
}
