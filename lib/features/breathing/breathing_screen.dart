import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/widgets.dart';

enum BreathingPhase { inhale, hold, exhale }

class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen> with SingleTickerProviderStateMixin {
  BreathingPhase _phase = BreathingPhase.inhale;
  int _cycle = 0;
  bool _isComplete = false;
  bool _isAnimating = true;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;
  final AudioPlayer _audioPlayer = AudioPlayer();

  static const Map<BreathingPhase, String> _phaseLabels = {
    BreathingPhase.inhale: 'Inspire',
    BreathingPhase.hold: 'Segure',
    BreathingPhase.exhale: 'Solte',
  };

  static const Map<BreathingPhase, String> _phaseVoiceTexts = {
    BreathingPhase.inhale: 'Inspire bem devagar, sentindo o ar entrar suavemente.',
    BreathingPhase.hold: 'Segure um pouquinho e sinta seu corpo relaxar agora.',
    BreathingPhase.exhale: 'Solte o ar devagar e deixe as preocupações irem embora.',
  };

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      _runPhase();
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  /// Toca a frase do asset (assets/audio/voice/breathing_*.mp3). setAsset substitui a fonte anterior.
  Future<void> _playPhaseVoice(String cacheKey, String text) async {
    if (!mounted) return;
    await AudioService.instance.playBreathingVoice(
      cacheKey,
      text,
      _audioPlayer,
      onDone: () {},
      onError: () {},
    );
  }

  void _runPhase() {
    if (!_isAnimating || _isComplete) return;

    final cacheKey = _phase.name;
    _playPhaseVoice(cacheKey, _phaseVoiceTexts[_phase]!);

    // Ritmo calmo para a criança: inspirar 5s, segurar 4s, soltar 5s (harmonia com a respiração).
    // No primeiro ciclo, a primeira frase (inspire) pode demorar a carregar/gerar; dar mais tempo para não cortar.
    int durationMs = 4000;
    if (_phase == BreathingPhase.inhale) durationMs = 5000;
    if (_phase == BreathingPhase.hold) durationMs = 4000;
    if (_phase == BreathingPhase.exhale) durationMs = 5000;
    if (_cycle == 0 && _phase == BreathingPhase.inhale) durationMs = 8000;

    if (_phase == BreathingPhase.inhale) {
      _scaleController.reset();
      _scaleController.forward();
    } else if (_phase == BreathingPhase.exhale) {
      _scaleController.reset();
      _scaleController.forward();
    }

    Future.delayed(Duration(milliseconds: durationMs), () {
      if (!mounted || !_isAnimating) return;
      setState(() {
        if (_phase == BreathingPhase.inhale) {
          _phase = BreathingPhase.hold;
        } else if (_phase == BreathingPhase.hold) {
          _phase = BreathingPhase.exhale;
        } else {
          if (_cycle + 1 >= 3) {
            _isComplete = true;
            _isAnimating = false;
            unawaited(_playPhaseVoice(
              'complete',
              'Muito bem! Você respirou com calma. Agora seu corpo está mais relaxado e sua mente mais tranquila.',
            ));
          } else {
            _cycle++;
            _phase = BreathingPhase.inhale;
          }
        }
      });
      if (mounted && _isAnimating && !_isComplete) _runPhase();
    });
  }

  void _reset() {
    setState(() {
      _phase = BreathingPhase.inhale;
      _cycle = 0;
      _isComplete = false;
      _isAnimating = true;
    });
    _scaleController.reset();
    _runPhase();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE8E0F0),
              Color(0xFFFDF2F8),
              Color(0xFFEFF6FA),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.blueDark),
                onPressed: () => Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false),
                style: IconButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.all(16),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 48),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/girl-meditation.png',
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.self_improvement_rounded,
                            size: 56,
                            color: AppColors.blueAccent.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [Color(0xFF60A5FA), Color(0xFFA78BFA)],
                            ).createShader(bounds),
                            child: Text(
                              'Respiração\nMágica',
                              style: AppTextStyles.screenTitle.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 1.2,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Vamos fazer juntos uma\nrespiração mágica!',
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    if (!_isComplete) ...[
                      SizedBox(
                        height: 220,
                        child: Center(
                          child: AnimatedBuilder(
                            animation: _scaleAnimation,
                            builder: (context, child) {
                              double s = 1.0;
                              if (_phase == BreathingPhase.inhale) {
                                s = 1.0 + (_scaleAnimation.value * 0.5);
                              } else if (_phase == BreathingPhase.hold) {
                                s = 1.5;
                              } else {
                                s = 1.5 - (_scaleAnimation.value * 0.5);
                              }
                              s = s.clamp(1.0, 1.5);
                              return Transform.scale(
                                scale: s,
                                child: Container(
                                  width: 128,
                                  height: 128,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFF60A5FA),
                                        Color(0xFFA78BFA),
                                        Color(0xFFF472B6),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF9333EA).withValues(alpha: 0.4),
                                        blurRadius: 40,
                                        spreadRadius: 0,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _phaseLabels[_phase]!,
                        style: AppTextStyles.sectionTitle.copyWith(
                          fontSize: 24,
                          color: AppColors.blueDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Ciclo ${_cycle + 1} de 3',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 24),
                      const Text('🎉', style: TextStyle(fontSize: 56)),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                'Muito bem! Você respirou com calma.',
                                style: AppTextStyles.sectionTitle.copyWith(
                                  fontSize: 22,
                                  color: AppColors.blueDark,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text('❤️', style: TextStyle(fontSize: 28)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: SizedBox(
                          width: double.infinity,
                          child: AppButton(
                            label: 'Fazer de novo',
                            onPressed: _reset,
                            backgroundColor: AppColors.blueVibrant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          'Respirar ajuda o coração e a cabeça 💫',
                          style: AppTextStyles.bodySecondary.copyWith(
                            fontSize: 16,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
