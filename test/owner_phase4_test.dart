import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;
import 'owner_frontend_test.dart' show samplePet;

void main() {
  testWidgets('Pet cards offer health shortcuts and profile navigation', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.byKey(const Key('owner_tab_2')));
    expect(find.text('Health records'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    await tapVisible(tester, find.text('View pet profile'));
    expect(find.text('Digital Pet ID'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Selected vaccination opens a dedicated form and saves record', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
    await tapVisible(tester, find.text('Medical records'));
    await tapVisible(tester, find.text('Vaccinations'));
    await tapVisible(tester, find.text('Add vaccination'));
    expect(find.text('Vaccination details'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Vaccine name'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Vaccine name'),
      'Sample vaccination',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Sample vaccination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Booking uses doctor and slot then shows structured review', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.text('Vet'));
    await tapVisible(tester, find.text('Happy Paws Veterinary'));
    await tapVisible(tester, find.text('Book appointment'));
    await tapVisible(tester, find.text('Dr. Sara Ahmed'));
    final slots = find.byWidgetPredicate(
      (w) =>
          w is ChoiceChip &&
          w.onSelected != null &&
          w.label is Text &&
          const [
            '09:00 AM',
            '10:30 AM',
            '11:30 AM',
            '01:00 PM',
            '02:30 PM',
            '04:00 PM',
          ].contains((w.label as Text).data),
    );
    expect(slots, findsWidgets);
    await tapVisible(tester, slots.first);
    await tapVisible(tester, find.text('Review booking'));
    expect(find.text('Appointment summary'), findsOneWidget);
    expect(find.text('Dr. Sara Ahmed'), findsOneWidget);
    await tapVisible(tester, find.text('Send request'));
    expect(find.text('Appointment details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
