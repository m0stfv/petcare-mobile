import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/clinic_manager/clinic_application.dart';
import 'package:shared_preferences/shared_preferences.dart';

ClinicApplication managerDraft() => ClinicApplication(
  role: ClinicRole.manager,
  fields: const {
    'branchName': 'Happy Paws',
    'governorate': 'Cairo',
    'address': 'Nasr City',
    'phone': '01001234567',
    'name': 'Demo Manager',
    'email': 'branch@example.com',
  },
  species: const ['Dogs', 'Cats'],
  documents: const {
    'license': 'Sample',
    'identity': 'Sample',
    'responsibleVet': 'Sample',
  },
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Branch requires valid contact, animal types and all documents', () {
    final draft = managerDraft();
    expect(draft.canSubmit, isTrue);
    expect(draft.copyWith(species: []).canSubmit, isFalse);
    expect(draft.copyWith(documents: {}).canSubmit, isFalse);
    expect(
      draft.copyWith(fields: {...draft.fields, 'email': 'invalid'}).canSubmit,
      isFalse,
    );
    expect(
      draft
          .copyWith(fields: {...draft.fields, 'governorate': 'Unknown'})
          .canSubmit,
      isFalse,
    );
    expect(() => draft.demoApprove(), throwsStateError);
  });

  test('Review requires submission and replacement after correction', () {
    final pending = managerDraft().submit();
    expect(pending.review, ClinicReview.pending);
    expect(pending.canSubmit, isFalse);
    final correction = pending.demoRequestCorrection();
    expect(correction.review, ClinicReview.correction);
    expect(correction.documents.containsKey('license'), isFalse);
    expect(correction.canSubmit, isFalse);
    expect(() => correction.submit(), throwsStateError);
    final resubmitted = correction
        .copyWith(
          documents: {...correction.documents, 'license': 'Replacement'},
        )
        .submit();
    expect(resubmitted.demoApprove().review, ClinicReview.approved);
  });

  test(
    'Separate branch accounts and independent professional roles persist',
    () async {
      final first = ClinicLocalStore('id:branch-a');
      final second = ClinicLocalStore('id:branch-b');
      await first.save(managerDraft().submit().demoApprove());
      await first.save(ClinicApplication(role: ClinicRole.veterinarian));
      await second.save(
        managerDraft().copyWith(
          fields: {...managerDraft().fields, 'branchName': 'Branch B'},
        ),
      );
      final reopened = ClinicLocalStore('id:branch-a');
      expect(
        (await reopened.load(ClinicRole.manager))!.displayName,
        'Happy Paws',
      );
      expect(
        (await reopened.load(ClinicRole.manager))!.review,
        ClinicReview.approved,
      );
      expect(
        (await reopened.load(ClinicRole.veterinarian))!.review,
        ClinicReview.draft,
      );
      expect((await second.load(ClinicRole.manager))!.displayName, 'Branch B');
      expect(await second.load(ClinicRole.veterinarian), isNull);
    },
  );

  test('Veterinarian verification is separate from branch verification', () {
    final vet = ClinicApplication(
      role: ClinicRole.veterinarian,
      fields: const {
        'name': 'Demo Vet',
        'email': 'vet@example.com',
        'phone': '01001234567',
        'registration': 'DEMO-1',
        'specialty': 'General practice',
      },
      documents: const {
        'identity': 'Sample',
        'qualification': 'Sample',
        'registration': 'Sample',
      },
    );
    expect(vet.canSubmit, isTrue);
    expect(vet.submit().demoApprove().review, ClinicReview.approved);
    expect(vet.requiredDocuments.containsKey('license'), isFalse);
  });
}
