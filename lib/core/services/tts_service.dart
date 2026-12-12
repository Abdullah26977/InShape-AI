import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Cooldown-throttled voice feedback service so coaching cues never overlap mid-rep.
class TTSService {
  TTSService({Duration cooldown = const Duration(milliseconds: 2800)})
      : _cooldown = cooldown;

  final FlutterTts _tts = FlutterTts();
  final Duration _cooldown;

  bool _initialized = false;
  bool _muted = false;
  DateTime? _lastSpokenAt;
  String? _lastCue;

  bool get isMuted => _muted;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.52);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (error) {
      debugPrint('TTS initialization unavailable: $error');
    }
  }

  void setMuted(bool muted) {
    _muted = muted;
    if (muted) {
      unawaited(stop());
    }
  }

  Future<void> speakCue(
    String message, {
    bool force = false,
  }) async {
    if (_muted || message.trim().isEmpty) return;
    await initialize();

    final now = DateTime.now();
    if (!force && _lastSpokenAt != null) {
      final elapsed = now.difference(_lastSpokenAt!);
      if (elapsed < _cooldown) {
        return;
      }
      if (_lastCue == message && elapsed < const Duration(seconds: 6)) {
        return;
      }
    }

    _lastSpokenAt = now;
    _lastCue = message;

    try {
      await _tts.stop();
      await _tts.speak(message);
    } catch (error) {
      debugPrint('TTS speak skipped: $error');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (error) {
      debugPrint('TTS stop skipped: $error');
    }
  }
}
