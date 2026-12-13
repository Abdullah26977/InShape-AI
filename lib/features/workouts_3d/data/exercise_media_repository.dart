import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/exercise_catalog_item.dart';

final exerciseMediaRepositoryProvider = Provider<ExerciseMediaRepository>((ref) {
  return ExerciseMediaRepository();
});

/// Central library of animated exercise videos, 3D muscle models, and clear form guides.
class ExerciseMediaRepository {
  static const List<String> muscleFilterTags = [
    'All',
    'AI Camera',
    'Legs',
    'Chest',
    'Back',
    'Shoulders',
    'Arms',
    'Core',
  ];

  static const Map<String, ExerciseCatalogItem> _catalog = {
    'squat': ExerciseCatalogItem(
      id: 'squat',
      name: 'Bodyweight / Goblet Squat',
      category: 'Lower Body Power',
      muscleGroup: 'Legs',
      difficulty: 'Beginner',
      equipment: 'Bodyweight or Dumbbell',
      primaryMuscles: ['Quads', 'Glutes'],
      secondaryMuscles: ['Hamstrings', 'Lower Back', 'Core'],
      videoSource: 'assets/videos/squat_loop.mp4',
      modelGlbSource: 'assets/models/squat_muscles.glb',
      setupCues: [
        'Stand with feet shoulder-width apart and toes turned slightly outward.',
        'Tighten your stomach like you are bracing for a light punch.',
        'Look straight ahead so your chest and neck stay tall.',
      ],
      executionCues: [
        'Push your hips back and bend your knees smoothly together.',
        'Lower down for 2 to 3 seconds until your thighs are parallel to the floor.',
        'Push hard through the middle of your feet to stand back up.',
      ],
      commonMistakes: [
        'Letting your knees cave inward as you push up.',
        'Rounding your lower back or leaning your chest way too far forward.',
        'Stopping too high instead of reaching full parallel depth.',
      ],
      breathingCue: 'Breathe in on the way down, breathe out hard as you stand up.',
      proTip: 'Keep your heels flat on the floor throughout the whole movement.',
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.45,
      tempoLabel: '3-1-1-0',
    ),
    'pushup': ExerciseCatalogItem(
      id: 'pushup',
      name: 'Strict Push-Up',
      category: 'Upper Body Push',
      muscleGroup: 'Chest',
      difficulty: 'Beginner',
      equipment: 'Bodyweight',
      primaryMuscles: ['Chest', 'Front Shoulders'],
      secondaryMuscles: ['Triceps', 'Core'],
      videoSource: 'assets/videos/pushup_loop.mp4',
      modelGlbSource: 'assets/models/pushup_muscles.glb',
      setupCues: [
        'Place hands slightly wider than shoulder width with fingers spread.',
        'Form a straight line from your head through your hips to your ankles.',
        'Squeeze your glutes and abs before bending your elbows.',
      ],
      executionCues: [
        'Lower your chest toward the floor with elbows tucked at about 45 degrees.',
        'Pause for a moment when elbows hit 90 degrees.',
        'Press the floor away evenly until arms lock out cleanly.',
      ],
      commonMistakes: [
        'Flaring elbows wide out at 90 degrees like a T-shape.',
        'Letting your hips sag down or pike high up in the air.',
        'Doing quick half-reps without going all the way down.',
      ],
      breathingCue: 'Inhale as you lower down, exhale sharply as you press up.',
      proTip: 'Imagine screwing your palms into the floor to keep shoulders safe.',
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.38,
      tempoLabel: '2-1-1-0',
    ),
    'bicep_curl': ExerciseCatalogItem(
      id: 'bicep_curl',
      name: 'Strict Dumbbell Curl',
      category: 'Arm Strength',
      muscleGroup: 'Arms',
      difficulty: 'Beginner',
      equipment: 'Dumbbells',
      primaryMuscles: ['Biceps', 'Brachialis'],
      secondaryMuscles: ['Forearms'],
      videoSource: 'assets/videos/bicep_curl_loop.mp4',
      modelGlbSource: 'assets/models/bicep_curl_muscles.glb',
      setupCues: [
        'Stand tall with knees slightly soft and shoulders pulled back.',
        'Pin both elbows tight against your ribs.',
        'Start with arms straight down without swinging the weights.',
      ],
      executionCues: [
        'Curl the weights up by bending only at the elbows.',
        'Squeeze your biceps hard at the top for 1 full second.',
        'Lower the weights slowly over 2 to 3 seconds under full control.',
      ],
      commonMistakes: [
        'Swinging your back to throw heavy weights upward.',
        'Letting your elbows drift forward away from your ribs.',
        'Dropping the weights fast instead of controlling the descent.',
      ],
      breathingCue: 'Exhale while curling up, inhale slowly as you lower.',
      proTip: 'Slowing down the lowering phase builds more arm size and strength.',
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.25,
      tempoLabel: '2-1-3-0',
    ),
    'lunge': ExerciseCatalogItem(
      id: 'lunge',
      name: 'Alternating Lunge',
      category: 'Single-Leg Strength',
      muscleGroup: 'Legs',
      difficulty: 'Beginner',
      equipment: 'Bodyweight or Dumbbells',
      primaryMuscles: ['Glutes', 'Quads'],
      secondaryMuscles: ['Hamstrings', 'Calves', 'Core'],
      videoSource: 'assets/videos/lunge_loop.mp4',
      modelGlbSource: 'assets/models/lunge_muscles.glb',
      setupCues: [
        'Stand tall with feet hip-width apart for solid balance.',
        'Keep your chest upright and shoulders over your hips.',
        'Step forward or backward cleanly into a split stance.',
      ],
      executionCues: [
        'Drop your back knee straight toward the floor until both knees bend ~90 degrees.',
        'Keep your front shin steady over your midfoot.',
        'Push strongly through your front heel to return to standing.',
      ],
      commonMistakes: [
        'Leaning your upper body too far over the front leg.',
        'Letting the front knee collapse inward.',
        'Stepping too narrow like walking on a tightrope.',
      ],
      breathingCue: 'Breathe in as you step down, breathe out as you push back up.',
      proTip: 'Step slightly wider than hip-width if balance feels shaky.',
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.42,
      tempoLabel: '2-1-1-0',
    ),
    'shoulder_press': ExerciseCatalogItem(
      id: 'shoulder_press',
      name: 'Overhead Shoulder Press',
      category: 'Shoulder & Push',
      muscleGroup: 'Shoulders',
      difficulty: 'Intermediate',
      equipment: 'Dumbbells or Barbell',
      primaryMuscles: ['Front Delts', 'Side Delts'],
      secondaryMuscles: ['Triceps', 'Upper Chest', 'Core'],
      videoSource: 'assets/videos/shoulder_press_loop.mp4',
      modelGlbSource: 'assets/models/shoulder_press_muscles.glb',
      setupCues: [
        'Hold weights right at shoulder height with forearms straight up.',
        'Tighten your abs and glutes so your lower back does not arch.',
        'Keep elbows slightly angled forward in front of your body.',
      ],
      executionCues: [
        'Press the weights straight overhead until arms are fully extended.',
        'Keep your head neutral without poking your chin forward.',
        'Lower steadily back to shoulder level with control.',
      ],
      commonMistakes: [
        'Leaning back and arching the lower spine during heavy reps.',
        'Shrugging your shoulders up toward your ears.',
        'Cutting the top of the press short before locking out.',
      ],
      breathingCue: 'Brace your core, press up while exhaling, inhale on the way down.',
      proTip: 'Squeeze your glutes hard — it instantly locks your spine neutral.',
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.34,
      tempoLabel: '2-0-1-1',
    ),
    'deadlift': ExerciseCatalogItem(
      id: 'deadlift',
      name: 'Romanian / Barbell Deadlift',
      category: 'Posterior Chain Power',
      muscleGroup: 'Back',
      difficulty: 'Intermediate',
      equipment: 'Barbell or Dumbbells',
      primaryMuscles: ['Hamstrings', 'Glutes'],
      secondaryMuscles: ['Lower Back', 'Lats', 'Forearms'],
      videoSource: 'assets/videos/deadlift_loop.mp4',
      modelGlbSource: 'assets/models/deadlift_muscles.glb',
      setupCues: [
        'Stand with feet hip-width apart and hold the bar close to your thighs.',
        'Pull your shoulder blades down and back to keep your chest proud.',
        'Unlock your knees slightly without turning it into a squat.',
      ],
      executionCues: [
        'Push your hips straight back like closing a car door with your glutes.',
        'Slide the bar down close to your shins until you feel a deep hamstring stretch.',
        'Drive your hips forward powerfully to stand tall and squeeze glutes.',
      ],
      commonMistakes: [
        'Rounding the lower back instead of keeping the spine flat.',
        'Letting the barbell drift far forward away from your legs.',
        'Hyperextending the back too far at the top lockout.',
      ],
      breathingCue: 'Take a deep breath at the top, brace during the hinge, exhale at lockout.',
      proTip: 'Keep your back completely flat — stop lowering once hips stop moving back.',
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.52,
      tempoLabel: '3-1-1-0',
    ),
    'bench_press': ExerciseCatalogItem(
      id: 'bench_press',
      name: 'Dumbbell Chest Press',
      category: 'Upper Body Push',
      muscleGroup: 'Chest',
      difficulty: 'Beginner',
      equipment: 'Dumbbells & Bench',
      primaryMuscles: ['Chest', 'Triceps'],
      secondaryMuscles: ['Front Delts'],
      videoSource: 'assets/videos/bench_press_loop.mp4',
      modelGlbSource: 'assets/models/bench_press_muscles.glb',
      setupCues: [
        'Lie flat on the bench with both feet planted firmly on the floor.',
        'Pull your shoulder blades together and press them into the bench.',
        'Hold dumbbells directly over your mid-chest.',
      ],
      executionCues: [
        'Lower the weights steadily with elbows angled about 45 degrees from ribs.',
        'Pause briefly right at chest height for a clean stretch.',
        'Drive weights up smoothly in a slight arc without banging them together.',
      ],
      commonMistakes: [
        'Flaring elbows wide out straight from your shoulders.',
        'Bouncing weights quickly off your chest.',
        'Lifting your feet off the floor and losing base stability.',
      ],
      breathingCue: 'Inhale while lowering to chest, exhale strongly on the press.',
      proTip: 'Keep your wrists stacked directly above your elbows at the bottom.',
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.40,
      tempoLabel: '2-1-1-0',
    ),
    'pullup': ExerciseCatalogItem(
      id: 'pullup',
      name: 'Pull-Up / Chin-Up',
      category: 'Vertical Back Pull',
      muscleGroup: 'Back',
      difficulty: 'Intermediate',
      equipment: 'Pull-Up Bar',
      primaryMuscles: ['Lats', 'Upper Back'],
      secondaryMuscles: ['Biceps', 'Forearms', 'Core'],
      videoSource: 'assets/videos/pullup_loop.mp4',
      modelGlbSource: 'assets/models/pullup_muscles.glb',
      setupCues: [
        'Grip the bar just outside shoulder width with palms facing forward or toward you.',
        'Hang with straight arms, then pull shoulders down away from your ears.',
        'Cross or point legs slightly forward and keep core tight.',
      ],
      executionCues: [
        'Drive your elbows straight down toward your ribs to lift your chest to the bar.',
        'Pause at the top once your chin clears the bar cleanly.',
        'Lower all the way down under control for a full lat stretch.',
      ],
      commonMistakes: [
        'Kicking or swinging your legs to cheat upward.',
        'Doing half-reps without extending your arms at the bottom.',
        'Letting your shoulders roll forward at the top.',
      ],
      breathingCue: 'Exhale as you pull your chest toward the bar, inhale as you lower.',
      proTip: 'Think about pulling your elbows into your back pockets rather than pulling with hands.',
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.48,
      tempoLabel: '2-1-2-0',
    ),
    'dumbbell_row': ExerciseCatalogItem(
      id: 'dumbbell_row',
      name: 'Single-Arm Dumbbell Row',
      category: 'Back & Lats',
      muscleGroup: 'Back',
      difficulty: 'Beginner',
      equipment: 'Dumbbell & Bench',
      primaryMuscles: ['Lats', 'Rhomboids'],
      secondaryMuscles: ['Rear Delts', 'Biceps'],
      videoSource: 'assets/videos/dumbbell_row_loop.mp4',
      modelGlbSource: 'assets/models/dumbbell_row_muscles.glb',
      setupCues: [
        'Place one knee and hand firmly on the bench with a flat back.',
        'Let the working arm hang straight down for a light stretch.',
        'Keep your hips square and parallel to the floor.',
      ],
      executionCues: [
        'Pull your elbow backward toward your hip pocket, not straight up.',
        'Hold for 1 second at the top while squeezing your back muscles.',
        'Lower smoothly back down without dropping your shoulder.',
      ],
      commonMistakes: [
        'Twisting your torso wildly to heave heavier weight.',
        'Rounding your upper back or craning your neck.',
        'Pulling with only your bicep instead of driving the elbow.',
      ],
      breathingCue: 'Breathe out when rowing up, breathe in as the dumbbell lowers.',
      proTip: 'Keep your back flat like a tabletop throughout every rep.',
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.32,
      tempoLabel: '2-1-2-0',
    ),
    'plank': ExerciseCatalogItem(
      id: 'plank',
      name: 'Forearm Plank Hold',
      category: 'Core Stability',
      muscleGroup: 'Core',
      difficulty: 'Beginner',
      equipment: 'Bodyweight',
      primaryMuscles: ['Deep Core', 'Abs'],
      secondaryMuscles: ['Glutes', 'Shoulders'],
      videoSource: 'assets/videos/plank_loop.mp4',
      modelGlbSource: 'assets/models/plank_muscles.glb',
      setupCues: [
        'Place elbows directly underneath your shoulders with forearms parallel.',
        'Tuck your hips slightly under and squeeze your glutes.',
        'Look down between your hands so your neck stays neutral.',
      ],
      executionCues: [
        'Hold a rock-solid straight line from head to heels.',
        'Take steady, controlled breaths while keeping your stomach tight.',
        'Push your forearms lightly into the mat so shoulders stay strong.',
      ],
      commonMistakes: [
        'Letting your lower back dip down toward the floor.',
        'Pushing your hips way up into a tent shape.',
        'Holding your breath instead of breathing smoothly.',
      ],
      breathingCue: 'Breathe steadily in through your nose and out through your mouth.',
      proTip: 'Pull your elbows gently toward your toes without moving them to fire your abs twice as hard.',
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.15,
      tempoLabel: 'Isometric Hold',
    ),
    'glute_bridge': ExerciseCatalogItem(
      id: 'glute_bridge',
      name: 'Glute Bridge / Hip Thrust',
      category: 'Glute & Posterior Power',
      muscleGroup: 'Legs',
      difficulty: 'Beginner',
      equipment: 'Bodyweight or Dumbbell',
      primaryMuscles: ['Glutes', 'Hamstrings'],
      secondaryMuscles: ['Core', 'Lower Back'],
      videoSource: 'assets/videos/glute_bridge_loop.mp4',
      modelGlbSource: 'assets/models/glute_bridge_muscles.glb',
      setupCues: [
        'Lie flat on your back with knees bent and feet flat on the floor.',
        'Keep your heels close enough that shins are vertical at the top.',
        'Rest arms comfortably at your sides or hold a dumbbell on your hips.',
      ],
      executionCues: [
        'Drive firmly through your heels to lift your hips high.',
        'Squeeze your glutes hard for 2 full seconds at the top.',
        'Lower slowly until hips lightly touch the mat.',
      ],
      commonMistakes: [
        'Over-arching your lower back at the top instead of using glutes.',
        'Pushing through your toes instead of your heels.',
        'Rushing reps without holding the top squeeze.',
      ],
      breathingCue: 'Exhale forcefully as you drive hips up, inhale on the way down.',
      proTip: 'Keep your chin tucked slightly toward your chest to prevent back arch.',
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.30,
      tempoLabel: '2-2-1-0',
    ),
    'russian_twist': ExerciseCatalogItem(
      id: 'russian_twist',
      name: 'Seated Russian Twist',
      category: 'Core & Obliques',
      muscleGroup: 'Core',
      difficulty: 'Beginner',
      equipment: 'Bodyweight or Dumbbell',
      primaryMuscles: ['Obliques', 'Abs'],
      secondaryMuscles: ['Hip Flexors'],
      videoSource: 'assets/videos/russian_twist_loop.mp4',
      modelGlbSource: 'assets/models/russian_twist_muscles.glb',
      setupCues: [
        'Sit on a mat, lean your torso back about 45 degrees with a tall chest.',
        'Keep heels lightly on the floor for control or lift feet slightly for extra challenge.',
        'Hold a light dumbbell or clasp hands together in front of your chest.',
      ],
      executionCues: [
        'Rotate your entire torso smoothly from side to side.',
        'Tap lightly near each hip while keeping your chest lifted.',
        'Control each rotation without swinging your arms wildly.',
      ],
      commonMistakes: [
        'Moving only your hands while your torso stays facing forward.',
        'Rounding your upper back and slumping downward.',
        'Twisting too fast using momentum.',
      ],
      breathingCue: 'Exhale cleanly on each side twist, keeping core tight.',
      proTip: 'Move your shoulders and chest together with the weight on every twist.',
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.22,
      tempoLabel: '1-1-1-0',
    ),
  };

  List<ExerciseCatalogItem> getAll() => _catalog.values.toList();

  List<ExerciseCatalogItem> getPoseTrackedExercises() =>
      _catalog.values.where((e) => e.supportsPoseTracking).toList();

  List<ExerciseCatalogItem> filter({
    String muscleTag = 'All',
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    return _catalog.values.where((item) {
      final matchesTag = switch (muscleTag) {
        'All' => true,
        'AI Camera' => item.supportsPoseTracking,
        _ => item.muscleGroup.toLowerCase() == muscleTag.toLowerCase(),
      };
      if (!matchesTag) return false;
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.muscleGroup.toLowerCase().contains(q) ||
          item.primaryMuscles.any((m) => m.toLowerCase().contains(q)) ||
          item.equipment.toLowerCase().contains(q);
    }).toList();
  }

  ExerciseCatalogItem getById(String exerciseId) {
    return _catalog[exerciseId] ?? _catalog['squat']!;
  }
}
