import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/onboarding/petcare_intro_screen.dart';
import '../../features/account/account_setup_screen.dart';
import '../../features/owner/owner_home_screen.dart';
import '../../features/owner/owner_session.dart';
import '../../features/pet_setup/pet_setup_screen.dart';

import '../widgets/foundation_screen.dart';
import 'app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const PetCareSplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.preview,
        builder: (context, state) => const FoundationScreen(isPreview: true),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const PetCareOnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const AccountSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (context, state) =>
            const AccountSetupScreen(createAccount: true),
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.petChoice,
        builder: (context, state) => const PetChoiceScreen(),
      ),
      GoRoute(
        path: AppRoutes.petSetup,
        builder: (context, state) => const PetSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => OwnerHomeScreen(
          session: state.extra is OwnerSession
              ? state.extra as OwnerSession
              : OwnerSession(),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
