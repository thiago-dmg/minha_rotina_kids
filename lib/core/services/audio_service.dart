import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import '../data/api/api_dtos.dart';

/// Retorna true se o asset existe no bundle (evita erro do ExoPlayer ao tentar decodificar stream vazio).
Future<bool> _assetExists(String path) async {
  try {
    await rootBundle.load(path);
    return true;
  } catch (_) {
    return false;
  }
}

/// Serviço de áudio: tarefas padrão e respiração = assets em assets/audio/voice/; demais = TTS local.
/// Nenhuma chamada à ElevenLabs; os MP3s devem ser gerados uma vez e colocados nos assets.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  /// Map título da tarefa padrão -> asset MP3. Coloque os arquivos em assets/audio/voice/.
  static const Map<String, String> _defaultTaskAssets = {
    'Acordar': 'assets/audio/voice/task_acordar.mp3',
    'Escovar os dentes': 'assets/audio/voice/task_escovar_os_dentes.mp3',
    'Tomar café': 'assets/audio/voice/task_tomar_cafe.mp3',
    'Brincar': 'assets/audio/voice/task_brincar.mp3',
    'Almoçar': 'assets/audio/voice/task_almocar.mp3',
    'Descansar': 'assets/audio/voice/task_descansar.mp3',
    'Jantar': 'assets/audio/voice/task_jantar.mp3',
    'Dormir': 'assets/audio/voice/task_dormir.mp3',
  };

  static const String encouragementAsset = 'assets/audio/voice/encouragement.mp3';

  static const Map<String, String> _breathingAssets = {
    'inhale': 'assets/audio/voice/breathing_inhale.mp3',
    'hold': 'assets/audio/voice/breathing_hold.mp3',
    'exhale': 'assets/audio/voice/breathing_exhale.mp3',
    'complete': 'assets/audio/voice/breathing_complete.mp3',
  };

  /// Texto padrão por título (para TTS quando não for tarefa padrão).
  static String getTextForDefaultTask(TaskDto task) {
    final fromApi = task.audioText?.trim();
    if (fromApi != null && fromApi.isNotEmpty) return fromApi;
    const texts = {
      'Acordar': 'Bom dia! É hora de acordar!',
      'Escovar os dentes': 'Vamos escovar os dentes para ficarem limpinhos e brilhantes.',
      'Tomar café': 'Hora do café da manhã! Vamos comer algo gostoso e saudável.',
      'Brincar': 'Agora é hora de brincar e se divertir!',
      'Almoçar': 'Está na hora do almoço. Vamos comer com calma e aproveitar.',
      'Descansar': 'Hora de descansar um pouquinho para renovar as energias.',
      'Jantar': 'Chegou a hora do jantar. Vamos comer juntos!',
      'Dormir': 'Boa noite! É hora de dormir e ter bons sonhos.',
    };
    return texts[task.title.trim()] ?? task.title;
  }

  /// Tarefa padrão: toca apenas do asset (assets/audio/voice/task_*.mp3). Sem chamada à API.
  Future<void> playDefaultTaskAudio(
    TaskDto task,
    AudioPlayer audioPlayer, {
    void Function()? onDone,
    void Function()? onError,
  }) async {
    final assetPath = _defaultTaskAssets[task.title.trim()];
    if (assetPath == null || !await _assetExists(assetPath)) {
      onError?.call();
      return;
    }
    StreamSubscription<PlayerState>? sub;
    try {
      sub = audioPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          sub?.cancel();
          onDone?.call();
        }
      });
      await audioPlayer.setAsset(assetPath);
      await audioPlayer.play();
    } catch (_) {
      sub?.cancel();
      onError?.call();
    }
  }

  /// Mensagem de incentivo: toca apenas do asset (assets/audio/voice/encouragement.mp3).
  Future<void> playEncouragementMessage(
    AudioPlayer audioPlayer, {
    void Function()? onDone,
    void Function()? onError,
  }) async {
    StreamSubscription<PlayerState>? sub;
    try {
      sub = audioPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          sub?.cancel();
          onDone?.call();
        }
      });
      await audioPlayer.setAsset(encouragementAsset);
      await audioPlayer.play();
    } catch (_) {
      sub?.cancel();
      onError?.call();
    }
  }

  /// Respiração Mágica: toca apenas do asset (assets/audio/voice/breathing_*.mp3). [cacheKey] = inhale, hold, exhale ou complete.
  Future<void> playBreathingVoice(
    String cacheKey,
    String text,
    AudioPlayer audioPlayer, {
    void Function()? onDone,
    void Function()? onError,
  }) async {
    final assetPath = _breathingAssets[cacheKey];
    if (assetPath == null || !await _assetExists(assetPath)) {
      onError?.call();
      return;
    }
    StreamSubscription<PlayerState>? sub;
    try {
      await audioPlayer.stop();
      await Future.delayed(const Duration(milliseconds: 80));
      sub = audioPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          sub?.cancel();
          onDone?.call();
        }
      });
      await audioPlayer.setAsset(assetPath);
      await audioPlayer.play();
    } catch (_) {
      sub?.cancel();
      onError?.call();
    }
  }

  /// Caminho do asset da música infantil (Pixabay ou similar, sem licença).
  /// Coloque o MP3 em assets/audio/kids_song.mp3.
  static const String kidsSongAsset = 'assets/audio/kids_song.mp3';

  /// Som curto de alerta infantil (ex.: sininho). Usado em modais de aviso.
  /// Coloque um MP3 curto em assets/audio/kids_alert.mp3.
  static const String kidsAlertAsset = 'assets/audio/kids_alert.mp3';

  /// Som do modal "Hora da Tarefa!" (alarme). Arquivo: assets/audio/alarm_bell.mp3.
  static const String alarmBellAsset = 'assets/audio/alarm_bell.mp3';

  /// Prepara o [AudioPlayer] para tocar a música infantil (asset).
  /// Retorna true se a fonte foi carregada; false se o asset não existir ou der erro.
  /// Depois use [audioPlayer].play() / pause() para controlar.
  /// Recomenda-se [LoopMode.one] para a música (ex.: audioPlayer.setLoopMode(LoopMode.one)).
  Future<bool> setKidsSongSource(AudioPlayer audioPlayer) async {
    try {
      await audioPlayer.setAsset(kidsSongAsset);
      await audioPlayer.setLoopMode(LoopMode.one);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Tarefa não padrão: toca com TTS do dispositivo.
  /// [onDone] e [onError] são chamados no fim.
  Future<void> playLocalTts(
    TaskDto task,
    FlutterTts tts, {
    void Function()? onDone,
    void Function()? onError,
  }) async {
    final phrase = (task.audioText ?? task.title).trim();
    final textToSpeak = phrase.isEmpty ? 'Hora de ${task.title}!' : phrase;
    try {
      await Future.delayed(const Duration(milliseconds: 1000));
      await tts.setLanguage('pt-BR');
      await tts.setSpeechRate(0.5);
      await tts.setPitch(1.0);
      tts.setCompletionHandler(() => onDone?.call());
      await tts.speak(textToSpeak);
    } catch (_) {
      onError?.call();
    }
  }
}
