import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/exercise_catalog_item.dart';

final exerciseMediaRepositoryProvider = Provider<ExerciseMediaRepository>((ref) {
  return ExerciseMediaRepository();
});

/// Centralized media and biomechanical cue repository for 3D motion videos and `.glb` models.
///
/// Swap `videoSource` or `modelGlbSource` entries here once local `.mp4` / `.glb` files
/// are added under `assets/videos/` and `assets/models/`.
class ExerciseMediaRepository {
  static const String _defaultSampleModelUrl =
      'https://modelviewer.dev/shared-assets/models/RobotExpressive.glb';

  static const Map<String, ExerciseCatalogItem> _catalog = {
    'squat': ExerciseCatalogItem(
      id: 'squat',
      name: 'Bodyweight / Goblet Squat',
      category: 'Lower Body Compound',
      primaryMuscles: ['Quadriceps', 'Gluteus Maximus'],
      secondaryMuscles: ['Hamstrings', 'Erector Spinae', 'Core'],
      videoSource: 'assets/videos/squat_loop.mp4',
      modelGlbSource: _defaultSampleModelUrl,
      setupCues: [
        'Place feet shoulder-width apart with toes turned out 10-20 degrees.',
        'Brace your core like preparing for an impact and keep ribs stacked over pelvis.',
        'Fix gaze slightly ahead so neck stays neutral.',
      ],
      executionCues: [
        'Initiate by unlocking hips back and bending knees simultaneously.',
        'Lower steadily for 2-3 seconds until hip crease reaches knee height (~90° knee flexion).',
        'Drive cleanly through mid-foot and heel to stand tall without locking knees aggressively.',
      ],
      commonMistakes: [
        'Knees caving inward (valgus collapse) on the ascent.',
        'Rounding the lower back or pitching chest excessively forward.',
        'Cutting depth short above parallel.',
      ],
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.45,
      tempoLabel: '3-1-1-0',
    ),
    'pushup': ExerciseCatalogItem(
      id: 'pushup',
      name: 'Strict Push-Up',
      category: 'Upper Body Push',
      primaryMuscles: ['Pectoralis Major', 'Anterior Deltoids'],
      secondaryMuscles: ['Triceps Brachii', 'Serratus Anterior', 'Core'],
      videoSource: 'assets/videos/pushup_loop.mp4',
      modelGlbSource: _defaultSampleModelUrl,
      setupCues: [
        'Hands slightly wider than shoulder width with fingers spread wide.',
        'Create one straight line from ear through shoulder, hip, and ankle.',
        'Squeeze glutes and brace abs before descending.',
      ],
      executionCues: [
        'Lower chest toward floor with elbows angled ~45 degrees from ribs.',
        'Pause briefly once elbows reach ~90 degrees.',
        'Press evenly through palms to full lockout while keeping hips level.',
      ],
      commonMistakes: [
        'Flaring elbows straight out at 90 degrees.',
        'Letting lower back sag or hips pike upward.',
        'Half-reps without full descent.',
      ],
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.38,
      tempoLabel: '2-1-1-0',
    ),
    'bicep_curl': ExerciseCatalogItem(
      id: 'bicep_curl',
      name: 'Strict Bicep Curl',
      category: 'Upper Body Pull',
      primaryMuscles: ['Biceps Brachii', 'Brachialis'],
      secondaryMuscles: ['Brachioradialis', 'Anterior Forearm'],
      videoSource: 'assets/videos/bicep_curl_loop.mp4',
      modelGlbSource: _defaultSampleModelUrl,
      setupCues: [
        'Stand upright with soft knees and shoulders pulled gently back.',
        'Pin elbows tight near your ribcage throughout the set.',
        'Start with arms near full extension without swinging.',
      ],
      executionCues: [
        'Curl weight upward by flexing solely at the elbow until ~45-55° flexion.',
        'Squeeze biceps hard for a 1-second peak contraction.',
        'Lower under control over 2-3 seconds back to full extension.',
      ],
      commonMistakes: [
        'Using lower-back momentum to heave the weight up.',
        'Letting elbows drift forward away from torso.',
        'Dropping weight rapidly without eccentric control.',
      ],
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.25,
      tempoLabel: '2-1-3-0',
    ),
    'lunge': ExerciseCatalogItem(
      id: 'lunge',
      name: 'Alternating Lunge',
      category: 'Unilateral Lower Body',
      primaryMuscles: ['Gluteus Maximus', 'Quadriceps'],
      secondaryMuscles: ['Adductors', 'Calves', 'Core'],
      videoSource: 'assets/videos/lunge_loop.mp4',
      modelGlbSource: _defaultSampleModelUrl,
      setupCues: [
        'Stand tall with feet hip-width apart (not on a tightrope).',
        'Keep torso upright and shoulders stacked over hips.',
        'Step cleanly forward or backward into a balanced split stance.',
      ],
      executionCues: [
        'Drop back knee straight down toward the floor until front knee bends ~90 degrees.',
        'Keep front shin vertical or slightly angled over mid-foot.',
        'Push decisively through the front heel to return to standing.',
      ],
      commonMistakes: [
        'Leaning torso heavily over the front thigh.',
        'Front knee diving inward past big toe.',
        'Stepping too narrow and losing lateral balance.',
      ],
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.42,
      tempoLabel: '2-1-1-0',
    ),
    'shoulder_press': ExerciseCatalogItem(
      id: 'shoulder_press',
      name: 'Overhead Shoulder Press',
      category: 'Vertical Push',
      primaryMuscles: ['Anterior Deltoids', 'Lateral Deltoids'],
      secondaryMuscles: ['Triceps Brachii', 'Upper Trapezius', 'Core'],
      videoSource: 'assets/videos/shoulder_press_loop.mp4',
      modelGlbSource: _defaultSampleModelUrl,
      setupCues: [
        'Hold dumbbells or hands just outside shoulder height, forearms vertical.',
        'Tuck ribs down and squeeze glutes to lock lumbar spine neutral.',
        'Keep elbows slightly forward (~30° scapular plane).',
      ],
      executionCues: [
        'Press straight overhead until arms reach near-full extension (~165°+ elbow angle).',
        'Avoid arching lower back or thrusting head forward.',
        'Lower smoothly back to shoulder rack position.',
      ],
      commonMistakes: [
        'Hyperextending the lower back during lockout.',
        'Shrugging shoulders up toward ears.',
        'Stopping short overhead instead of finishing range of motion.',
      ],
      supportsPoseTracking: true,
      estimatedKcalPerRep: 0.34,
      tempoLabel: '2-0-1-1',
    ),
    'dumbbell_row': ExerciseCatalogItem(
      id: 'dumbbell_row',
      name: 'Single-Arm Dumbbell Row',
      category: 'Horizontal Pull',
      primaryMuscles: ['Latissimus Dorsi', 'Rhomboids'],
      secondaryMuscles: ['Rear Deltoids', 'Biceps'],
      videoSource: 'assets/videos/dumbbell_row_loop.mp4',
      modelGlbSource: _defaultSampleModelUrl,
      setupCues: [
        'Hinge hips back with a flat neutral spine.',
        'Brace non-working hand firmly on bench or knee.',
        'Allow shoulder blade to protract slightly at bottom.',
      ],
      executionCues: [
        'Drive elbow toward your back hip pocket rather than pulling straight up.',
        'Pause 1 second while squeezing shoulder blade toward spine.',
        'Lower smoothly with controlled lat stretch.',
      ],
      commonMistakes: [
        'Twisting torso aggressively to jerk weight up.',
        'Rounding upper back.',
      ],
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.32,
      tempoLabel: '2-1-2-0',
    ),
    'plank': ExerciseCatalogItem(
      id: 'plank',
      name: 'Forearm Plank Hold',
      category: 'Core Stability',
      primaryMuscles: ['Transverse Abdominis', 'Rectus Abdominis'],
      secondaryMuscles: ['Glutes', 'Serratus Anterior'],
      videoSource: 'assets/videos/plank_loop.mp4',
      modelGlbSource: _defaultSampleModelUrl,
      setupCues: [
        'Elbows directly underneath shoulders, forearms parallel.',
        'Tuck pelvis slightly into posterior tilt and brace abs.',
      ],
      executionCues: [
        'Breathe steadily behind a braced core wall.',
        'Keep hips in straight line with shoulders and ankles.',
      ],
      commonMistakes: [
        'Hips sagging toward floor.',
        'Holding breath or craning neck upward.',
      ],
      supportsPoseTracking: false,
      estimatedKcalPerRep: 0.15,
      tempoLabel: 'Isometric',
    ),
  };

  List<ExerciseCatalogItem> getAll() => _catalog.values.toList();

  List<ExerciseCatalogItem> getPoseTrackedExercises() =>
      _catalog.values.where((e) => e.supportsPoseTracking).toList();

  ExerciseCatalogItem getById(String exerciseId) {
    return _catalog[exerciseId] ?? _catalog['squat']!;
  }
}
