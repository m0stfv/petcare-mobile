import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/clinic_manager/clinic_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clinic_application_test.dart' show managerDraft;

({
  ClinicData data,
  ClinicBranch branch,
  String doctor,
  String patient,
  String service,
})
fixture() {
  final data = ClinicData();
  final branch = data.ensureBranch('a', managerDraft().submit().demoApprove());
  branch.invite({'name': 'Dr. Demo', 'email': 'vet@example.com'});
  final doctor = branch.rows('team').single['id']!;
  branch.membership(doctor, 'Active', manager: false, email: 'vet@example.com');
  branch.saveService({
    'name': 'Consultation',
    'price': '200',
    'duration': '30',
  });
  branch.savePatient({
    'name': 'Luna',
    'species': 'Cats',
    'owner': 'Demo owner',
    'phone': '01001234567',
  });
  return (
    data: data,
    branch: branch,
    doctor: doctor,
    patient: branch.rows('patients').single['id']!,
    service: branch.rows('services').single['id']!,
  );
}

ClinicRow request(
  ({
    ClinicData data,
    ClinicBranch branch,
    String doctor,
    String patient,
    String service,
  })
  f, {
  String time = '10:00',
}) => {
  'doctorId': f.doctor,
  'patientId': f.patient,
  'serviceId': f.service,
  'date': ClinicData.day(DateTime.now().add(const Duration(days: 1))),
  'time': time,
  'source': 'Manual',
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Approval required and branches are independent', () {
    final data = ClinicData();
    expect(() => data.ensureBranch('x', managerDraft()), throwsStateError);
    final first = data.ensureBranch('a', managerDraft().submit().demoApprove());
    final second = data.ensureBranch(
      'b',
      managerDraft().submit().demoApprove(),
    );
    first.saveService({
      'name': 'Consultation',
      'price': '200',
      'duration': '30',
    });
    expect(second.rows('services'), isEmpty);
  });
  test(
    'Invitations require the matching veterinarian and no duplicate membership',
    () {
      final b = ClinicData().ensureBranch(
        'a',
        managerDraft().submit().demoApprove(),
      );
      b.invite({'name': 'Vet', 'email': 'vet@example.com'});
      final id = b.rows('team').single['id']!;
      expect(
        () => b.membership(
          id,
          'Active',
          manager: false,
          email: 'other@example.com',
        ),
        throwsStateError,
      );
      expect(
        () => b.membership(
          id,
          'Active',
          manager: true,
          email: 'manager@example.com',
        ),
        throwsStateError,
      );
      expect(
        () => b.invite({'name': 'Vet', 'email': 'VET@example.com'}),
        throwsStateError,
      );
      b.membership(id, 'Active', manager: false, email: 'vet@example.com');
      expect(b.rows('team').single['status'], 'Active');
    },
  );
  test('Join requests need manager approval', () {
    final b = ClinicData().ensureBranch(
      'a',
      managerDraft().submit().demoApprove(),
    );
    b.invite({'name': 'Vet', 'email': 'vet@example.com'}, request: true);
    final id = b.rows('team').single['id']!;
    expect(
      () =>
          b.membership(id, 'Active', manager: false, email: 'vet@example.com'),
      throwsStateError,
    );
    b.membership(id, 'Active', manager: true, email: 'branch@example.com');
    expect(b.rows('team').single['status'], 'Active');
  });
  test('Invalid services, duplicate patients and malformed dates rejected', () {
    final f = fixture();
    expect(
      () => f.branch.saveService({
        'name': 'Other',
        'price': '-1',
        'duration': '30',
      }),
      throwsFormatException,
    );
    expect(
      () => f.branch.savePatient({
        'name': 'luna',
        'species': 'Cats',
        'owner': 'Demo owner',
        'phone': '01001234567',
      }),
      throwsStateError,
    );
    expect(() => ClinicData.date('2026-02-30'), throwsFormatException);
    expect(() => ClinicData.minutes('24:00'), throwsFormatException);
  });
  test('Appointment price snapshot, overlap, working hours and reschedule', () {
    final f = fixture();
    f.branch.setDoctorPrice(f.doctor, f.service, '250');
    final first = f.data.createBooking('a', request(f));
    expect(first['fee'], '250');
    expect(
      () => f.data.createBooking('a', request(f, time: '10:15')),
      throwsStateError,
    );
    expect(
      () => f.data.createBooking('a', request(f, time: '08:00')),
      throwsStateError,
    );
    f.branch.setDoctorPrice(f.doctor, f.service, '300');
    expect(first['fee'], '250');
    f.data.reschedule('a', first['id']!, {'time': '11:00'});
    expect(first['status'], 'Pending');
    expect(first['time'], '11:00');
    expect(f.data.createBooking('a', request(f, time: '10:00'))['fee'], '300');
  });
  test('Cross-branch doctor overlap and approved leave', () {
    final f = fixture();
    f.data.createBooking('a', request(f));
    final b = f.data.ensureBranch('b', managerDraft().submit().demoApprove());
    b.invite({'name': 'Same vet', 'email': 'vet@example.com'});
    final doctor = b.rows('team').single['id']!;
    b.membership(doctor, 'Active', manager: false, email: 'vet@example.com');
    b.saveService({'name': 'Exam', 'price': '100', 'duration': '30'});
    b.savePatient({
      'name': 'Max',
      'species': 'Dogs',
      'owner': 'Other',
      'phone': '01000000000',
    });
    final values = {
      ...request(f),
      'doctorId': doctor,
      'serviceId': b.rows('services').single['id']!,
      'patientId': b.rows('patients').single['id']!,
    };
    expect(() => f.data.createBooking('b', values), throwsStateError);
    b.add('leave', {
      'email': 'vet@example.com',
      'from': values['date']!,
      'to': values['date']!,
      'status': 'Approved',
    });
    expect(
      () => f.data.createBooking('b', {...values, 'time': '13:00'}),
      throwsStateError,
    );
  });
  test(
    'Consultation permissions, drafts, stock deduction and partial payment',
    () {
      final f = fixture();
      final visit = f.data.createBooking('a', request(f));
      final id = visit['id']!;
      expect(
        () => f.data.transition(
          'a',
          id,
          'Confirmed',
          manager: false,
          doctorId: 'other',
        ),
        throwsStateError,
      );
      f.data.transition('a', id, 'Confirmed', manager: true, doctorId: '');
      expect(
        () => f.data.transition(
          'a',
          id,
          'Checked in',
          manager: true,
          doctorId: '',
        ),
        throwsStateError,
      );
      // Set the fixture to the checked-in stage without depending on the clock.
      visit['status'] = 'Checked in';
      expect(
        () => f.data.transition(
          'a',
          id,
          'In consultation',
          manager: true,
          doctorId: '',
        ),
        throwsStateError,
      );
      f.data.transition(
        'a',
        id,
        'In consultation',
        manager: false,
        doctorId: f.doctor,
      );
      f.branch.saveStock({
        'name': 'Sample stock',
        'category': 'Supply',
        'batch': 'B1',
        'quantity': '5',
        'minimum': '2',
        'price': '20',
        'expiry': '',
      });
      final stock = f.branch.rows('inventory').single;
      final report = {
        'findings': 'Demo findings',
        'diagnosis': 'Demo assessment',
        'instructions': 'Demo instructions',
        'stockId': stock['id']!,
        'used': '2',
      };
      expect(
        () => f.data.report('a', id, 'other', report, finish: true),
        throwsStateError,
      );
      f.data.report('a', id, f.doctor, report, finish: false);
      expect(stock['quantity'], '5');
      expect(
        () => f.data.report('a', id, f.doctor, {
          ...report,
          'used': '6',
        }, finish: true),
        throwsStateError,
      );
      f.data.report('a', id, f.doctor, report, finish: true);
      expect(stock['quantity'], '3');
      expect(visit['fee'], '240');
      expect(visit['status'], 'Ready for billing');
      expect(
        () => f.data.report('a', id, f.doctor, report, finish: true),
        throwsStateError,
      );
      expect(f.branch.rows('reports'), hasLength(1));
      f.data.payment('a', id, 100, 'Cash');
      expect(() => f.data.payment('a', id, 141, 'Cash'), throwsStateError);
      f.data.transition('a', id, 'Completed', manager: true, doctorId: '');
      f.data.payment('a', id, 140, 'Card at clinic');
      expect(visit['paid'], '240');
      expect(f.branch.rows('payments'), hasLength(2));
    },
  );
  test('Local persistence round-trip and copy isolation', () async {
    final f = fixture();
    final visit = f.data.createBooking('a', request(f));
    await f.data.save();
    final copy = await ClinicData.load();
    expect(copy.branches['a']!.rows('bookings').single['id'], visit['id']);
    copy.branches['a']!.rows('bookings').single['status'] = 'Cancelled';
    expect(
      (await ClinicData.load()).branches['a']!
          .rows('bookings')
          .single['status'],
      'Pending',
    );
  });
}
