import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/gemini_ai_service.dart';
import '../services/local_store_service.dart';
import '../services/notification_service.dart';
import '../services/tts_service.dart';

final localStoreServiceProvider = Provider<LocalStoreService>((ref) {
  return LocalStoreService();
});

final geminiAIServiceProvider = Provider<GeminiAIService>((ref) {
  return GeminiAIService();
});

final ttsServiceProvider = Provider<TTSService>((ref) {
  final service = TTSService();
  ref.onDispose(() {
    unawaited(service.stop());
  });
  return service;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
