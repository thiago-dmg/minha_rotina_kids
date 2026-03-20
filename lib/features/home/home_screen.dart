import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../core/constants/app_routes.dart';
import '../../core/navigation/app_router.dart';
import '../../core/data/api/api_dtos.dart';
import '../../core/di/repositories.dart';
import '../../core/navigation/auth_navigation.dart';
import '../../core/network/auth_storage.dart';
import '../../core/services/audio_service.dart';
import '../../core/state/current_child.dart';
import '../../core/state/theme_mode_notifier.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_decorations.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware, WidgetsBindingObserver {
  final AudioPlayer _kidsAudioPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _kidsAudioSub;
  bool _kidsSongLoaded = false;
  MessageDto? _messageOfDay;
  bool _messageOfDayLoading = true;
  int _avatarReloadToken = 0;

  bool _isBirthdayToday = false;
  bool _birthdayRibbonVisible = false;
  final Set<String> _dismissedBirthdayRibbonKeys = <String>{};
  String? _birthdayDayKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSelectedChild();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowRebuildMessage());
    WidgetsBinding.instance.addPostFrameCallback((_) => _startKidsMusicIfAvailable());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMessageOfDay());
    _kidsAudioSub = _kidsAudioPlayer.playerStateStream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadMessageOfDay() async {
    try {
      await messagesRepository.ensureDefaultMessages();
      final msg = await messagesRepository.getRandom();
      if (!mounted) return;
      setState(() {
        _messageOfDay = msg;
        _messageOfDayLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _messageOfDayLoading = false);
    }
  }

  /// Inicia a música infantil ao carregar a home (sem mostrar erro se o asset não existir).
  Future<void> _startKidsMusicIfAvailable() async {
    if (!mounted) return;
    final ok = await AudioService.instance.setKidsSongSource(_kidsAudioPlayer);
    if (!mounted) return;
    if (ok) await _kidsAudioPlayer.play();
  }

  Future<void> _maybeShowRebuildMessage() async {
    final seen = await AuthStorage.getRebuildMessageSeen();
    if (seen || !mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        content: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF2D2D3D),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Estamos reconstruindo o Minha Rotina Kids para trazer melhorias e corrigir problemas. Por isso sua rotina precisará ser criada novamente. Isso levará menos de 1 minuto ❤️',
                style: TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 16),
              const Text(
                'Quem já tinha conta pode usar "Esqueci a senha" na tela de login para reativar.',
                style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Entendi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    await AuthStorage.setRebuildMessageSeen();
  }

  @override
  void dispose() {
    _kidsAudioSub?.cancel();
    _kidsAudioPlayer.dispose();
    WidgetsBinding.instance.removeObserver(this);
    AppRouter.routeObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _onKidsMusicTap() async {
    final playing = _kidsAudioPlayer.playing;
    if (playing) {
      await _kidsAudioPlayer.pause();
      return;
    }
    if (!_kidsSongLoaded) {
      final ok = await AudioService.instance.setKidsSongSource(_kidsAudioPlayer);
      if (!mounted) return;
      if (!ok) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Adicione um MP3 em assets/audio/kids_song.mp3 (ex.: música do Pixabay).',
              ),
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }
      _kidsSongLoaded = true;
    }
    await _kidsAudioPlayer.play();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSelectedChild();
    } else {
      _kidsAudioPlayer.pause();
    }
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
  void didPopNext() {
    if (mounted) setState(() => _avatarReloadToken++);
    _loadSelectedChild();
  }

  @override
  void didPushNext() {
    _kidsAudioPlayer.pause();
  }

  Future<void> _loadSelectedChild() async {
    try {
      final child = await childrenRepository.getMyChild();
      if (child != null) {
        await AuthStorage.setSelectedChildId(child.id);
        await AuthStorage.setCachedChild(child);
        if (!mounted) return;
        final birthdayToday = _isBirthdayTodayFor(child);
        final dayKey = _todayDayKey();
        final ribbonKey = '${child.id}|$dayKey';
        final ribbonVisible = birthdayToday && !_dismissedBirthdayRibbonKeys.contains(ribbonKey);
        setState(() {
          _isBirthdayToday = birthdayToday;
          _birthdayRibbonVisible = ribbonVisible;
          _birthdayDayKey = dayKey;
        });
        setCurrentChild(child);
        return;
      }
    } catch (_) {}
    final cached = await AuthStorage.getCachedChild();
    if (!mounted) return;
    if (cached != null) {
      final birthdayToday = _isBirthdayTodayFor(cached);
      final dayKey = _todayDayKey();
      final ribbonKey = '${cached.id}|$dayKey';
      final ribbonVisible = birthdayToday && !_dismissedBirthdayRibbonKeys.contains(ribbonKey);
      setState(() {
        _isBirthdayToday = birthdayToday;
        _birthdayRibbonVisible = ribbonVisible;
        _birthdayDayKey = dayKey;
      });
      setCurrentChild(cached);
    } else {
      if (currentChildNotifier.value == null) clearCurrentChild();
      setState(() {
        _isBirthdayToday = false;
        _birthdayRibbonVisible = false;
        _birthdayDayKey = null;
      });
    }
  }

  bool _isBirthdayTodayFor(ChildDto child) {
    final birth = child.birthDate?.trim();
    if (birth == null || birth.isEmpty) return false;
    // birthDate esperado pela API no formato yyyy-MM-dd.
    final parts = birth.split('-');
    if (parts.length != 3) return false;
    final birthMonth = int.tryParse(parts[1]);
    final birthDay = int.tryParse(parts[2]);
    if (birthMonth == null || birthDay == null) return false;
    final now = DateTime.now();
    return birthMonth == now.month && birthDay == now.day;
  }

  String _todayDayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  void _closeBirthdayRibbon(ChildDto child) {
    if (!mounted) return;
    final dayKey = _birthdayDayKey ?? _todayDayKey();
    final ribbonKey = '${child.id}|$dayKey';
    _dismissedBirthdayRibbonKeys.add(ribbonKey);
    setState(() {
      _birthdayRibbonVisible = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? const Color(0xFF1E1E2E)
        : AppColors.screenBackground;
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                color: backgroundColor,
                child: Row(
                  children: [
                    _HeaderCircleButton(
                      backgroundColor: AppColors.greenLight,
                      icon: _kidsAudioPlayer.playing ? Icons.pause : Icons.play_arrow,
                      onTap: _onKidsMusicTap,
                    ),
                    const Spacer(),
                    _HeaderCircleButton(
                      backgroundColor: AppColors.bluePastel,
                      icon: Icons.nightlight_round,
                      iconColor: AppColors.blueDark,
                      onTap: () {
                        final switchingToDark =
                            Theme.of(context).brightness == Brightness.light;
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => ThemeModeLoadingOverlay(
                            switchingToDark: switchingToDark,
                          ),
                        );
                        toggleThemeMode();
                      },
                    ),
                    const SizedBox(width: 6),
                    _HeaderCircleButton(
                      backgroundColor: AppColors.bluePastel,
                      icon: Icons.settings,
                      iconColor: AppColors.blueDark,
                      onTap: () async {
                        await AuthNavigation.openSettingsOrLogin(context);
                        if (mounted) _loadSelectedChild();
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 0)),
            SliverToBoxAdapter(child: SizedBox(height: 12)),
            SliverToBoxAdapter(
              child: ValueListenableBuilder<ChildDto?>(
                valueListenable: currentChildNotifier,
                builder: (ctx, child, __) {
                  final hasChild = child != null && child.name.isNotEmpty;
                  if (hasChild &&
                      !_messageOfDayLoading &&
                      _messageOfDay != null &&
                      (_messageOfDay!.text ?? '').trim().isNotEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _MessageOfDayCard(
                        message: _messageOfDay!,
                        birthdayRibbonChildName:
                            _birthdayRibbonVisible ? child.name : null,
                        onBirthdayRibbonClose:
                            _birthdayRibbonVisible ? () => _closeBirthdayRibbon(child) : null,
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoutes.messageOfDay),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverToBoxAdapter(
              child: Center(child: _LogoWithSparkles()),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(
              child: ValueListenableBuilder<ChildDto?>(
                valueListenable: currentChildNotifier,
                builder: (ctx, child, __) {
                  final hasChild = child != null && child.name.isNotEmpty;
                  final hasAvatar = hasChild &&
                      child!.avatarUrl != null &&
                      child.avatarUrl!.isNotEmpty;
                  final initial = (child?.name.isNotEmpty == true)
                      ? child!.name.trim().toUpperCase().substring(0, 1)
                      : null;
                  if (!hasChild) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        'Oi! Que bom ter você aqui. Crie sua conta para começar.',
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 16,
                          color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.85),
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(ctx).colorScheme.primary.withValues(alpha: 0.5),
                            width: 3,
                          ),
                          color: Theme.of(ctx).colorScheme.surface,
                          boxShadow: AppDecorations.cardShadow,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasAvatar
                            ? AvatarNetworkImage(
                                avatarUrl: '${child!.avatarUrl!}${child.avatarUrl!.contains('?') ? '&' : '?'}v=$_avatarReloadToken',
                                size: 96,
                                fallbackInitial: initial,
                              )
                            : Center(
                                child: Text(
                                  initial!,
                                  style: TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(ctx).colorScheme.primary,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: AppTextStyles.greeting.copyWith(
                              color: Theme.of(ctx).colorScheme.onSurface,
                            ),
                            children: [
                              const TextSpan(text: 'Olá, '),
                              TextSpan(
                                text: child!.name,
                                style: AppTextStyles.greeting.copyWith(
                                  color: AppColors.blueDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const TextSpan(text: '! Que bom te ver.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppNavButton(
                        title: 'Minha Rotina',
                        icon: LucideIcons.listChecks,
                        backgroundColor: AppColors.greenLight,
                        foregroundColor: AppColors.greenDark,
                        accentColor: AppColors.green,
                        onTap: () => Navigator.pushNamed(context, AppRoutes.tasks),
                      ),
                      const SizedBox(height: 16),
                      AppNavButton(
                        title: 'Recompensas',
                        icon: LucideIcons.gift,
                        backgroundColor: AppColors.cardBackground,
                        foregroundColor: AppColors.textPrimary,
                        accentColor: AppColors.yellowStar,
                        onTap: () => Navigator.pushNamed(context, AppRoutes.rewards),
                      ),
                      const SizedBox(height: 16),
                      AppNavButton(
                        title: 'Mensagem do Dia',
                        icon: LucideIcons.bookOpen,
                        backgroundColor: AppColors.bluePastel,
                        foregroundColor: AppColors.blueDark,
                        accentColor: AppColors.blue,
                        onTap: () => Navigator.pushNamed(context, AppRoutes.messageOfDay),
                      ),
                      const SizedBox(height: 16),
                      AppNavButton(
                        title: 'Respiração Mágica',
                        icon: LucideIcons.wind,
                        backgroundColor: AppColors.blueVibrant,
                        foregroundColor: Colors.white,
                        accentColor: Colors.white,
                        onTap: () => Navigator.pushNamed(context, AppRoutes.breathing),
                      ),
                      const SizedBox(height: 32),
                      _SupportCard(),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}

/// Botão circular do header (estilo da referência: verde claro ou azul claro, ícone outline escuro).
class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.backgroundColor,
    required this.icon,
    this.iconColor,
    required this.onTap,
  });

  final Color backgroundColor;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = iconColor ?? AppColors.greenDark;
    return Material(
      color: backgroundColor,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: Icon(icon, size: 24, color: fg),
        ),
      ),
    );
  }
}

/// Logo com sparkles animados dos lados (estilo referência).
class _LogoWithSparkles extends StatefulWidget {
  @override
  State<_LogoWithSparkles> createState() => _LogoWithSparklesState();
}

class _LogoWithSparklesState extends State<_LogoWithSparkles>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _animation,
          builder: (_, child) => Opacity(
            opacity: _animation.value,
            child: Icon(
              Icons.auto_awesome,
              size: 40,
              color: AppColors.blueAccent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 250),
          child: Image.asset(
            'assets/images/logo-kids.png',
            height: 90,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/images/logo.png',
              height: 90,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const LogoTitle(),
            ),
          ),
        ),
        const SizedBox(width: 12),
        AnimatedBuilder(
          animation: _animation,
          builder: (_, child) => Opacity(
            opacity: _animation.value,
            child: Icon(
              Icons.auto_awesome,
              size: 40,
              color: AppColors.blueAccent,
            ),
          ),
        ),
      ],
    );
  }
}

class _SupportCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.card(
        color: isDark ? colorScheme.surfaceContainerHighest : null,
        border: isDark ? Border.all(color: Colors.white, width: 1) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('❤️', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 6),
              const Text('👜', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Apoie o Minha Rotina Kids',
                  style: AppTextStyles.sectionTitle.copyWith(
                    color: isDark ? colorScheme.onSurface : AppColors.textSecondary,
                    fontSize: 17,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Sua contribuição voluntária ajuda o app a continuar gratuito.',
            style: AppTextStyles.bodySecondary.copyWith(
              color: isDark ? colorScheme.onSurface.withValues(alpha: 0.85) : AppColors.textTertiary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: 'Quero contribuir',
              backgroundColor: AppColors.blueSupportButton,
              onPressed: () => Navigator.pushNamed(context, AppRoutes.donation),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageOfDayCard extends StatelessWidget {
  const _MessageOfDayCard({
    required this.message,
    this.birthdayRibbonChildName,
    this.onBirthdayRibbonClose,
    required this.onTap,
  });

  final MessageDto message;
  /// Se preenchido, exibe a tarja de aniversário com destaque no nome.
  final String? birthdayRibbonChildName;
  final VoidCallback? onBirthdayRibbonClose;
  final VoidCallback onTap;

  bool get _birthdayRibbon => birthdayRibbonChildName != null;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = (message.text ?? '').trim();
    if (text.isEmpty) return const SizedBox.shrink();

    final ref = (message.reference ?? '').trim();

    final cardBg = isDark
        ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.92)
        : AppColors.cardBackground;
    final cardBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : AppColors.borderLight;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _birthdayRibbon ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder, width: 1),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black.withValues(alpha: 0.18) : Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_birthdayRibbon) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.greenLight.withValues(alpha: 0.22)
                        : AppColors.greenLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? AppColors.greenSecondary.withValues(alpha: 0.45)
                          : AppColors.green.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cake_rounded,
                        size: 20,
                        color: isDark
                            ? AppColors.greenPastel
                            : AppColors.greenDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: AppTextStyles.bodySecondary.copyWith(
                              fontSize: 13,
                              color: isDark
                                  ? colorScheme.onSurface.withValues(alpha: 0.92)
                                  : AppColors.greenDark,
                              fontWeight: FontWeight.w600,
                            ),
                            children: [
                              const TextSpan(text: 'Parabéns, '),
                              TextSpan(
                                text: birthdayRibbonChildName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppColors.greenPastel
                                      : AppColors.green,
                                ),
                              ),
                              const TextSpan(text: '! 🎉'),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: onBirthdayRibbonClose,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: isDark
                              ? colorScheme.onSurface.withValues(alpha: 0.75)
                              : AppColors.greenDark,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        tooltip: 'Fechar',
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      LucideIcons.messageCircle,
                      size: 20,
                      color: isDark
                          ? colorScheme.onSurface.withValues(alpha: 0.75)
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Mensagem do dia',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            letterSpacing: 0.4,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? colorScheme.onSurface.withValues(alpha: 0.65)
                                : AppColors.textHint,
                          ),
                        ),
                        const SizedBox(height: 6),
                        RichText(
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: AppTextStyles.body.copyWith(
                              color: isDark
                                  ? colorScheme.onSurface.withValues(alpha: 0.92)
                                  : AppColors.textPrimary,
                              fontSize: 15,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                            ),
                            children: [
                              TextSpan(text: text),
                              if (ref.isNotEmpty)
                                TextSpan(
                                  text: ' $ref',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                    color: isDark
                                        ? colorScheme.onSurface.withValues(alpha: 0.78)
                                        : AppColors.greenDark,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.inputBackground,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : AppColors.borderLight,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'Ver mais',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? colorScheme.onSurface.withValues(alpha: 0.88)
                              : AppColors.greenDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

