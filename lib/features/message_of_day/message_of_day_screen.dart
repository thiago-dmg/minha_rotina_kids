import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/config/env.dart';
import '../../core/data/api/api_dtos.dart';
import '../../core/di/repositories.dart';
import '../../core/navigation/auth_navigation.dart';
import '../../core/network/auth_storage.dart';
import '../../core/state/parent_mode.dart';
import '../../core/state/theme_mode_notifier.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decorations.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/services/audio_service.dart';
import '../../core/widgets/widgets.dart';

class MessageOfDayScreen extends StatefulWidget {
  const MessageOfDayScreen({super.key});

  @override
  State<MessageOfDayScreen> createState() => _MessageOfDayScreenState();
}

class _MessageOfDayScreenState extends State<MessageOfDayScreen> {
  List<MessageDto> _messages = [];
  MessageDto? _highlightMessage;
  DailyMoodDto? _todayMood;
  bool _isAuthenticated = false;
  bool _loading = true;
  String? _error;
  final AudioPlayer _fxPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _fxPlayer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await AuthStorage.getToken();
      final isLogged = token != null && token.isNotEmpty;
      if (!isLogged) {
        if (!mounted) return;
        setState(() {
          _isAuthenticated = false;
          _messages = [];
          _highlightMessage = null;
          _todayMood = null;
          _loading = false;
        });
        return;
      }

