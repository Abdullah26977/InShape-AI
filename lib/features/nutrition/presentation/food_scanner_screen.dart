import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/services/core_providers.dart';
import '../../../core/theme/ai_brand_icons.dart';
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
              'Camera access is turned off. Pick a photo from your gallery or run a sample scan.';
        });
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _cameraStatusNote =
              'No camera found on this device. Choose a photo from Gallery or test with Sample Scan.';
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
            'Camera unavailable ($error). Pick from Gallery or run a Sample Scan.';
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
        content: Text('Saved ${entry.mealName} (${entry.calories} kcal)'),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            AnimatedAICoreIcon(size: 28, showOuterRing: false),
            SizedBox(width: 8),
            Text('AI Food Scanner'),
          ],
        ),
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
                          decoration: const BoxDecoration(
                            gradient: AppColors.forestHeroGradient,
                          ),
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.center_focus_strong_rounded,
                                size: 48,
                                color: AppColors.gold,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _cameraStatusNote ?? 'Starting Camera...',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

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
                                    AppColors.gold,
                                    AppColors.emerald,
                                    Colors.transparent,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.gold.withValues(alpha: 0.7),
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
                          color: AppColors.obsidian.withValues(alpha: 0.78),
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedAICoreIcon(size: 56, isThinking: true),
                                SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Checking food portions & nutrition...',
                                  style: TextStyle(
                                    color: AppColors.gold,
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
                  labelText: 'Meal Note (Optional, e.g. Grilled chicken & rice)',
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
                        _cameraReady ? 'Scan Food' : 'Try Sample Scan',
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
      ..color = AppColors.gold
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const pad = 20.0;
    const len = 28.0;
    final w = size.width;
    final h = size.height;

    canvas.drawLine(const Offset(pad, pad), const Offset(pad + len, pad), paint);
    canvas.drawLine(const Offset(pad, pad), const Offset(pad, pad + len), paint);
    canvas.drawLine(Offset(w - pad, pad), Offset(w - pad - len, pad), paint);
    canvas.drawLine(Offset(w - pad, pad), Offset(w - pad, pad + len), paint);
    canvas.drawLine(Offset(pad, h - pad), Offset(pad + len, h - pad), paint);
    canvas.drawLine(Offset(pad, h - pad), Offset(pad, h - pad - len), paint);
    canvas.drawLine(Offset(w - pad, h - pad), Offset(w - pad - len, h - pad), paint);
    canvas.drawLine(Offset(w - pad, h - pad), Offset(w - pad, h - pad - len), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
