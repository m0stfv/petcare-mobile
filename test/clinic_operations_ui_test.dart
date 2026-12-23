import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/clinic_manager/clinic_application.dart';
import 'package:petcare/features/clinic_manager/clinic_data.dart';
import 'package:petcare/features/clinic_manager/clinic_operations.dart';
import 'package:petcare/features/owner/owner_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clinic_application_test.dart' show managerDraft;
import 'clinic_workspace_test.dart' show launchClinic;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('Approved manager opens operational navigation', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await ClinicLocalStore('id:demo')
        .save(managerDraft().submit().demoApprove());
    await launchClinic(tester);
    await tester.tap(find.text('Clinic Manager'));
    await tester.pumpAndSettle();
    expect(find.text('Clinic dashboard'), findsOneWidget);
    expect(find.text('Priority inbox'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('clinic_nav_Team')));
    await tester.pumpAndSettle();
    expect(find.text('Veterinary team'), findsOneWidget);
    await tester.tap(find.text('Invite veterinarian'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('clinic_op_name')),
      'Dr. Demo',
    );
    await tester.enterText(
      find.byKey(const ValueKey('clinic_op_email')),
      'vet@example.com',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Invited'), findsOneWidget);
    expect(
      (await ClinicData.load()).branches['id:demo']!
          .rows('team')
          .single['email'],
      'vet@example.com',
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('Local owner sees approved branch but not unrelated bookings', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = ClinicData();
    data.ensureBranch('id:manager', managerDraft().submit().demoApprove());
    await data.save();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ClinicOwnerPortal(
            session: OwnerSession(id: 'owner-a'),
            persistPet: () async {},
            importReport: (_, _, _, _, _) async {},
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Happy Paws'), findsOneWidget);
    await tester.tap(find.text('My bookings'));
    await tester.pumpAndSettle();
    expect(find.text('No local appointments'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
