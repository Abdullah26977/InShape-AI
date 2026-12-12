import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/services/core_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../domain/meal_models.dart';
import 'meal_analysis_card.dart';

class FoodScannerScreen extends ConsumerStatefulWidget {
  const FoodScannerScreen({super.key});

  @override
  ConsumerState<FoodScannerScreen> createState() => _FoodScannerScreenState();
}

class _FoodScannerScreenState extends ConsumerState<FoodScannerScreen>
    with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  bool _cameraReady = false;
  String? _cameraStatusNote;
  bool _isAnalyzing = false;
  MealAnalysisDraft? _draft;
  Uint8List? _capturedImageBytes;

  final _hintController = TextEditingController();
  final _picker = ImagePicker();

  late final AnimationController _laserController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    unawaited(_initCamera());
  }

  Future<void> _initCamera() async {
    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        if (!mounted) return;
        setState(() {
          _cameraStatusNote =
              'Camera permission denied. Pick a meal photo from gallery or run a sample scan.';
        });
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _cameraStatusNote =
              'No camera detected on this device/emulator. Use Gallery or Sample AI Scan.';
        });
        return;
      }

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _cameraReady = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cameraStatusNote =
            'Camera unavailable ($error). Use Gallery or Sample AI Scan.';
      });
    }
  }

  @override
  void dispose() {
    final cc = _cameraController;
    if (cc != null) {
      unawaited(cc.dispose());
    }
    _laserController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  Future<void> _captureAndAnalyze() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    AppHaptics.medium();

    final file = await controller.takePicture();
    final bytes = await file.readAsBytes();
    await _runVisionAnalysis(bytes, 'image/jpeg');
  }

  Future<void> _pickFromGallery() async {
    AppHaptics.light();
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1440,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    await _runVisionAnalysis(bytes, 'image/jpeg');
  }

  Future<void> _runSampleScan() async {
    AppHaptics.light();
    await _runVisionAnalysis(Uint8List(0), 'image/jpeg');
  }

  Future<void> _runVisionAnalysis(Uint8List bytes, String mimeType) async {
    setState(() {
      _isAnalyzing = true;
      _capturedImageBytes = bytes.isNotEmpty ? bytes : null;
    });

    final result = await ref.read(geminiAIServiceProvider).analyzeMealImage(
          imageBytes: bytes,
          mimeType: mimeType,
          mealHint: _hintController.text,
        );

    if (!mounted) return;
    AppHaptics.light();
    setState(() {
      _isAnalyzing = false;
      _draft = result;
    });
  }

  Future<void> _saveMeal(MealAnalysisDraft finalDraft, MealType mealType) async {
    final entry = MealEntry(
      id: const Uuid().v4(),
      mealName: finalDraft.mealName,
      mealType: mealType,
      items: finalDraft.items,
      portionMultiplier: finalDraft.portionMultiplier,
      calories: finalDraft.scaledCalories,
      proteinGrams: finalDraft.scaledProtein,
      carbsGrams: finalDraft.scaledCarbs,
      fatsGrams: finalDraft.scaledFats,
      healthScore: finalDraft.healthScore,
      coachTip: finalDraft.coachTip,
      loggedAt: DateTime.now(),
    );

    await ref.read(dashboardControllerProvider.notifier).addMeal(entry);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Logged ${entry.mealName} (${entry.calories} kcal)'),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Food Vision Scanner'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (_draft != null)
              MealAnalysisCard(
                draft: _draft!,
                onSave: _saveMeal,
                onDiscard: () => setState(() {
                  _draft = null;
                  _capturedImageBytes = null;
                }),
              )
            else ...[
              // Viewfinder + laser overlay
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                child: SizedBox(
                  height: 320,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_capturedImageBytes != null)
                        Image.memory(_capturedImageBytes!, fit: BoxFit.cover)
                      else if (_cameraReady && _cameraController != null)
                        CameraPreview(_cameraController!)
                      else
                        Container(
                          color: AppColors.charcoal,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.center_focus_strong_rounded,
                                size: 48,
                                color: AppColors.cyberCyan,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _cameraStatusNote ?? 'Initializing Camera...',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Viewfinder corner brackets & scanning laser
                      CustomPaint(painter: _ScannerFramePainter()),
                      AnimatedBuilder(
                        animation: _laserController,
                        builder: (context, _) {
                          final top = 28 + (_laserController.value * 255);
                          return Positioned(
                            left: 24,
                            right: 24,
                            top: top,
                            child: Container(
                              height: 2.5,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    AppColors.voltLime,
                                    AppColors.cyberCyan,
                                    Colors.transparent,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.voltLime
                                        .withValues(alpha: 0.7),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      if (_isAnalyzing)
                        Container(
                          color: AppColors.obsidian.withValues(alpha: 0.72),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(
                                  color: AppColors.voltLime,
                                ),
                                SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Analyzing portions & macros with Gemini Vision...',
                                  style: TextStyle(
                                    color: AppColors.voltLime,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _hintController,
                decoration: const InputDecoration(
                  labelText: 'Optional Dish Hint (e.g. Grilled salmon, extra rice)',
                  prefixIcon: Icon(Icons.restaurant_menu_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isAnalyzing ? null : _pickFromGallery,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Gallery'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _isAnalyzing
                          ? null
                          : (_cameraReady ? _captureAndAnalyze : _runSampleScan),
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: Text(
                        _cameraReady ? 'Scan Meal' : 'Run Sample AI Scan',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScannerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.voltLime
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const pad = 20.0;
    const len = 28.0;
    final w = size.width;
    final h = size.height;

    // Top-left
    canvas.drawLine(const Offset(pad, pad), const Offset(pad + len, pad), paint);
    canvas.drawLine(const Offset(pad, pad), const Offset(pad, pad + len), paint);
    // Top-right
    canvas.drawLine(Offset(w - pad, pad), Offset(w - pad - len, pad), paint);
    canvas.drawLine(Offset(w - pad, pad), Offset(w - pad, pad + len), paint);
    // Bottom-left
    canvas.drawLine(Offset(pad, h - pad), Offset(pad + len, h - pad), paint);
    canvas.drawLine(Offset(pad, h - pad), Offset(pad, h - pad - len), paint);
    // Bottom-right
    canvas.drawLine(Offset(w - pad, h - pad), Offset(w - pad - len, h - pad), paint);
    canvas.drawLine(Offset(w - pad, h - pad), Offset(w - pad, h - pad - len), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
