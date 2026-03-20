import 'package:flutter/material.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_routes.dart';
import '../../core/data/api/api_dtos.dart';
import '../../core/navigation/app_router.dart';
import '../../core/navigation/auth_navigation.dart';
import '../../core/di/repositories.dart';
import '../../core/network/auth_storage.dart';
import '../../core/state/parent_mode.dart';
import '../../core/state/theme_mode_notifier.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decorations.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import 'default_rewards.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> with RouteAware {
  List<RewardDto> _rewards = [];
  int _totalPoints = 0;
  bool _loading = true;
  String? _error;
  bool _isPreviewMode = false;
  /// Logado mas sem criança ou com erro ao carregar: mostrar criar criança, não login.
  bool _hasAuthNoChild = false;
  bool _recheckChildScheduled = false;
  bool _loadInProgress = false;

  @override
  void initState() {
    super.initState();
    _load();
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
    AppRouter.routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    // Recarrega ao voltar (ex.: depois de criar criança) para atualizar estado.
    _load();
  }

  Future<void> _load() async {
    if (_loadInProgress) return;
    _loadInProgress = true;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await AuthStorage.getToken();
      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() {
          _rewards = getDefaultRewardsAsDto();
          _totalPoints = 0;
          _loading = false;
          _isPreviewMode = true;
          _hasAuthNoChild = false;
        });
        return;
      }
      // Prioriza o storage: se já temos criança selecionada (ex.: acabou de criar), usa e carrega.
      var selectedChildId = await AuthStorage.getSelectedChildId();
      if (selectedChildId != null && selectedChildId.isNotEmpty) {
        var rewards = await rewardsRepository.getRewards();
        if (rewards.isEmpty && Env.useApi) {
          for (final req in defaultRewardsForApi) {
            await rewardsRepository.createReward(req);
            if (!mounted) return;
          }
          rewards = await rewardsRepository.getRewards();
        }
        final points = await rewardsRepository.getPointsBalance();
        if (!mounted) return;
        setState(() {
          _rewards = rewards;
          _totalPoints = points;
          _loading = false;
          _isPreviewMode = false;
          _hasAuthNoChild = false;
          _recheckChildScheduled = false;
        });
        return;
      }
      ChildDto? currentChild = await childrenRepository.getMyChild();
      if (currentChild != null) {
        await AuthStorage.setSelectedChildId(currentChild.id);
        selectedChildId = currentChild.id;
      } else {
        final children = await childrenRepository.getChildren();
        if (children.isNotEmpty) {
          await AuthStorage.setSelectedChildId(children.first.id);
          selectedChildId = children.first.id;
        }
      }
      if (selectedChildId == null || selectedChildId.isEmpty) {
        if (!mounted) return;
        setState(() {
          _rewards = getDefaultRewardsAsDto();
          _totalPoints = 0;
          _loading = false;
          _isPreviewMode = true;
          _hasAuthNoChild = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted || !_hasAuthNoChild) return;
          final again = await AuthStorage.getSelectedChildId();
          if (again != null && again.isNotEmpty) _load();
        });
        return;
      }
      var rewards = await rewardsRepository.getRewards();
      if (rewards.isEmpty && Env.useApi) {
        for (final req in defaultRewardsForApi) {
          await rewardsRepository.createReward(req);
          if (!mounted) return;
        }
        rewards = await rewardsRepository.getRewards();
      }
      final points = await rewardsRepository.getPointsBalance();
      if (!mounted) return;
      setState(() {
        _rewards = rewards;
        _totalPoints = points;
        _loading = false;
        _isPreviewMode = false;
        _hasAuthNoChild = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _rewards = getDefaultRewardsAsDto();
        _totalPoints = 0;
        _loading = false;
        _isPreviewMode = true;
        _hasAuthNoChild = true;
        _error = null;
      });
    } finally {
      if (mounted) _loadInProgress = false;
    }
  }

  void _showAddRewardBottomSheet() {
    final titleController = TextEditingController();
    final pointsController = TextEditingController();
    final emojiController = TextEditingController(text: '🎁');
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final inputTheme = theme.inputDecorationTheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
              Text('Nova recompensa', style: AppTextStyles.sectionTitle.copyWith(color: colorScheme.onSurface)),
              const SizedBox(height: 20),
              TextField(
                controller: titleController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'Título',
                  hintText: 'Ex: Ir ao parque',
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
              TextField(
                controller: pointsController,
                style: AppTextStyles.body.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: 'Pontos',
                  hintText: '10',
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
                  hintText: '🎁',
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
                  final costPoints = int.tryParse(pointsController.text.trim()) ?? 1;
                  final emoji = emojiController.text.trim().isEmpty ? '🎁' : emojiController.text.trim();
                  await rewardsRepository.createReward(
                    CreateRewardRequest(title: title, costPoints: costPoints < 1 ? 1 : costPoints, emoji: emoji),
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
    );
  }

  void _showRewardOptionsModal(BuildContext context, RewardDto reward) {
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
                      title: const Text('Excluir recompensa'),
                      content: Text('Excluir "${reward.title}"?'),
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
                    await rewardsRepository.deleteReward(reward.id);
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
                  _showEditRewardBottomSheet(context, reward);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditRewardBottomSheet(BuildContext context, RewardDto reward) {
    final titleController = TextEditingController(text: reward.title);
    final pointsController = TextEditingController(text: '${reward.costPoints}');
    final emojiController = TextEditingController(text: reward.emoji ?? '🎁');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        decoration: const BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Editar recompensa', style: AppTextStyles.sectionTitle.copyWith(color: AppColors.textPrimary)),
              const SizedBox(height: 20),
              TextField(
                controller: titleController,
                style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                decoration: AppDecorations.input(label: 'Título', hint: 'Ex: Ir ao parque'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pointsController,
                style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                decoration: AppDecorations.input(label: 'Pontos', hint: '10'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emojiController,
                style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                decoration: AppDecorations.input(label: 'Emoji', hint: '🎁'),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Salvar',
                onPressed: () async {
                  final title = titleController.text.trim();
                  if (title.isEmpty) return;
                  final costPoints = int.tryParse(pointsController.text.trim()) ?? 1;
                  final emoji = emojiController.text.trim().isEmpty ? '🎁' : emojiController.text.trim();
                  await rewardsRepository.updateReward(
                    reward.id,
                    CreateRewardRequest(
                      title: title,
                      costPoints: costPoints < 1 ? 1 : costPoints,
                      emoji: emoji,
                      isActive: true,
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
    );
  }

  static String _formatDate(DateTime d) {
    const days = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
    const months = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
    return '${days[d.weekday - 1]}, ${d.day} de ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    if (_isPreviewMode && _hasAuthNoChild && !_loading && !_recheckChildScheduled) {
      _recheckChildScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || !_hasAuthNoChild || _loading) return;
        final id = await AuthStorage.getSelectedChildId();
        if (id != null && id.isNotEmpty) {
          _load();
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
              title: 'Recompensas',
              subtitle: _formatDate(DateTime.now()),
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
              child: Row(
                children: [
                  Text(
                    'Recompensas: ',
                    style: AppTextStyles.bodySecondary.copyWith(color: Theme.of(context).colorScheme.onSurface),
                  ),
                  Text(
                    '${_rewards.length}',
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
                    '$_totalPoints',
                    style: AppTextStyles.bodySecondary.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.star_rounded, color: AppColors.yellowStar, size: 20),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_isPreviewMode) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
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
                          _hasAuthNoChild
                              ? 'Crie uma criança nas configurações para usar recompensas.'
                              : 'Faça login para resgatar e gerenciar recompensas.',
                          style: AppTextStyles.bodySecondary.copyWith(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            ValueListenableBuilder<bool>(
              valueListenable: isParentModeNotifier,
              builder: (context, isParentMode, _) {
                if (!_isPreviewMode && !isParentMode) {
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
                                'Para adicionar ou editar recompensas, ative o Modo pai nas configurações.',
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
            const SizedBox(height: 20),
            Expanded(
              child: _loading
                  ? const RoutineLoading(
                      title: 'Carregando recompensas...',
                      subtitle: 'Preparando suas recompensas',
                    )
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
                      : ValueListenableBuilder<bool>(
                          valueListenable: isParentModeNotifier,
                          builder: (context, isParentMode, _) {
                            return ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                              itemCount: _rewards.length,
                              itemBuilder: (context, index) {
                                final r = _rewards[index];
                                final canRedeem = !_isPreviewMode && _totalPoints >= r.costPoints;
                                final missing = r.costPoints - _totalPoints;
                                final canEditReward = isParentMode;
                                return _RewardCard(
                                  reward: r,
                                  totalPoints: _totalPoints,
                                  canRedeem: canRedeem,
                                  missingPoints: canRedeem ? 0 : missing,
                                  isPreviewMode: _isPreviewMode,
                                  showEditButton: canEditReward,
                                  onManage: () => _isPreviewMode
                                      ? ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(_hasAuthNoChild
                                                ? 'Crie uma criança nas configurações para editar ou excluir recompensas'
                                                : 'Faça login para editar ou excluir recompensas'),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        )
                                      : _showRewardOptionsModal(context, r),
                                  onRedeem: () async {
                                    if (_isPreviewMode) {
                                      if (_hasAuthNoChild) {
                                        Navigator.pushNamed(context, AppRoutes.settings);
                                      } else {
                                        Navigator.pushNamed(context, AppRoutes.login);
                                      }
                                      return;
                                    }
                                    try {
                                      await rewardsRepository.redeemReward(r.id);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Recompensa resgatada!'),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                      final newBalance = await rewardsRepository.getPointsBalance();
                                      if (mounted) setState(() => _totalPoints = newBalance);
                                    } catch (e) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Não foi possível resgatar: $e'),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  },
                                );
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isPreviewMode
          ? FloatingActionButton(
              onPressed: () {
                if (_hasAuthNoChild) {
                  Navigator.pushNamed(context, AppRoutes.settings);
                } else {
                  Navigator.pushNamed(context, AppRoutes.login);
                }
              },
              backgroundColor: AppColors.bluePastel,
              child: Icon(_hasAuthNoChild ? Icons.settings : Icons.login, color: Colors.white),
            )
          : ValueListenableBuilder<bool>(
              valueListenable: isParentModeNotifier,
              builder: (context, isParentMode, _) {
                if (!isParentMode) return const SizedBox.shrink();
                return FloatingActionButton(
                  onPressed: _loading ? null : _showAddRewardBottomSheet,
                  backgroundColor: AppColors.bluePastel,
                  child: const Icon(Icons.add, color: Colors.white),
                );
              },
            ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.reward,
    required this.totalPoints,
    required this.canRedeem,
    required this.missingPoints,
    required this.isPreviewMode,
    required this.showEditButton,
    required this.onManage,
    required this.onRedeem,
  });

  final RewardDto reward;
  final int totalPoints;
  final bool canRedeem;
  final int missingPoints;
  final bool isPreviewMode;
  final bool showEditButton;
  final VoidCallback onManage;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    final displayName = reward.title.length > 20 ? '${reward.title.substring(0, 20)}...' : reward.title;
    final iconData = getRewardIcon(reward);
    final iconBg = getRewardIconBackgroundColor(reward);
    final iconColor = getRewardIconColor(reward);
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(
        color: colorScheme.surfaceContainerHighest,
        border: Theme.of(context).brightness == Brightness.dark
            ? Border.all(color: Colors.white, width: 1)
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: iconData != null
                  ? Icon(iconData, size: 32, color: iconColor)
                  : (reward.emoji != null && reward.emoji!.isNotEmpty)
                      ? Text(reward.emoji!, style: const TextStyle(fontSize: 28))
                      : const Icon(Icons.card_giftcard_rounded, color: AppColors.blue, size: 28),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: AppTextStyles.cardTitle.copyWith(color: Theme.of(context).colorScheme.onSurface),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${reward.costPoints} pontos',
                  style: AppTextStyles.bodySecondary.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          if (showEditButton)
            Material(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(22),
              child: IconButton(
                icon: Icon(Icons.edit_outlined, size: 22, color: colorScheme.onSurface),
                onPressed: onManage,
                style: IconButton.styleFrom(
                  foregroundColor: colorScheme.onSurface,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            ),
          if (canRedeem)
            AppButton(
              label: 'Resgatar! 🎁',
              backgroundColor: AppColors.blueButtonReward,
              onPressed: onRedeem,
            )
          else if (isPreviewMode)
            Text(
              '${reward.costPoints} pts',
              style: AppTextStyles.bodySecondary.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Faltam',
                  style: AppTextStyles.caption.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                Text(
                  '$missingPoints',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
