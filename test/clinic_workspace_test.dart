import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/clinic_manager/clinic_application.dart';
import 'package:petcare/features/clinic_manager/clinic_workspace.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clinic_application_test.dart' show managerDraft;

Future<void> launchClinic(WidgetTester tester) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const ClinicWorkspace(
          accountId: 'demo',
          email: 'demo@example.com',
          name: 'Demo',
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Role chooser opens branch registration', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await launchClinic(tester);
    expect(find.text('Clinic Manager'), findsOneWidget);
    expect(find.text('Veterinarian'), findsOneWidget);
    await tester.tap(find.text('Clinic Manager'));
    await tester.pumpAndSettle();
    expect(find.text('Grow your clinic'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Register clinic'), 180);
    await tester.tap(find.text('Register clinic'));
    await tester.pumpAndSettle();
    expect(find.text('Register branch'), findsOneWidget);
    expect(find.byKey(const ValueKey('clinic_branchName')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pending branch is locked until simulated approval', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await ClinicLocalStore('id:demo').save(managerDraft().submit());
    await launchClinic(tester);
    await tester.tap(find.text('Clinic Manager'));
    await tester.pumpAndSettle();
    expect(find.text('Verification pending'), findsOneWidget);
    expect(find.text('Clinic dashboard'), findsNothing);
    await tester.scrollUntilVisible(find.text('Simulate approval'), 180);
    await tester.tap(find.text('Simulate approval'));
    await tester.pumpAndSettle();
    expect(find.text('Clinic dashboard'), findsOneWidget);
    expect(find.text('DEMO APPROVED'), findsOneWidget);
    expect(
      (await ClinicLocalStore('id:demo').load(ClinicRole.manager))!.review,
      ClinicReview.approved,
    );
    expect(tester.takeException(), isNull);
  });
}
