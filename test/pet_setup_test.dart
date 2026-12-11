import 'package:petcare/features/owner/owner_local_account_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:petcare/core/router/app_routes.dart';
import 'package:petcare/features/pet_setup/pet_setup_screen.dart';

Future<void> launch(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: AppRoutes.petSetup,
    routes: [
      GoRoute(
        path: AppRoutes.petSetup,
        builder: (_, _) => const PetSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.petChoice,
        builder: (_, _) => const Scaffold(body: Text('Pet choice')),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => const Scaffold(body: Text('Home preview')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(child: MaterialApp.router(routerConfig: router)),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final next = find.byKey(const Key('pet_setup_next'));
Future<void> nameAndType(WidgetTester tester, String type) async {
  await tester.enterText(find.byKey(const Key('pet_name')), 'Koko');
  await tester.pumpAndSettle();
  await press(tester, next);
  await press(tester, find.text(type));
  await press(tester, next);
}

void main() {
  setUp(OwnerLocalAccountStore.useMemoryStoreForTesting);
  tearDown(OwnerLocalAccountStore.resetTestingOverrides);
  testWidgets('Name required and no decorative image', (tester) async {
    await launch(tester);
    expect(tester.widget<FilledButton>(next).onPressed, isNull);
    expect(find.byType(Image), findsNothing);
    await tester.enterText(find.byKey(const Key('pet_name')), 'Koko');
    await tester.pump();
    expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
    await press(tester, next);
    expect(find.text('What kind of pet is Koko?'), findsOneWidget);
  });
  testWidgets('Dog breed search and back retain name', (tester) async {
    await launch(tester);
    await nameAndType(tester, 'Dog');
    await tester.enterText(find.byKey(const Key('pet_breed_search')), 'golden');
    await tester.pumpAndSettle();
    expect(find.text('Golden Retriever'), findsOneWidget);
    expect(find.text('Poodle'), findsNothing);
    await press(tester, find.text('Golden Retriever'));
    await press(tester, next);
    await press(tester, find.byTooltip('Back'));
    expect(find.text('Select Koko’s breed'), findsOneWidget);
    expect(find.text('Golden Retriever'), findsOneWidget);
  });
  testWidgets('Cat breed options depend on species', (tester) async {
    await launch(tester);
    await nameAndType(tester, 'Cat');
    expect(find.text('Persian'), findsOneWidget);
    expect(find.text('Labrador Retriever'), findsNothing);
  });
  testWidgets('Full preview with optional steps skipped', (tester) async {
    await launch(tester);
    await nameAndType(tester, 'Dog');
    await press(tester, find.text('Labrador Retriever'));
    await press(tester, next);
    await press(tester, find.byTooltip('Increase Years'));
    await press(tester, next);
    expect(find.byType(Image), findsNothing);
    await press(tester, find.text('Male'));
    await press(tester, next);
    await press(tester, find.text('Skip for now'));
    await press(tester, find.text('Allergies'));
    await press(tester, find.text('None'));
    await press(tester, next);
    await press(tester, find.text('Skip for now'));
    expect(find.text('Review Koko’s profile'), findsOneWidget);
    expect(find.text('Labrador Retriever'), findsOneWidget);
    await press(tester, next);
    expect(find.text('Koko’s profile is ready!'), findsOneWidget);
    await press(tester, next);
    expect(find.text('Home preview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
