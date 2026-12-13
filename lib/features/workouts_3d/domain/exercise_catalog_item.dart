class ExerciseCatalogItem {
  const ExerciseCatalogItem({
    required this.id,
    required this.name,
    required this.category,
    required this.muscleGroup,
    required this.difficulty,
    required this.equipment,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.videoSource,
    required this.modelGlbSource,
    required this.setupCues,
    required this.executionCues,
    required this.commonMistakes,
    required this.breathingCue,
    required this.proTip,
    required this.supportsPoseTracking,
    required this.estimatedKcalPerRep,
    required this.tempoLabel,
  });

  final String id;
  final String name;
  final String category;
  final String muscleGroup;
  final String difficulty;
  final String equipment;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;

  /// Asset path (`assets/videos/...`) or HTTPS `.mp4` URL.
  final String videoSource;

  /// Asset path (`assets/models/...`) or HTTPS `.glb` URL.
  final String modelGlbSource;

  final List<String> setupCues;
  final List<String> executionCues;
  final List<String> commonMistakes;
  final String breathingCue;
  final String proTip;
  final bool supportsPoseTracking;
  final double estimatedKcalPerRep;
  final String tempoLabel;
}
