import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inshape_ai/features/workouts_3d/data/exercise_media_repository.dart';

void main() {
  group('ExerciseMediaRepository', () {
    final repo = ExerciseMediaRepository();

    test('contains 12 exercises with valid local video and 3D model files', () {
      final all = repo.getAll();
      expect(all.length, 12);

      for (final item in all) {
        expect(item.setupCues, isNotEmpty);
        expect(item.executionCues, isNotEmpty);
        expect(item.commonMistakes, isNotEmpty);
        expect(item.videoSource, startsWith('assets/videos/'));
        expect(item.modelGlbSource, startsWith('assets/models/'));
        expect(File(item.videoSource).existsSync(), isTrue,
            reason: 'Missing video asset: ${item.videoSource}');
        expect(File(item.modelGlbSource).existsSync(), isTrue,
            reason: 'Missing 3D model asset: ${item.modelGlbSource}');
      }
    });

    test('filters exercises cleanly by muscle group and search query', () {
      expect(repo.filter(muscleTag: 'AI Camera').length, 6);
      expect(repo.filter(muscleTag: 'Back').length, 3);
      expect(repo.filter(query: 'deadlift').first.id, 'deadlift');
    });
  });
}
