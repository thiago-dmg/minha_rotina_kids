import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_routes.dart';
import '../../core/data/api/api_dtos.dart';
import '../../core/navigation/app_router.dart';
import '../../core/navigation/auth_navigation.dart';
import '../../core/di/repositories.dart';
import '../../core/network/api_client.dart' show ApiException;
import '../../core/network/auth_storage.dart';
import '../../core/state/parent_mode.dart';
import '../../core/state/theme_mode_notifier.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decorations.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/services/audio_service.dart';
import '../../core/widgets/widgets.dart';
import 'default_tasks.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> with RouteAware {
  List<TaskDto> _tasks = [];
  bool _loading = true;
  String? _error;
  int _totalTasks = 0;
  int _completedCount = 0;
  int _pointsBalance = 0;
  bool _isPreviewMode = false;
  /// Logado mas sem criança selecionada: mostrar mensagem para criar criança, não para fazer login.
  bool _hasAuthNoChild = false;
  /// Evita agendar múltiplos rechecks no build (para não entrar em loop de reload).
  bool _recheckChildScheduled = false;
  bool _isEnsuringChild = false;
  bool _loadInProgress = false;
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _fxPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _audioCompleteSubscription;
  /// Chaves de alarme já exibidas no dia (taskId|yyyy-MM-dd), para nunca repetir no mesmo dia.
  final Set<String> _shownDueAlarmKeys = <String>{};
  String _alarmDayKey = '';
  Timer? _alarmCheckTimer;

  @override
  void initState() {
    super.initState();
    _ensureChildAndLoad();
    _tts.setSpeechRate(0.85);
    _tts.setPitch(1.05);
    _alarmCheckTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _tasks.isNotEmpty) _maybeShowDueTaskDialog();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      AppRouter.routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    _alarmCheckTimer?.cancel();
    AppRouter.routeObserver.unsubscribe(this);
    _audioCompleteSubscription?.cancel();
    _audioPlayer.dispose();
    _fxPlayer.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {
    _ensureChildAndLoad();
  }

  Future<void> _stopAllAudio() async {
    _audioCompleteSubscription?.cancel();
    _audioCompleteSubscription = null;
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      await _audioPlayer.stop();
    } catch (_) {}
  }

  Future<void> _onPlayAudio(TaskDto task) async {
    if (_isPreviewMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_hasAuthNoChild
              ? 'Crie uma criança nas configurações para usar as tarefas'
              : 'Faça login para ouvir o áudio da tarefa'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final alreadyCompleted = task.completed == true;
    final pointsToShow = alreadyCompleted ? 0 : task.points;
    BuildContext? dialogCtx;
    bool completedSent = false;

    Future<void> doCompleteAndRefresh() async {
      if (alreadyCompleted || completedSent) return;
      completedSent = true;
      try {
        await tasksRepository.completeTask(task.id, DateTime.now());
        if (!mounted) return;
        final i = _tasks.indexWhere((t) => t.id == task.id);
        if (i >= 0) setState(() => _tasks[i] = _tasks[i].copyWith(completed: true));
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Não foi possível concluir a tarefa: $e'), behavior: SnackBarBehavior.floating),
          );
        }
        completedSent = false;
        return;
      }
      if (mounted) {
        _playCompletionSound();
        _refreshAfterComplete();
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        dialogCtx = ctx;
        return AudioLoadingModal(
          taskName: task.title,
          pointsEarned: pointsToShow,
          onRequestClose: () {
            if (dialogCtx != null && dialogCtx!.mounted) Navigator.of(dialogCtx!).pop();
          },
          onClose: () async {
            _tts.setCompletionHandler(() {});
            await _stopAllAudio();
            await doCompleteAndRefresh();
          },
        );
      },
    );

    /// Quando o áudio termina: só atualiza a lista (marca concluída); NÃO fecha o modal — o usuário fecha ao clicar em Fechar.
    void whenAudioDone() {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await doCompleteAndRefresh();
        if (mounted) _refreshAfterComplete();
      });
    }

    // Se já concluída hoje: tocar mensagem de incentivo com a mesma voz das tarefas (Evenlabs/cache).
    if (alreadyCompleted) {
      await AudioService.instance.playEncouragementMessage(
        _audioPlayer,
        onDone: whenAudioDone,
        onError: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Não foi possível reproduzir a mensagem.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          whenAudioDone();
        },
      );
      return;
    }

    // Tarefa não concluída: só usa asset MP3 para as 8 tarefas padrão (título exato); demais = TTS nativo.
    final useAsset = isDefaultTask(task);
    if (useAsset) {
      final text = (task.audioText ?? task.title).trim();
      if (text.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Áudio da tarefa padrão não disponível.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        whenAudioDone();
        return;
      }
      await AudioService.instance.playDefaultTaskAudio(
        task,
        _audioPlayer,
        onDone: whenAudioDone,
        onError: () {
          // Fallback: asset ausente ou falhou → TTS nativo
          AudioService.instance.playLocalTts(
            task,
            _tts,
            onDone: whenAudioDone,
            onError: () {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Áudio indisponível. Teste em um dispositivo real.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
              whenAudioDone();
            },
          );
        },
      );
    } else {
      await AudioService.instance.playLocalTts(
        task,
        _tts,
        onDone: whenAudioDone,
        onError: () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Áudio indisponível. Teste em um dispositivo real.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          whenAudioDone();
        },
      );
    }
  }

  Future<void> _ensureChildAndLoad() async {
    if (_isEnsuringChild) return;
    _isEnsuringChild = true;
    try {
      final token = await AuthStorage.getToken();
      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() {
          _tasks = getDefaultTasksAsDto();
          _loading = false;
          _isPreviewMode = true;
          _hasAuthNoChild = false;
        });
        return;
      }
      var selectedChildId = await AuthStorage.getSelectedChildId();
      if (selectedChildId != null && selectedChildId.isNotEmpty) {
        await _load();
        return;
      }
      final currentChild = await childrenRepository.getMyChild();
      if (currentChild != null) {
        await AuthStorage.setSelectedChildId(currentChild.id);
        await _load();
        return;
      }
      final children = await childrenRepository.getChildren();
      if (children.isNotEmpty) {
        await AuthStorage.setSelectedChildId(children.first.id);
        await _load();
        return;
      }
      if (!mounted) return;
      setState(() {
        _tasks = getDefaultTasksAsDto();
        _loading = false;
        _isPreviewMode = true;
        _hasAuthNoChild = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || !_hasAuthNoChild) return;
        final again = await AuthStorage.getSelectedChildId();
        if (again != null && again.isNotEmpty) _ensureChildAndLoad();
      });
    } finally {
      if (mounted) _isEnsuringChild = false;
    }
  }

  Future<void> _load() async {
    if (_loadInProgress) return;
    _loadInProgress = true;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final today = DateTime.now();
      var result = await tasksRepository.getTasksByDayResult(today);
      if (!mounted) return;
      if (result == null && Env.useApi) {
        result = TasksByDayDto(totalTasks: 0, completedCount: 0, points: 0, tasks: []);
      }
      // Backend NÃO cria tarefas padrão; o frontend chama POST para cada uma. Backend evita duplicata por título.
      if (result != null && Env.useApi && result.tasks.length < defaultTasks.length) {
        final existingTitles = result.tasks.map((t) => t.title.trim().toLowerCase()).toSet();
        for (final req in defaultTasks) {
          if (existingTitles.contains(req.title.trim().toLowerCase())) continue;
          try {
            await tasksRepository.createTask(req);
          } catch (_) {}
          if (!mounted) return;
        }
        result = await tasksRepository.getTasksByDayResult(today);
        if (!mounted) return;
      }
      if (result != null) {
        if (!mounted) return;
        final res = result;
        final tasksDeduped = _deduplicateTasksById(res.tasks);
        int pointsToShow = res.points;
        if (Env.useApi) {
          try {
            pointsToShow = await rewardsRepository.getPointsBalance();
          } catch (_) {}
        }
        if (!mounted) return;
        final completedCount = tasksDeduped.where((t) => t.completed == true).length;
        setState(() {
          _tasks = tasksDeduped;
          _totalTasks = tasksDeduped.length;
          _completedCount = completedCount;
          _pointsBalance = pointsToShow;
          _loading = false;
          _isPreviewMode = false;
          _hasAuthNoChild = false;
          _recheckChildScheduled = false;
        });
        _maybeShowDueTaskDialog();
      } else {
        if (!mounted) return;
        setState(() {
          _tasks = [];
          _totalTasks = 0;
          _completedCount = 0;
          _pointsBalance = 0;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    } finally {
      if (mounted) _loadInProgress = false;
    }
  }

  /// Remove duplicatas: por id e por título+horário (backend pode devolver mesma tarefa 2x).
  static List<TaskDto> _deduplicateTasksById(List<TaskDto> tasks) {
    final seenId = <String>{};
    final list = tasks.where((t) => seenId.add(t.id)).toList();
    final seenKey = <String>{};
    return list.where((t) => seenKey.add('${t.title.trim()}|${t.time ?? ''}')).toList();
  }

  int get _totalPoints => _tasks.where((t) => t.completed == true).fold<int>(0, (s, t) => s + t.points);

  Future<void> _playCompletionSound() async {
    try {
      await _fxPlayer.setAsset(AudioService.kidsAlertAsset);
      await _fxPlayer.seek(Duration.zero);
      await _fxPlayer.play(); // som curto, toca uma vez e para
    } catch (_) {}
  }

  /// Toca o som do alarme (modal "Hora da Tarefa!") usando o asset alarm_bell.mp3.
  Future<void> _playAlarmBellSound() async {
    try {
      await _fxPlayer.setAsset(AudioService.alarmBellAsset);
      await _fxPlayer.seek(Duration.zero);
      await _fxPlayer.play();
    } catch (_) {}
  }

  /// Janela em minutos: só dispara alarme para tarefa cujo horário está dentro dos últimos [alarmWindowMinutes].
  /// Evita disparar para todos os horários passados ao sair e voltar ao app.
  static const int _alarmWindowMinutes = 60;

  Future<void> _maybeShowDueTaskDialog() async {
    if (!mounted || _tasks.isEmpty) return;
    final now = DateTime.now();
    final dayKey = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (_alarmDayKey != dayKey) {
      _alarmDayKey = dayKey;
      _shownDueAlarmKeys.clear();
    }

    final currentMinutes = now.hour * 60 + now.minute;
    final lateTasks = _tasks.where((t) {
      if (t.completed == true) return false;
      final taskMin = _TaskCard._taskMinutes(t);
      if (taskMin <= 0) return false;
      if (currentMinutes < taskMin) return false;
      final minutesAgo = currentMinutes - taskMin;
      final alarmKey = '${t.id}|$dayKey';
      if (_shownDueAlarmKeys.contains(alarmKey)) return false;
      return minutesAgo <= _alarmWindowMinutes;
    }).toList();
    if (lateTasks.isEmpty) return;
    lateTasks.sort((a, b) => _TaskCard._taskMinutes(b).compareTo(_TaskCard._taskMinutes(a)));
    final task = lateTasks.first;
    _shownDueAlarmKeys.add('${task.id}|$dayKey');

    await _playAlarmBellSound();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _AlarmDialogContent(
        task: task,
        onFazerAgora: () {
          Navigator.of(ctx).pop();
          _onPlayAudio(task);
        },
        onDepois: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  /// Após concluir tarefa: chama GET tasks/day e GET rewards/points e atualiza a UI.
  /// Se todas as tarefas do dia foram completadas, exibe o modal de parabéns (com pequeno atraso para o modal de áudio fechar).
  Future<void> _refreshAfterComplete() async {
    try {
      final result = await tasksRepository.getTasksByDayResult(DateTime.now());
      if (!mounted || result == null) return;
      int points = result.points;
      if (Env.useApi) {
        try {
          points = await rewardsRepository.getPointsBalance();
        } catch (_) {}
      }
      if (!mounted) return;
      final tasksDeduped = _deduplicateTasksById(result.tasks);
      final completedCount = tasksDeduped.where((t) => t.completed == true).length;
      final totalTasks = tasksDeduped.length;
      setState(() {
        _tasks = tasksDeduped;
        _totalTasks = totalTasks;
        _completedCount = completedCount;
        _pointsBalance = points;
      });
      if (totalTasks > 0 && completedCount >= totalTasks) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => const CongratsModal(),
          );
        });
      }
    } catch (_) {}
  }

  void _showTaskOptionsModal(BuildContext context, TaskDto task) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
                title: Text('Excluir', style: TextStyle(color: Theme.of(ctx).colorScheme.error, fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Excluir tarefa'),
                      content: Text('Excluir "${task.title}"?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: Text('Excluir', style: TextStyle(color: Theme.of(c).colorScheme.error)),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await tasksRepository.deleteTask(task.id);
                    if (!context.mounted) return;
                    _load();
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.edit_outlined, color: Colors.black87),
                title: Text('Editar', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w500)),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditTaskBottomSheet(context, task);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static TimeOfDay _timeFromString(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return const TimeOfDay(hour: 8, minute: 0);
    final parts = timeStr.split(':');
    final h = int.tryParse(parts[0]) ?? 8;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  static String _timeToApi(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

  void _showEditTaskBottomSheet(BuildContext context, TaskDto task) {
    final titleController = TextEditingController(text: task.title);
    final pointsController = TextEditingController(text: '${task.points}');
    final emojiController = TextEditingController(text: task.emoji ?? '📌');
    TimeOfDay selectedTime = _timeFromString(task.time);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          decoration: const BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Editar tarefa', style: AppTextStyles.sectionTitle.copyWith(color: AppColors.textPrimary)),
                const SizedBox(height: 20),
                TextField(
                  controller: titleController,
                  style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                  decoration: AppDecorations.input(label: 'Título', hint: 'Ex: Jogar CS'),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Horário', style: AppTextStyles.label.copyWith(color: AppColors.blueDark)),
                  subtitle: Text(
                    '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                    style: AppTextStyles.body.copyWith(color: AppColors.textPrimary, fontSize: 18),
                  ),
                  trailing: const Icon(Icons.schedule, color: AppColors.blue),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (picked != null) setModalState(() => selectedTime = picked);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: pointsController,
                  style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                  decoration: AppDecorations.input(label: 'Pontos', hint: '25'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: emojiController,
                  style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                  decoration: AppDecorations.input(label: 'Emoji', hint: '😬'),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Salvar',
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;
                    final points = int.tryParse(pointsController.text.trim()) ?? 1;
                    final emoji = emojiController.text.trim().isEmpty ? '📌' : emojiController.text.trim();
                    await tasksRepository.updateTask(
                      task.id,
                      CreateTaskRequest(
                        title: title,
                        time: _timeToApi(selectedTime),
                        points: points < 1 ? 1 : points,
                        emoji: emoji,
                        sortOrder: task.sortOrder,
                        isActive: task.isActive,
                      ),
                    );
                    if (!context.mounted) return;
                    if (Navigator.canPop(context)) Navigator.pop(context);
                    _load();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddTaskBottomSheet(BuildContext context) {
    final titleController = TextEditingController();
    final pointsController = TextEditingController(text: '1');
    final emojiController = TextEditingController(text: '📌');
    TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final inputTheme = theme.inputDecorationTheme;
        return StatefulBuilder(
          builder: (context, setModalState) => Container(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Nova tarefa', style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: titleController,
                    style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                    decoration: InputDecoration(
                      labelText: 'Título',
                      hintText: 'Ex: Jogar CS',
                      filled: inputTheme.filled,
                      fillColor: inputTheme.fillColor,
                      border: inputTheme.border,
                      enabledBorder: inputTheme.enabledBorder,
                      focusedBorder: inputTheme.focusedBorder,
                      labelStyle: inputTheme.labelStyle,
                      hintStyle: inputTheme.hintStyle,
                      contentPadding: inputTheme.contentPadding,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Horário', style: AppTextStyles.label.copyWith(color: colorScheme.primary)),
                    subtitle: Text(
                      '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                      style: AppTextStyles.body.copyWith(color: colorScheme.onSurface, fontSize: 18),
                    ),
                    trailing: Icon(Icons.schedule, color: colorScheme.primary),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) setModalState(() => selectedTime = picked);
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pointsController,
                    style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                    decoration: InputDecoration(
                      labelText: 'Pontos',
                      hintText: '25',
                      filled: inputTheme.filled,
                      fillColor: inputTheme.fillColor,
                      border: inputTheme.border,
                      enabledBorder: inputTheme.enabledBorder,
                      focusedBorder: inputTheme.focusedBorder,
                      labelStyle: inputTheme.labelStyle,
                      hintStyle: inputTheme.hintStyle,
                      contentPadding: inputTheme.contentPadding,
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: emojiController,
                    style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                    decoration: InputDecoration(
                      labelText: 'Emoji',
                      hintText: '😬',
                      filled: inputTheme.filled,
                      fillColor: inputTheme.fillColor,
                      border: inputTheme.border,
                      enabledBorder: inputTheme.enabledBorder,
                      focusedBorder: inputTheme.focusedBorder,
                      labelStyle: inputTheme.labelStyle,
                      hintStyle: inputTheme.hintStyle,
                      contentPadding: inputTheme.contentPadding,
                    ),
                  ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Adicionar',
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;
                    final points = int.tryParse(pointsController.text.trim()) ?? 1;
                    final emoji = emojiController.text.trim().isEmpty ? '📌' : emojiController.text.trim();
                    final request = CreateTaskRequest(
                      title: title,
                      time: _timeToApi(selectedTime),
                      points: points < 1 ? 1 : points,
                      emoji: emoji,
                      isActive: true,
                    );
                    try {
                      await tasksRepository.createTask(request);
                      if (!context.mounted) return;
                      if (Navigator.canPop(context)) Navigator.pop(context);
                      _load();
                    } catch (e) {
                      if (!context.mounted) return;
                      final msg = e is ApiException ? e.message : e.toString();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = _formatDate(DateTime.now());

    if (_isPreviewMode && _hasAuthNoChild && !_loading && !_recheckChildScheduled) {
      _recheckChildScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || !_hasAuthNoChild || _loading) return;
        final id = await AuthStorage.getSelectedChildId();
        if (id != null && id.isNotEmpty) {
          _ensureChildAndLoad();
        } else {
          if (mounted) setState(() => _recheckChildScheduled = false);
        }
      });
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScreenHeader(
              title: 'Minha Rotina',
              subtitle: dateStr,
              onBack: () => Navigator.of(context).pop(),
              onMoonTap: () {
                final switchingToDark =
                    Theme.of(context).brightness == Brightness.light;
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  barrierColor: switchingToDark
                      ? const Color(0xFF121212)
                      : const Color(0xFFFAFAFA),
                  builder: (_) => ThemeModeLoadingOverlay(
                    switchingToDark: switchingToDark,
                  ),
                );
                toggleThemeMode();
              },
              onSettingsTap: () => AuthNavigation.openSettingsOrLogin(context),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'Tarefas: ',
                        style: AppTextStyles.bodySecondary.copyWith(color: Theme.of(context).colorScheme.onSurface),
                      ),
                      Text(
                        '$_completedCount/${_totalTasks > 0 ? _totalTasks : _tasks.length}',
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Text(
                        'Pontos: ',
                        style: AppTextStyles.bodySecondary.copyWith(color: Theme.of(context).colorScheme.onSurface),
                      ),
                      Text(
                        _isPreviewMode ? '$_totalPoints' : '$_pointsBalance',
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.star_rounded, color: AppColors.yellowStar, size: 20),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppButton(
                    label: 'Ver Recompensas',
                    icon: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 20),
                    variant: AppButtonVariant.gradient,
                    onPressed: () {
                      if (_isPreviewMode) {
                        if (_hasAuthNoChild) {
                          Navigator.pushNamed(context, AppRoutes.rewards).then((_) {
                            if (mounted) _load();
                          });
                        } else {
                          Navigator.pushNamed(context, AppRoutes.login);
                        }
                      } else {
                        Navigator.pushNamed(context, AppRoutes.rewards).then((_) {
                          if (mounted) _load();
                        });
                      }
                    },
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: isParentModeNotifier,
                    builder: (context, isParentMode, _) {
                      if (!isParentMode) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: InkWell(
                            onTap: () => AuthNavigation.openSettingsOrLogin(context),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppColors.bluePastel.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded, color: AppColors.blue, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Para adicionar ou editar tarefas, ative o Modo pai nas configurações.',
                                      style: AppTextStyles.bodySecondary.copyWith(
                                        fontSize: 13,
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  Icon(Icons.settings, size: 18, color: AppColors.blue),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  if (_isPreviewMode) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.bluePastel.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, color: AppColors.blue, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _hasAuthNoChild
                                  ? 'Crie uma criança nas configurações para gerenciar tarefas e recompensas.'
                                  : 'Faça login para criar e gerenciar sua rotina',
                              style: AppTextStyles.bodySecondary.copyWith(
                                fontSize: 13,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<bool>(
                valueListenable: isParentModeNotifier,
                builder: (context, isParentMode, _) {
                  return _loading
                      ? const RoutineLoading()
                      : _error != null
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _error!,
                                    style: AppTextStyles.bodySecondary.copyWith(color: Theme.of(context).colorScheme.onSurface),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  TextButton(onPressed: _load, child: const Text('Tentar de novo')),
                                ],
                              ),
                            )
                          : _isPreviewMode
                              ? ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                                  itemCount: _tasks.length,
                                  itemBuilder: (context, index) {
                                    final task = _tasks[index];
                                    return _TaskCard(
                                      key: ValueKey(task.id),
                                      index: index,
                                      task: task,
                                      onToggle: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(_hasAuthNoChild
                                                ? 'Crie uma criança nas configurações para usar as tarefas'
                                                : 'Faça login para marcar tarefas como concluídas'),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                      onAudio: () => _onPlayAudio(task),
                                      enableReorder: false,
                                      onLongPress: () {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(_hasAuthNoChild
                                                ? 'Crie uma criança nas configurações para editar ou excluir tarefas'
                                                : 'Faça login para editar ou excluir tarefas'),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                      isParentMode: isParentMode,
                                    );
                                  },
                                )
                              : ReorderableListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                                  buildDefaultDragHandles: false,
                                  proxyDecorator: (child, index, animation) {
                                    return Material(
                                      color: Colors.transparent,
                                      elevation: 0,
                                      child: child,
                                    );
                                  },
                                  itemCount: _tasks.length,
                                  onReorder: (int oldIndex, int newIndex) async {
                                    if (oldIndex == newIndex) return;
                                    final childId = await AuthStorage.getSelectedChildId();
                                    if (childId == null || childId.isEmpty) return;
                                    final adjustedNew = newIndex > oldIndex ? newIndex - 1 : newIndex;
                                    setState(() {
                                      final item = _tasks.removeAt(oldIndex);
                                      _tasks.insert(adjustedNew, item);
                                    });
                                    try {
                                      await tasksRepository.reorderTasks(childId, _tasks);
                                    } catch (e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Não foi possível salvar a ordem: $e'),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                        _load();
                                      }
                                    }
                                  },
                                  itemBuilder: (context, index) {
                                    final task = _tasks[index];
                                    return _TaskCard(
                                      key: ValueKey(task.id),
                                      index: index,
                                      task: task,
                                      onToggle: () => _onPlayAudio(task),
                                      onAudio: () => _onPlayAudio(task),
                                      onLongPress: () => _showTaskOptionsModal(context, task),
                                      isParentMode: isParentMode,
                                    );
                                  },
                                );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ValueListenableBuilder<bool>(
        valueListenable: isParentModeNotifier,
        builder: (context, isParentMode, _) {
          if (_isPreviewMode) {
            return FloatingActionButton(
              onPressed: () {
                if (_hasAuthNoChild) {
                  Navigator.pushNamed(context, AppRoutes.settings);
                } else {
                  Navigator.pushNamed(context, AppRoutes.login);
                }
              },
              backgroundColor: AppColors.bluePastel,
              child: Icon(_hasAuthNoChild ? Icons.settings : Icons.add, color: Colors.white),
            );
          }
          if (!isParentMode) return const SizedBox.shrink();
          return FloatingActionButton(
            onPressed: () => _showAddTaskBottomSheet(context),
            backgroundColor: AppColors.bluePastel,
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime d) {
    const days = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
    const months = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
    return '${days[d.weekday - 1]}, ${d.day} De ${months[d.month - 1]}';
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    super.key,
    required this.index,
    required this.task,
    required this.onToggle,
    required this.onAudio,
    this.enableReorder = true,
    this.onLongPress,
    this.isParentMode = false,
  });

  final int index;
  final TaskDto task;
  final VoidCallback onToggle;
  final VoidCallback onAudio;
  final bool enableReorder;
  final VoidCallback? onLongPress;
  final bool isParentMode;

  static String _formatTime(String? time) {
    if (time == null || time.isEmpty) return '--:--';
    final parts = time.split(':');
    if (parts.isEmpty) return '--:--';
    if (parts.length == 1) return '${parts[0].padLeft(2, '0')}:00';
    return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  }

  static bool _isTaskLate(TaskDto task) {
    if (task.completed == true) return false;
    final timeStr = task.time;
    if (timeStr == null || timeStr.isEmpty) return false;
    final parts = timeStr.split(':');
    if (parts.length < 2) return false;
    final taskHour = int.tryParse(parts[0]) ?? 0;
    final taskMin = int.tryParse(parts[1]) ?? 0;
    final now = DateTime.now();
    final taskMinutes = taskHour * 60 + taskMin;
    final currentMinutes = now.hour * 60 + now.minute;
    return currentMinutes > taskMinutes;
  }

  /// Minutos desde meia-noite para ordenar pelo horário da tarefa.
  static int _taskMinutes(TaskDto task) {
    final timeStr = task.time;
    if (timeStr == null || timeStr.isEmpty) return 0;
    final parts = timeStr.split(':');
    if (parts.length < 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  static Widget _taskIcon(TaskDto task) {
    final iconData = getTaskIcon(task.title);
    if (iconData != null) {
      return Icon(iconData, color: AppColors.blue, size: 28);
    }
    if (task.emoji != null && task.emoji!.isNotEmpty) {
      return Text(task.emoji!, style: const TextStyle(fontSize: 26));
    }
    return Icon(LucideIcons.circleDot, color: AppColors.blue, size: 28);
  }

  @override
  Widget build(BuildContext context) {
    final completed = task.completed == true;
    final isLate = _isTaskLate(task);
    final colorScheme = Theme.of(context).colorScheme;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color borderColor = isDark ? Colors.white : colorScheme.outline.withValues(alpha: 0.5);
    double borderWidth = 1;
    List<BoxShadow>? boxShadow;
    Color bgColor = colorScheme.surfaceContainerHighest;
    if (completed) {
      borderColor = AppColors.greenSecondary.withValues(alpha: 0.8);
      borderWidth = 2;
    } else if (isLate) {
      borderColor = colorScheme.onSurface.withValues(alpha: 0.3);
      borderWidth = 1;
      boxShadow = null;
      bgColor = colorScheme.surfaceContainerHighest.withValues(alpha: 0.9);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppDecorations.borderRadiusMd,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: boxShadow ?? AppDecorations.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onLongPress: isParentMode ? onLongPress : null,
          borderRadius: AppDecorations.borderRadiusMd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                if (enableReorder)
                  ReorderableDragStartListener(
                    index: index,
                    child: _GripHandle(color: colorScheme.onSurface.withValues(alpha: 0.5)),
                  )
                else
                  _GripHandle(color: colorScheme.onSurface.withValues(alpha: 0.5)),
                const SizedBox(width: 10),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(child: _taskIcon(task)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              style: AppTextStyles.cardTitle.copyWith(
                                decoration: completed ? TextDecoration.lineThrough : null,
                                color: completed
                                    ? colorScheme.onSurface.withValues(alpha: 0.6)
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (task.time != null && task.time!.isNotEmpty) ...[
                            Icon(
                              LucideIcons.clock,
                              size: 18,
                              color: isLate
                                  ? colorScheme.onSurface.withValues(alpha: 0.5)
                                  : colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatTime(task.time),
                              style: AppTextStyles.bodySecondary.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isLate
                                    ? colorScheme.onSurface.withValues(alpha: 0.5)
                                    : colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Icon(Icons.star_rounded, size: 18, color: AppColors.yellowStar),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${task.points} ponto${task.points > 1 ? 's' : ''}',
                              style: AppTextStyles.points.copyWith(
                                color: colorScheme.onSurface.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isParentMode && onLongPress != null)
                  Material(
                    color: colorScheme.surfaceContainerHighest,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: onLongPress,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.edit_outlined,
                          size: 22,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                if (isParentMode && onLongPress != null) const SizedBox(width: 4),
                Material(
                  color: AppColors.greenSecondary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: onAudio,
                    customBorder: const CircleBorder(),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(LucideIcons.volume2, color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Handle de arraste no estilo da web (GripVertical do Lucide).
class _GripHandle extends StatelessWidget {
  const _GripHandle({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Icon(LucideIcons.gripVertical, size: 22, color: color),
    );
  }
}

/// Modal "Hora da Tarefa!" com som de alarme disparado ao abrir (player dedicado).
class _AlarmDialogContent extends StatefulWidget {
  const _AlarmDialogContent({
    required this.task,
    required this.onFazerAgora,
    required this.onDepois,
  });

  final TaskDto task;
  final VoidCallback onFazerAgora;
  final VoidCallback onDepois;

  @override
  State<_AlarmDialogContent> createState() => _AlarmDialogContentState();
}

class _AlarmDialogContentState extends State<_AlarmDialogContent> {
  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Hora da Tarefa!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.blueDark,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(width: 56, height: 56, child: Center(child: _TaskCard._taskIcon(task))),
            const SizedBox(height: 12),
            Text(
              task.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.blueDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Vamos fazer essa tarefa agora?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: widget.onDepois,
                      child: const Text('Depois'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: widget.onFazerAgora,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Fazer agora!'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
