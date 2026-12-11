import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;
import 'owner_frontend_test.dart' show samplePet;

void main() {
  for (final entry in const [
    ('Vaccinations', 'Add vaccination'),
    ('Medications', 'Add medication'),
    ('Visit Reports', 'No visit reports yet'),
    ('Reminders', 'Add reminder'),
  ]) {
    testWidgets('Health overview opens ${entry.$1} for selected pet', (
      tester,
    ) async {
      final session = OwnerSession()
        ..pets.addAll([samplePet('Koko'), samplePet('Luna')]);
      await launchOwner(tester, session);
      await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
      expect(find.text('Health overview'), findsOneWidget);
      await tapVisible(tester, find.text(entry.$1));
      expect(find.text(entry.$2), findsOneWidget);
      if (entry.$1 == 'Reminders') {
        expect(find.text('Care reminders'), findsOneWidget);
        expect(find.text('Koko · Care schedule'), findsOneWidget);
      } else {
        expect(find.text('Medical records'), findsOneWidget);
        expect(find.text('Koko · Digital health records'), findsOneWidget);
      }
      expect(find.text('Luna · Digital health records'), findsNothing);
      expect(find.text('Luna · Care schedule'), findsNothing);
      if (entry.$1 == 'Visit Reports') {
        expect(find.text('Add record'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
