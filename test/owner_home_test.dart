import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/core/router/app_routes.dart';
import 'package:petcare/features/owner/owner_home_screen.dart';
import 'package:petcare/features/owner/owner_session.dart';

Future<void> launchOwner(WidgetTester tester, OwnerSession session) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: [
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => OwnerHomeScreen(session: session),
      ),
      GoRoute(
        path: AppRoutes.petSetup,
        builder: (_, state) => Scaffold(
          body: Text(
            state.extra is OwnerSession
                ? 'Add pet destination'
                : 'Missing session',
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder target) async {
  expect(target, findsOneWidget);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Home uses profile name and no fictitious pets', (tester) async {
    await launchOwner(
      tester,
      OwnerSession(name: 'Demo User', city: 'Cairo', country: 'Egypt'),
    );
    expect(find.text('Demo'), findsOneWidget);
    expect(find.text('Cairo, Egypt'), findsOneWidget);
    expect(find.byKey(const Key('owner_add_pet_home')), findsOneWidget);
    expect(find.byKey(const Key('owner_pet_card')), findsNothing);
    await tapVisible(tester, find.byKey(const Key('owner_add_pet_home')));
    expect(find.text('Add pet destination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Five tabs retain original navigation and exclude training', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession());
    for (final entry in [
      (1, 'Explore PetCare'),
      (2, 'My pets'),
      (3, 'Pet shop'),
      (4, 'My profile'),
    ]) {
      await tapVisible(tester, find.byKey(Key('owner_tab_${entry.$1}')));
      expect(find.text(entry.$2), findsOneWidget);
      expect(find.text('Training'), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('Completed pet is shown in home and health passport', (
    tester,
  ) async {
    final session = OwnerSession(name: 'Demo User');
    session.pets.add(
      OwnerPet(
        name: 'Koko',
        species: 'Dog',
        breed: 'Labrador Retriever',
        age: '2 years',
        gender: 'Male',
        neutered: 'Not sure',
        conditions: ['Allergies'],
        notes: '',
      ),
    );
    await launchOwner(tester, session);
    expect(find.text('Koko'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
    expect(find.text('Health passport'), findsOneWidget);
    await tapVisible(tester, find.text('Medical records'));
    expect(find.text('Medical records'), findsOneWidget);
    expect(find.text('Vaccinations'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('AI Scan offers image entry but never invents a diagnosis', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession());
    await tapVisible(tester, find.text('AI Scan'));
    expect(find.text('Add a pet photo'), findsOneWidget);
    expect(find.text('Take photo'), findsOneWidget);
    expect(find.text('Upload photo'), findsOneWidget);
    expect(find.text('Add an eye photo'), findsNothing);
    expect(find.text('Area of concern (optional)'), findsNothing);
    expect(find.text('Chat with AI'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
