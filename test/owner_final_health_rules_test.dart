import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/owner/owner_rules.dart';

void main() {
  test('Medication is scheduled for the whole first and last calendar day', () {
    final start = DateTime(2026, 12, 11, 18);
    final end = DateTime(2026, 12, 13, 8);
    expect(
      OwnerPreviewRules.medicationScheduledOn(
        DateTime(2026, 12, 11),
        start,
        end,
      ),
      isTrue,
    );
    expect(
      OwnerPreviewRules.medicationScheduledOn(
        DateTime(2026, 12, 13, 23),
        start,
        end,
      ),
      isTrue,
    );
    expect(
      OwnerPreviewRules.medicationScheduledOn(
        DateTime(2026, 12, 10),
        start,
        end,
      ),
      isFalse,
    );
    expect(
      OwnerPreviewRules.medicationScheduledOn(
        DateTime(2026, 12, 14),
        start,
        end,
      ),
      isFalse,
    );
  });
  test('Open-ended treatments remain scheduled until completed', () {
    final start = DateTime(2026, 12, 11);
    final day = DateTime(2027, 1, 1);
    expect(OwnerPreviewRules.medicationScheduledOn(day, start, null), isTrue);
    expect(
      OwnerPreviewRules.medicationScheduledOn(
        day,
        start,
        null,
        completed: true,
      ),
      isFalse,
    );
  });
  test(
    'Dose keys preserve existing date format and separate calendar days',
    () {
      expect(
        OwnerPreviewRules.careDayKey(DateTime(2026, 12, 11, 23)),
        '2026-12-11',
      );
      expect(
        OwnerPreviewRules.careDayKey(DateTime(2026, 12, 12)),
        '2026-12-12',
      );
    },
  );
}
