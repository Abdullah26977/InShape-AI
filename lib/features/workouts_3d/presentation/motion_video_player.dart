import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/exercise_catalog_item.dart';
import 'exercise_animator_painter.dart';

/// Auto-looping animated exercise video player with speed control (0.5x / 1.0x / 1.5x)
/// and seamless interactive 60 FPS animated fallback on unsupported platforms.
class MotionVideoPlayer extends StatefulWidget {
  const MotionVideoPlayer({
    super.key,
    required this.exercise,
  });

  final ExerciseCatalogItem exercise;

  @override
  State<MotionVideoPlayer> createState() => _MotionVideoPlayerState();
}

class _MotionVideoPlayerState extends State<MotionVideoPlayer> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _hasError = false;
  bool _isLoading = true;
  double _playbackSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    unawaited(_initVideo());
  }

  @override
  void didUpdateWidget(covariant MotionVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.videoSource != widget.exercise.videoSource) {
      _disposeControllers();
      unawaited(_initVideo());
    }
  }

  Future<void> _initVideo() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final src = widget.exercise.videoSource;
      final controller = src.startsWith('http')
          ? VideoPlayerController.networkUrl(Uri.parse(src))
          : VideoPlayerController.asset(src);

      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.setPlaybackSpeed(_playbackSpeed);

      final chewie = ChewieController(
        videoPlayerController: controller,
        autoPlay: true,
        looping: true,
        showControlsOnInitialize: false,
        allowFullScreen: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.gold,
          handleColor: AppColors.goldBright,
          bufferedColor: AppColors.emerald.withValues(alpha: 0.4),
          backgroundColor: AppColors.borderTranslucent,
        ),
      );

      if (!mounted) {
        await controller.dispose();
        chewie.dispose();
        return;
      }

      setState(() {
        _videoController = controller;
        _chewieController = chewie;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _cycleSpeed() async {
    AppHaptics.selection();
    final next = _playbackSpeed == 1.0 ? 0.5 : (_playbackSpeed == 0.5 ? 1.5 : 1.0);
    setState(() => _playbackSpeed = next);
    final vc = _videoController;
    if (vc != null && vc.value.isInitialized) {
      await vc.setPlaybackSpeed(next);
    }
  }

  void _disposeControllers() {
    _chewieController?.dispose();
    final vc = _videoController;
    if (vc != null) {
      unawaited(vc.dispose());
    }
    _chewieController = null;
    _videoController = null;
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        decoration: BoxDecoration(
          gradient: AppColors.forestHeroGradient,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.borderTranslucent),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
      );
    }

    if (_hasError || _chewieController == null) {
      return InteractiveExerciseAnimator(exercise: widget.exercise);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: AppColors.obsidian,
            child: Chewie(controller: _chewieController!),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: GestureDetector(
              onTap: _cycleSpeed,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: Text(
                  '${_playbackSpeed}x Speed',
                  style: AppTypography.monoMetric(
                    fontSize: 11,
                    color: AppColors.gold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
