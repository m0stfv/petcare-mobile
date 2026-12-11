import 'package:petcare/features/owner/owner_local_account_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare/app.dart';
import 'package:petcare/features/onboarding/petcare_intro_screen.dart';

const seenKey = 'petcare_onboarding_completed_v1';

final next = find.byKey(const Key('onboarding_next'));
final skip = find.byKey(const Key('onboarding_skip'));
final start = find.byKey(const Key('get_started_button'));
final language = find.byKey(const Key('language_button'));

Future<void> launch(WidgetTester tester, {bool seen = false}) async {
  SharedPreferences.setMockInitialValues({seenKey: seen});

  await tester.binding.setSurfaceSize(const Size(390, 844));

  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(const ProviderScope(child: PetCareApp()));

  await tester.pump();
}

Future<void> finishSplash(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 2000));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(OwnerLocalAccountStore.useMemoryStoreForTesting);
  tearDown(OwnerLocalAccountStore.resetTestingOverrides);
  testWidgets('Splash displays logo and opens onboarding', (tester) async {
    await launch(tester);

    expect(find.byType(PetCareSplashScreen), findsOneWidget);

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.semanticLabel == 'PetCare logo',
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 1000));

    expect(find.byType(PetCareSplashScreen), findsOneWidget);

    await finishSplash(tester);

    expect(find.byType(PetCareOnboardingScreen), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Next navigates through all three screens', (tester) async {
    await launch(tester);
    await finishSplash(tester);

    expect(find.text('Welcome to\nPetCare'), findsOneWidget);

    await tap(tester, next);

    expect(find.text('Find\ntrusted\ncare').hitTestable(), findsOneWidget);

    await tap(tester, next);

    expect(
      find.text('Everything\nfor your\npet').hitTestable(),
      findsOneWidget,
    );

    expect(start, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Get started saves onboarding completion', (tester) async {
    await launch(tester);
    await finishSplash(tester);

    await tap(tester, next);
    await tap(tester, next);
    await tap(tester, start);

    expect(find.text('Sign In'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getBool(seenKey), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skip opens Sign In and saves completion', (tester) async {
    await launch(tester);
    await finishSplash(tester);

    await tap(tester, skip);

    expect(find.text('Sign In'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getBool(seenKey), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Returning user bypasses onboarding', (tester) async {
    await launch(tester, seen: true);
    await finishSplash(tester);

    expect(find.text('Sign In'), findsOneWidget);

    expect(find.byType(PetCareOnboardingScreen), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Swipe and language controls work', (tester) async {
    await launch(tester);
    await finishSplash(tester);

    await tester.drag(find.byType(PageView), const Offset(-320, 0));

    await tester.pumpAndSettle();

    expect(find.text('Find\ntrusted\ncare').hitTestable(), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(320, 0));

    await tester.pumpAndSettle();

    expect(find.text('Welcome to\nPetCare').hitTestable(), findsOneWidget);

    await tap(tester, language);

    expect(Directionality.of(tester.element(next)), TextDirection.rtl);

    await tap(tester, language);

    expect(find.text('Next'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
