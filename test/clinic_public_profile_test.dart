import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/clinic_manager/clinic_data.dart';
import 'package:petcare/features/clinic_manager/clinic_operations.dart';
import 'package:petcare/features/owner/owner_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clinic_application_test.dart' show managerDraft;
import 'clinic_operations_test.dart' show fixture, request;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'Public details preserve private data, commission and gallery order',
    () async {
      final data = ClinicData();
      final b = data.ensureBranch('a', managerDraft().submit().demoApprove());
      b.profile['commission'] = '5';
      ClinicPublicDetails.save(
        b,
        {
          ...b.profile,
          'description': 'Local veterinary care',
          'commission': '99',
          'publicEmail': 'public@example.com',
        },
        [
          {'kind': 'cover', 'path': 'cover.jpg'},
          {'kind': 'gallery', 'path': 'room2.jpg'},
          {'kind': 'gallery', 'path': 'room1.jpg'},
        ],
      );
      await data.save();
      final restored = (await ClinicData.load()).branches['a']!;
      expect(restored.profile['commission'], '5');
      expect(restored.profile['email'], 'branch@example.com');
      expect(restored.profile['publicEmail'], 'public@example.com');
      expect(restored.profile['species'], 'Dogs, Cats');
      expect(ClinicPublicDetails.photo(restored, 'cover'), 'cover.jpg');
      expect(restored.rows(ClinicPublicDetails.photos).map((r) => r['path']), [
        'cover.jpg',
        'room2.jpg',
        'room1.jpg',
      ]);
    },
  );
  test('Invalid public data does not change saved profile', () {
    final b = ClinicData().ensureBranch(
      'a',
      managerDraft().submit().demoApprove(),
    );
    expect(
      () => ClinicPublicDetails.save(b, {
        ...b.profile,
        'branchName': 'New name',
        'publicEmail': 'invalid',
      }, []),
      throwsFormatException,
    );
    expect(b.profile['branchName'], 'Happy Paws');
    expect(
      () => ClinicPublicDetails.save(b, {...b.profile, 'species': ''}, []),
      throwsFormatException,
    );
  });
  test('Availability excludes overlapping and outside-hours slots', () {
    final f = fixture();
    f.data.createBooking('a', request(f));
    final slots = f.data.availableSlots(
      'a',
      doctorId: f.doctor,
      serviceId: f.service,
      dateValue: request(f)['date']!,
      patientId: f.patient,
    );
    expect(slots, containsAll(['09:00', '10:30', '20:30']));
    expect(slots, isNot(contains('09:45')));
    expect(slots, isNot(contains('10:00')));
    expect(slots, isNot(contains('10:15')));
    expect(slots, isNot(contains('20:45')));
  });
  testWidgets(
    'Owner opens public profile and clinic shop without private fields',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final data = ClinicData();
      final b = data.ensureBranch('a', managerDraft().submit().demoApprove());
      ClinicPublicDetails.save(b, {
        ...b.profile,
        'description': 'Local veterinary care',
      }, []);
      await data.save();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => ClinicOwnerPortal(
              session: OwnerSession(id: 'owner'),
              persistPet: () async {},
              importReport: (_, _, _, _, _) async {},
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      final profile = find.text('View clinic profile');
      await tester.ensureVisible(profile);
      await tester.tap(profile);
      await tester.pumpAndSettle();
      expect(find.text('About the clinic'), findsOneWidget);
      expect(find.text('Local veterinary care'), findsOneWidget);
      expect(find.text('branch@example.com'), findsNothing);
      expect(find.text('Demo Manager'), findsNothing);
      final shop = find.text('Clinic shop');
      await tester.ensureVisible(shop);
      await tester.tap(shop);
      await tester.pumpAndSettle();
      expect(find.text('No products found'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
