import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/exercise_catalog_item.dart';

/// Auto-looping 3D motion exercise video player with clean placeholder fallback
/// when local `.mp4` assets are not yet bundled or device is offline.
class MotionVideoPlayer extends StatefulWidget {
  const MotionVideoPlayer({
    super.key,
    required this.exercise,
  });

  final ExerciseCatalogItem exercise;

  @override
  State<MotionVideoPlayer> createState() => _MotionVideoPlayerState();
}

class _MotionVideoPlayerState extends State<MotionVideoPlayer>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _hasError = false;
  bool _isLoading = true;

  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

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

      final chewie = ChewieController(
        videoPlayerController: controller,
        autoPlay: true,
        looping: true,
        showControlsOnInitialize: false,
        allowFullScreen: false,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.voltLime,
          handleColor: AppColors.voltLime,
          bufferedColor: AppColors.cyberCyan.withValues(alpha: 0.4),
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
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.voltLime),
      );
    }

    if (_hasError || _chewieController == null) {
      return _MotionFallbackCard(
        exercise: widget.exercise,
        animation: _pulseController,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: Chewie(controller: _chewieController!),
    );
  }
}

class _MotionFallbackCard extends StatelessWidget {
  const _MotionFallbackCard({
    required this.exercise,
    required this.animation,
  });

  final ExerciseCatalogItem exercise;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.obsidianCardGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.borderTranslucent),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.voltLime
                      .withValues(alpha: 0.1 + animation.value * 0.12),
                  border: Border.all(
                    color: AppColors.voltLime.withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.play_circle_outline_rounded,
                  size: 38,
                  color: AppColors.voltLime,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '${exercise.name} • Tempo ${exercise.tempoLabel}',
                textAlign: TextAlign.center,
                style: AppTypography.displayTitle(fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Add `${exercise.videoSource}` inside assets/videos/ or update ExerciseMediaRepository to stream your 60 FPS 3D loop.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
