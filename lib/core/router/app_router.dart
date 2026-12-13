import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/ai_coach/presentation/ai_coach_drawer.dart';
import '../../features/ai_coach/presentation/coach_controller.dart';
import '../../features/ai_coach/presentation/onboarding_chat_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/dashboard/presentation/progress_telemetry_screen.dart';
import '../../features/nutrition/presentation/food_scanner_screen.dart';
import '../../features/nutrition/presentation/nutrition_screen.dart';
import '../../features/pose_trainer/presentation/pose_trainer_screen.dart';
import '../../features/reminders/presentation/reminders_settings_screen.dart';
import '../../features/tools/presentation/fitness_tools_screen.dart';
import '../../features/workouts_3d/presentation/exercise_detail_screen.dart';
import '../../features/workouts_3d/presentation/workouts_split_screen.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../theme/ai_brand_icons.dart';
import '../theme/app_theme.dart';
import '../theme/glassmorphic_widgets.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final coachState = ref.read(coachControllerProvider);
      final loc = state.matchedLocation;

      if (authState.isInitializing ||
          (authState.isAuthenticated && coachState.isLoading)) {
        return loc == '/splash' ? null : '/splash';
      }

      if (!authState.isAuthenticated) {
        if (loc == '/login' || loc == '/signup') return null;
        return '/login';
      }

      if (coachState.needsOnboarding) {
        return loc == '/onboarding' ? null : '/onboarding';
      }

      if (loc == '/splash' ||
          loc == '/login' ||
          loc == '/signup' ||
          loc == '/onboarding') {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const _BootstrapSplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingChatScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _InShapeMainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workouts',
                builder: (context, state) => const WorkoutsSplitScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/nutrition',
                builder: (context, state) => const NutritionScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/progress',
                builder: (context, state) => const ProgressTelemetryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reminders',
                builder: (context, state) => const RemindersSettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/telemetry',
        builder: (context, state) => const ProgressTelemetryScreen(),
      ),
      GoRoute(
        path: '/tools',
        builder: (context, state) => const FitnessToolsScreen(),
      ),
      GoRoute(
        path: '/exercise/:id',
        builder: (context, state) => ExerciseDetailScreen(
          exerciseId: state.pathParameters['id'] ?? 'squat',
        ),
      ),
      GoRoute(
        path: '/pose-trainer/:exerciseId',
        builder: (context, state) => PoseTrainerScreen(
          initialExerciseId: state.pathParameters['exerciseId'] ?? 'squat',
        ),
      ),
      GoRoute(
        path: '/food-scanner',
        builder: (context, state) => const FoodScannerScreen(),
      ),
    ],
  );
});

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    _authSub = ref.listen(authControllerProvider, (_, __) => notifyListeners());
    _coachSub =
        ref.listen(coachControllerProvider, (_, __) => notifyListeners());
  }

  late final ProviderSubscription<AuthState> _authSub;
  late final ProviderSubscription<CoachState> _coachSub;

  @override
  void dispose() {
    _authSub.close();
    _coachSub.close();
    super.dispose();
  }
}

class _BootstrapSplashScreen extends StatelessWidget {
  const _BootstrapSplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.forestHeroGradient,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const InShapeCrestLogo(size: 76),
              const SizedBox(height: AppSpacing.md),
              Text(
                'INSHAPE AI',
                style: AppTypography.displayTitle(
                  fontSize: 24,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'TRAIN SMART • STAY STRONG',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.6,
                  color: AppColors.emerald,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InShapeMainShell extends StatelessWidget {
  const _InShapeMainShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTapBranch(int index) {
    AppHaptics.selection();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          navigationShell,
          Positioned(
            right: AppSpacing.md,
            bottom: 92,
            child: NeonCoachOrbButton(
              onPressed: () => unawaited(showAICoachDrawer(context)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: GlassmorphicContainer(
          borderRadius: AppSpacing.radiusXl,
          borderColor: AppColors.forestGlow.withValues(alpha: 0.6),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                selected: navigationShell.currentIndex == 0,
                onTap: () => _onTapBranch(0),
              ),
              _NavItem(
                icon: Icons.fitness_center_rounded,
                label: 'Workouts',
                selected: navigationShell.currentIndex == 1,
                onTap: () => _onTapBranch(1),
              ),
              _NavItem(
                icon: Icons.restaurant_rounded,
                label: 'Diet',
                selected: navigationShell.currentIndex == 2,
                onTap: () => _onTapBranch(2),
              ),
              _NavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Progress',
                selected: navigationShell.currentIndex == 3,
                onTap: () => _onTapBranch(3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                selected: navigationShell.currentIndex == 4,
                onTap: () => _onTapBranch(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.gold : AppColors.textSecondary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.deepForest : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: selected
              ? Border.all(
                  color: AppColors.gold.withValues(alpha: 0.45),
                  width: 1,
                )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
