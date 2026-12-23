import 'package:flutter/foundation.dart' as admin_foundation;
import '../../features/admin/admin_workspace.dart';
import 'package:flutter/foundation.dart' as store_foundation;
import '../../features/store_manager/store_workspace.dart';
import '../../features/veterinarian/vet_workspace.dart';
import 'package:flutter/foundation.dart' as vetFoundation;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/onboarding/petcare_intro_screen.dart';
import '../../features/account/account_setup_screen.dart';
import '../../features/owner/owner_home_screen.dart';
import '../../features/owner/owner_session.dart';
import '../../features/auth/petcare_auth.dart';
import '../../features/auth/account_type_screen.dart';
import '../../features/clinic_manager/clinic_workspace.dart';
import '../../features/clinic_manager/clinic_application.dart';
import '../../features/pet_setup/pet_setup_screen.dart';

import '../widgets/foundation_screen.dart';
import 'app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: (admin_foundation.kDebugMode && const bool.fromEnvironment('PETCARE_ADMIN_DEMO')) ? '/admin-demo' : AppRoutes.home,
    redirect: (context, state) {
      if (PetCareAuth.testing) return null;
      final protected = {AppRoutes.accountType, AppRoutes.professionalSetup, AppRoutes.profileSetup, AppRoutes.petChoice, AppRoutes.petSetup, AppRoutes.dashboard};
      if (!protected.contains(state.matchedLocation)) return null;
      final session = state.extra;
      if (session is! OwnerSession || !PetCareAuth.allows(session)) return AppRoutes.signIn;
      if (state.matchedLocation == AppRoutes.accountType) return null;
      if (session.requestedAccountType == null) {
        return state.matchedLocation == AppRoutes.accountType ? null : AppRoutes.signIn;
      }
      if (session.requestedAccountType != 'PET_OWNER') {
        return state.matchedLocation == AppRoutes.professionalSetup ? null : AppRoutes.signIn;
      }
      if (state.matchedLocation == AppRoutes.professionalSetup) return AppRoutes.signIn;
      return null;
    },
    routes: [
      if (admin_foundation.kDebugMode && const bool.fromEnvironment('PETCARE_ADMIN_DEMO'))
        GoRoute(
          path: '/admin-demo',
          builder: (context, state) {
            return AdminWorkspace(onExit: () => context.go(AppRoutes.home));
          },
        ),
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
        path: AppRoutes.accountType,
        builder: (context, state) => AccountTypeScreen(session: state.extra as OwnerSession),
      ),
      GoRoute(
        path: AppRoutes.professionalSetup,
        builder: (context, state) {
          final session = state.extra as OwnerSession;
          if (session.requestedAccountType == 'CLINIC_MANAGER') {
            return ClinicWorkspace(
              accountId: session.id, email: session.email, name: session.name,
              initialRole: ClinicRole.manager,
              onExit: () => context.go(AppRoutes.accountType, extra: session),
              allowDemoApproval: kDebugMode && const bool.fromEnvironment('PETCARE_CLINIC_DEMO'),
            );
          }
          if (session.requestedAccountType == 'VETERINARIAN' &&
              vetFoundation.kDebugMode && const bool.fromEnvironment('PETCARE_VET_DEMO')) {
            return VeterinarianWorkspace(
              key: vetFoundation.ValueKey(session.id),
              session: session,
              onSwitch: () => context.go(AppRoutes.accountType, extra: session),
              onSignOut: () async {
                await PetCareAuth.signOut();
                if (context.mounted) context.go(AppRoutes.signIn);
              },
            );
          }
          if (session.requestedAccountType == 'STORE_MANAGER' &&
              store_foundation.kDebugMode && const bool.fromEnvironment('PETCARE_STORE_DEMO')) {
            return StoreManagerWorkspace(
              key: store_foundation.ValueKey(session.id),
              session: session,
              onSwitch: () => context.go(AppRoutes.accountType, extra: session),
              onSignOut: () async {
                await PetCareAuth.signOut();
                if (context.mounted) context.go(AppRoutes.signIn);
              },
            );
          }
          return ProfessionalSetupScreen(session: session);
        },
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
