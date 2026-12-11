import 'package:petcare/features/owner/owner_local_account_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:petcare/core/router/app_routes.dart';
import 'package:petcare/features/account/account_setup_screen.dart';
import 'package:petcare/features/pet_setup/pet_setup_screen.dart';

Future<void> launch(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: AppRoutes.signIn,
    routes: [
      GoRoute(
        path: AppRoutes.signIn,
        builder: (_, _) => const AccountSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (_, _) => const AccountSetupScreen(createAccount: true),
      ),
      GoRoute(
        path: AppRoutes.profileSetup,
        builder: (_, _) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.petChoice,
        builder: (_, _) => const PetChoiceScreen(),
      ),
      GoRoute(
        path: AppRoutes.petSetup,
        builder: (_, _) => const PetSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => const SetupDestinationPreview(petSetup: false),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(child: MaterialApp.router(routerConfig: router)),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
}

Future<void> reachChoice(WidgetTester tester) async {
  await launch(tester);
  await press(tester, 'account_switch');
  await enter(tester, 'account_email', 'demo@example.com');
  await enter(tester, 'account_password', 'demo12345');
  await enter(tester, 'account_confirm', 'demo12345');
  await press(tester, 'account_continue');
  expect(find.byType(ProfileSetupScreen), findsOneWidget);
  await enter(tester, 'profile_name', 'Demo User');
  await enter(tester, 'profile_country', 'Egypt');
  await enter(tester, 'profile_city', 'Cairo');
  await press(tester, 'profile_continue');
  expect(find.byType(PetChoiceScreen), findsOneWidget);
}

void main() {
  setUp(OwnerLocalAccountStore.useMemoryStoreForTesting);
  tearDown(OwnerLocalAccountStore.resetTestingOverrides);
  testWidgets('Empty account details do not advance', (tester) async {
    await launch(tester);
    await press(tester, 'account_continue');
    expect(find.byType(AccountSetupScreen), findsOneWidget);
    expect(find.byType(ProfileSetupScreen), findsNothing);
  });
  testWidgets('New user preview with pet reaches pet setup', (tester) async {
    await reachChoice(tester);
    await press(tester, 'pet_choice_yes');
    expect(find.byType(PetSetupScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('New user preview without pet reaches home', (tester) async {
    await reachChoice(tester);
    await press(tester, 'pet_choice_no');
    expect(
      tester
          .widget<SetupDestinationPreview>(find.byType(SetupDestinationPreview))
          .petSetup,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });
}
