import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import 'coach_controller.dart';

Future<void> showAICoachDrawer(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const AICoachDrawer(),
  );
}

class AICoachDrawer extends ConsumerStatefulWidget {
  const AICoachDrawer({super.key});

  @override
  ConsumerState<AICoachDrawer> createState() => _AICoachDrawerState();
}

class _AICoachDrawerState extends ConsumerState<AICoachDrawer> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? overrideText]) async {
    final text = overrideText ?? _inputController.text;
    if (text.trim().isEmpty) return;
    if (overrideText == null) {
      _inputController.clear();
    }
    AppHaptics.light();
    await ref.read(coachControllerProvider.notifier).sendMessage(text);
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final coachState = ref.watch(coachControllerProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        builder: (context, sheetController) {
          return GlassmorphicContainer(
            borderRadius: AppSpacing.radiusXl,
            backgroundColor: AppColors.charcoal.withValues(alpha: 0.94),
            borderColor: AppColors.cyberCyan.withValues(alpha: 0.35),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.xs),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.aiOrbGradient,
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.obsidian,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'InShape AI Coach',
                              style: AppTypography.displayTitle(fontSize: 17),
                            ),
                            const Text(
                              'Form checks • Meal swaps • Split autoregulation',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.cyberCyan,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      _QuickPromptChip(
                        label: 'Meal Swap Ideas',
                        onTap: () => _send(
                          'Suggest a high-protein meal swap that fits my macro target.',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _QuickPromptChip(
                        label: 'Dial Back Intensity',
                        onTap: () {
                          AppHaptics.medium();
                          unawaited(
                            ref
                                .read(coachControllerProvider.notifier)
                                .adjustWorkoutIntensity(lighter: true),
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _QuickPromptChip(
                        label: 'Boost Intensity',
                        onTap: () {
                          AppHaptics.medium();
                          unawaited(
                            ref
                                .read(coachControllerProvider.notifier)
                                .adjustWorkoutIntensity(lighter: false),
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _QuickPromptChip(
                        label: 'Squat Depth Cue',
                        onTap: () => _send(
                          'How do I keep my lower back neutral at the bottom of a squat?',
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: coachState.messages.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final msg = coachState.messages[index];
                      return Align(
                        alignment: msg.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: msg.isUser
                                ? AppColors.voltLime.withValues(alpha: 0.16)
                                : AppColors.charcoalElevated,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(
                              color: msg.isUser
                                  ? AppColors.voltLime.withValues(alpha: 0.45)
                                  : AppColors.borderTranslucent,
                            ),
                          ),
                          child: Text(
                            msg.content,
                            style: TextStyle(
                              color: msg.isUser
                                  ? AppColors.voltLime
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (coachState.isSendingMessage)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.xs),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: AppColors.cyberCyan,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: const InputDecoration(
                            hintText: 'Ask about form, macros, or split...',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      ElevatedButton(
                        onPressed:
                            coachState.isSendingMessage ? null : () => _send(),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(14),
                          shape: const CircleBorder(),
                        ),
                        child: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuickPromptChip extends StatelessWidget {
  const _QuickPromptChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.cyberCyan,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: AppColors.cyberCyan.withValues(alpha: 0.1),
      side: BorderSide(color: AppColors.cyberCyan.withValues(alpha: 0.35)),
      onPressed: onTap,
    );
  }
}