      await messagesRepository.ensureDefaultMessages();
      if (Env.useApi) {
        final list = await messagesRepository.getAll();
        if (list.isEmpty) {
          await messagesRepository.ensureDefaultMessages();
        }
      }
      final list = await messagesRepository.getAll();
      MessageDto? highlight = await messagesRepository.getRandom();
      if (highlight == null && list.isNotEmpty) highlight = list.first;
      final mood = await moodRepository.getToday();
      if (!mounted) return;
      setState(() {
        _isAuthenticated = true;
        _messages = list;
        _highlightMessage = highlight;
        _todayMood = mood;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadNextHighlight() async {
    if (_highlightMessage == null) return;
    final next = await messagesRepository.getNext(_highlightMessage!.id);
    if (!mounted) return;
    setState(() => _highlightMessage = next ?? _highlightMessage);
  }

  Future<void> _onMoodTap(String mood) async {
    try {
      final saved = await moodRepository.saveToday(mood);
      if (!mounted) return;
      setState(() => _todayMood = saved);
      await _playMoodSelectedSound();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Humor registrado: $mood'), behavior: SnackBarBehavior.floating),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar: $e'), behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  Future<void> _playMoodSelectedSound() async {
    try {
      await _fxPlayer.setAsset(AudioService.kidsAlertAsset);
      await _fxPlayer.seek(Duration.zero);
      await _fxPlayer.play();
    } catch (_) {
      // Se falhar (asset ausente, player indisponível), não atrapalha a UX.
    }
  }

  void _showAddMessageSheet() {
    final textController = TextEditingController();
    final refController = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MessageFormSheet(
        textController: textController,
        refController: refController,
        title: 'Nova mensagem',
        onSave: () async {
          final text = textController.text.trim();
          final ref = refController.text.trim();
          if (text.isEmpty || ref.isEmpty) return;
          await messagesRepository.create(CreateMessageRequest(
            text: text,
            reference: ref,
            isDefault: false,
          ));
          if (!mounted) return;
          Navigator.pop(ctx);
          await _load();
        },
      ),
    );
  }

  void _showMessageOptionsModal(BuildContext context, MessageDto msg) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(ctx).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.edit_outlined, color: Theme.of(ctx).colorScheme.onSurface),
                title: const Text('Editar'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditMessageSheet(msg);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
                title: Text('Excluir', style: TextStyle(color: Theme.of(ctx).colorScheme.error, fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Excluir mensagem'),
                      content: Text('Excluir "${msg.text ?? ''}"?'),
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
                    await messagesRepository.delete(msg.id);
                    if (!mounted) return;
                    await _load();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditMessageSheet(MessageDto msg) {
    final textController = TextEditingController(text: msg.text ?? '');
    final refController = TextEditingController(text: msg.reference ?? '');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MessageFormSheet(
        textController: textController,
        refController: refController,
        title: 'Editar mensagem',
        onSave: () async {
          final text = textController.text.trim();
          final ref = refController.text.trim();
          if (text.isEmpty || ref.isEmpty) return;
          await messagesRepository.update(
            msg.id,
            UpdateMessageRequest(text: text, reference: ref, isDefault: msg.isDefault),
          );
          if (!mounted) return;
          Navigator.pop(ctx);
          await _load();
        },
      ),
    );
  }

  static String _formatDate(DateTime d) {
    const days = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
    const months = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
    return '${days[d.weekday - 1]}, ${d.day} de ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isParentMode = isParentModeNotifier.value;

    return Scaffold(
      backgroundColor: isDark ? colorScheme.surface : AppColors.screenBackgroundBlue,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScreenHeader(
              title: 'Mensagem do Dia',
              subtitle: _formatDate(DateTime.now()),
              onBack: () => Navigator.of(context).pop(),
              onMoonTap: () {
                final switchingToDark = Theme.of(context).brightness == Brightness.light;
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  barrierColor: switchingToDark ? const Color(0xFF121212) : const Color(0xFFFAFAFA),
                  builder: (_) => ThemeModeLoadingOverlay(switchingToDark: switchingToDark),
                );
                toggleThemeMode();
              },
              onSettingsTap: () => AuthNavigation.openSettingsOrLogin(context),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? colorScheme.surfaceContainerHighest : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.white : AppColors.borderLight,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.messageCircle, size: 18, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      _isAuthenticated ? 'Mensagens cadastradas' : 'Mensagens privadas',
                      style: AppTextStyles.bodySecondary.copyWith(
                        color: isDark ? colorScheme.onSurface : AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _isAuthenticated ? '${_messages.length}' : '---',
                        style: AppTextStyles.body.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: isParentModeNotifier,
              builder: (context, isParent, _) {
                if (!isParent) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
                                'Para adicionar ou editar mensagens, ative o Modo pai nas configurações.',
                                style: AppTextStyles.bodySecondary.copyWith(
                                  fontSize: 13,
                                  color: isDark ? colorScheme.onSurface : AppColors.textPrimary,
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
            const SizedBox(height: 16),
            Expanded(
              child: !_isAuthenticated
                  ? _NotLoggedMessagesCard(
                      isDark: isDark,
                      colorScheme: colorScheme,
                    )
                  : _loading
                  ? const RoutineLoading(
                      title: 'Carregando mensagens...',
                      subtitle: 'Preparando suas mensagens do dia',
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.body.copyWith(color: colorScheme.error),
                                ),
                                const SizedBox(height: 16),
                                TextButton(onPressed: _load, child: const Text('Tentar de novo')),
                              ],
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                          children: [
                            _MessageCard(
                              message: _highlightMessage,
                              isDark: isDark,
                              colorScheme: colorScheme,
                              onNext: _loadNextHighlight,
                              showActions: false,
                            ),
                            const SizedBox(height: 20),
                            _MoodSection(
                              todayMood: _todayMood,
                              isDark: isDark,
                              colorScheme: colorScheme,
                              onMoodTap: _onMoodTap,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Todas as mensagens',
                              style: AppTextStyles.sectionTitle.copyWith(
                                color: isDark ? colorScheme.onSurface : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ..._messages.map((msg) => _MessageListTile(
                                  message: msg,
                                  isDark: isDark,
                                  colorScheme: colorScheme,
                                  isParentMode: isParentMode,
                                  onTap: () => _showMessageOptionsModal(context, msg),
                                )),
                          ],
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: ValueListenableBuilder<bool>(
        valueListenable: isParentModeNotifier,
        builder: (context, isParentMode, _) {
          if (!_isAuthenticated || !isParentMode) return const SizedBox.shrink();
          return FloatingActionButton(
            onPressed: _loading ? null : _showAddMessageSheet,
            backgroundColor: colorScheme.primary,
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.message,
    required this.isDark,
    required this.colorScheme,
    required this.onNext,
    this.showActions = true,
  });

  final MessageDto? message;
  final bool isDark;
  final ColorScheme colorScheme;
  final VoidCallback onNext;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final baseText = (message?.text ?? 'Jesus cuida de você todos os dias.').trim();
    final ref = (message?.reference ?? 'Mateus 6:26').trim();
    final quoteStyle = AppTextStyles.quoteRef.copyWith(
      color: isDark ? colorScheme.onSurface.withValues(alpha: 0.8) : null,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: AppDecorations.borderRadiusLg,
        border: Border.all(color: isDark ? Colors.white : AppColors.borderLight, width: 1),
        gradient: isDark
            ? LinearGradient(
                colors: [
                  colorScheme.surfaceContainerHighest,
                  colorScheme.surfaceContainerHighest.withValues(alpha: 0.96),
                ],
              )
            : LinearGradient(
                colors: const [Color(0xFFF7FBFF), Color(0xFFEFF6FF)],
              ),
        boxShadow: AppDecorations.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.quote, size: 18, color: colorScheme.primary.withValues(alpha: 0.9)),
              const SizedBox(width: 8),
              Text(
                'Mensagem em destaque',
                style: AppTextStyles.caption.copyWith(
                  color: isDark ? colorScheme.onSurface.withValues(alpha: 0.8) : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              style: AppTextStyles.quote.copyWith(
                color: isDark ? colorScheme.onSurface : null,
              ),
              children: [
                TextSpan(text: baseText),
                TextSpan(
                  text: ' ',
                  style: quoteStyle,
                ),
                TextSpan(text: ref, style: quoteStyle),
              ],
            ),
            textAlign: TextAlign.center,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 20),
          Center(
            child: FilledButton.tonalIcon(
              onPressed: onNext,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: const Text('Próxima'),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageListTile extends StatelessWidget {
  const _MessageListTile({
    required this.message,
    required this.isDark,
    required this.colorScheme,
    required this.isParentMode,
    required this.onTap,
  });

  final MessageDto message;
  final bool isDark;
  final ColorScheme colorScheme;
  final bool isParentMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = message.text ?? '';
    final displayText = text.length > 60 ? '${text.substring(0, 60)}...' : text;
    final ref = (message.reference ?? '').trim();
    final quoteStyle = AppTextStyles.quoteRef.copyWith(
      color: isDark ? colorScheme.onSurface.withValues(alpha: 0.7) : AppColors.textSecondary,
      fontSize: 12,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppDecorations.card(
        color: isDark ? colorScheme.surfaceContainerHighest : Colors.white,
        border: Border.all(
          color: isDark ? Colors.white : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isParentMode ? onTap : null,
          borderRadius: AppDecorations.borderRadiusMd,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          style: AppTextStyles.body.copyWith(
                            color: isDark ? colorScheme.onSurface : AppColors.textPrimary,
                          ),
                          children: [
                            TextSpan(text: displayText),
                            if (ref.isNotEmpty) TextSpan(text: ' $ref', style: quoteStyle),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (isParentMode)
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: colorScheme.onSurface.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.arrowRight,
                      size: 20,
                      color: colorScheme.onSurface.withValues(alpha: 0.5),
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

class _MoodSection extends StatelessWidget {
  const _MoodSection({
    required this.todayMood,
    required this.isDark,
    required this.colorScheme,
    required this.onMoodTap,
  });

  final DailyMoodDto? todayMood;
  final bool isDark;
  final ColorScheme colorScheme;
  final void Function(String) onMoodTap;

  static const List<({String emoji, String label, Color tint})> _moods = [
    (emoji: '😄', label: 'Feliz', tint: Color(0xFF66BB6A)),
    (emoji: '😢', label: 'Triste', tint: Color(0xFF5C6BC0)),
    (emoji: '🤩', label: 'Animado', tint: Color(0xFFFF9800)),
    (emoji: '😴', label: 'Cansado', tint: Color(0xFF78909C)),
    (emoji: '😤', label: 'Bravo', tint: Color(0xFFEF5350)),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surfaceContainerHighest : Colors.white,
        borderRadius: AppDecorations.borderRadiusLg,
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.65) : const Color(0xFFE4EAF2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withValues(alpha: 0.22) : const Color(0x180F2A4A),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.heart, size: 20, color: const Color(0xFF66BB6A)),
              const SizedBox(width: 8),
              Text(
                'Como você tá hoje?',
                style: AppTextStyles.sectionTitle.copyWith(
                  color: isDark ? colorScheme.onSurface : AppColors.blueDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Escolha seu humor do dia',
            style: AppTextStyles.caption.copyWith(
              color: isDark ? colorScheme.onSurface.withValues(alpha: 0.72) : AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          if (todayMood != null) ...[
            const SizedBox(height: 6),
            Center(
              child: Text(
                'Hoje você está: ${todayMood!.mood}',
                style: AppTextStyles.caption.copyWith(
                  color: isDark ? colorScheme.onSurface.withValues(alpha: 0.85) : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: _moods
                .map((m) => SizedBox(
                      width: 98,
                      child: _MoodChip(
                        emoji: m.emoji,
                        label: m.label,
                        tint: m.tint,
                        isSelected: todayMood?.mood == m.label,
                        isDark: isDark,
                        colorScheme: colorScheme,
                        onTap: () => onMoodTap(m.label),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _MoodChip extends StatelessWidget {
  const _MoodChip({
    required this.emoji,
    required this.label,
    required this.tint,
    required this.isSelected,
    required this.isDark,
    required this.colorScheme,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color tint;
  final bool isSelected;
  final bool isDark;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = isSelected
        ? tint.withValues(alpha: isDark ? 0.28 : 0.16)
        : (isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF5F7FB));
    final borderColor = isSelected ? tint : (isDark ? Colors.white.withValues(alpha: 0.18) : const Color(0x00000000));
    final textColor = isSelected
        ? tint
        : (isDark ? colorScheme.onSurface.withValues(alpha: 0.88) : AppColors.textSecondary);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 2 : (isDark ? 1 : 0),
            ),
            boxShadow: isSelected
                ? [BoxShadow(color: tint.withValues(alpha: 0.22), blurRadius: 10, offset: const Offset(0, 3))]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: isSelected ? 0.18 : 0.10),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  emoji,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: textColor,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageFormSheet extends StatelessWidget {
  const _MessageFormSheet({
    required this.title,
    required this.textController,
    required this.refController,
    required this.onSave,
  });

  final String title;
  final TextEditingController textController;
  final TextEditingController refController;
  final Future<void> Function() onSave;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: textController,
              style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Texto',
                hintText: 'Ex: Jesus cuida de você.',
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(borderRadius: AppDecorations.borderRadiusMd),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppDecorations.borderRadiusMd,
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: refController,
              style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Referência',
                hintText: 'Ex: Mateus 6:26',
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(borderRadius: AppDecorations.borderRadiusMd),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppDecorations.borderRadiusMd,
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
              ),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Salvar',
              onPressed: () async {
                await onSave();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NotLoggedMessagesCard extends StatelessWidget {
  const _NotLoggedMessagesCard({
    required this.isDark,
    required this.colorScheme,
  });

  final bool isDark;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: AppDecorations.card(
            color: isDark ? colorScheme.surfaceContainerHighest : Colors.white,
            border: Border.all(color: isDark ? Colors.white : AppColors.borderLight, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.lock, size: 28, color: colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                'Suas mensagens são privadas',
                style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Faça login para visualizar e gerenciar suas mensagens do dia.',
                style: AppTextStyles.bodySecondary.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.8),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Ir para login',
                onPressed: () => AuthNavigation.openSettingsOrLogin(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
