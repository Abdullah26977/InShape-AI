import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/ai_brand_icons.dart';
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
            backgroundColor: AppColors.charcoal.withValues(alpha: 0.96),
            borderColor: AppColors.forestGlow,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.xs),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.forestGlow,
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
                      AnimatedAICoreIcon(
                        size: 38,
                        isThinking: coachState.isSendingMessage,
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
                              'Form advice • Meal ideas • Workout adjustments',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.emerald,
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
                        label: 'Meal Ideas',
                        onTap: () => _send(
                          'Suggest a high-protein meal that fits my daily targets.',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _QuickPromptChip(
                        label: 'Lighter Workout',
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
                        label: 'Harder Workout',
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
                        label: 'Squat Form Tip',
                        onTap: () => _send(
                          'How do I keep my lower back safe during squats?',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _QuickPromptChip(
                        label: '5-Min Warm-Up',
                        onTap: () => _send(
                          'Give me a quick 5-minute warm-up before lifting.',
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
                                ? AppColors.gold.withValues(alpha: 0.14)
                                : AppColors.charcoalElevated,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(
                              color: msg.isUser
                                  ? AppColors.gold.withValues(alpha: 0.45)
                                  : AppColors.borderTranslucent,
                            ),
                          ),
                          child: Text(
                            msg.content,
                            style: TextStyle(
                              color: msg.isUser
                                  ? AppColors.gold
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
                      color: AppColors.gold,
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
                            hintText: 'Ask about meals, form, or workouts...',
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
          color: AppColors.emerald,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: AppColors.deepForest,
      side: BorderSide(color: AppColors.emerald.withValues(alpha: 0.4)),
      onPressed: onTap,
    );
  }
}
