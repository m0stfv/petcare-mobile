import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;
import 'owner_frontend_test.dart' show samplePet;

void main() {
  testWidgets('Visit reports cannot be manually added', (tester) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
    await tapVisible(tester, find.text('Medical records'));
    await tapVisible(tester, find.text('Visit Reports'));
    expect(find.text('No visit reports yet'), findsOneWidget);
    expect(find.text('Add record'), findsNothing);
    await tapVisible(tester, find.text('View all records'));
    await tapVisible(tester, find.text('Add record'));
    expect(find.text('Add medical record'), findsOneWidget);
    expect(find.text('Visits'), findsNothing);
    expect(find.text('Visit title'), findsNothing);
    await tapVisible(tester, find.byTooltip('Close form'));
    await tapVisible(tester, find.text('Documents'));
    expect(find.text('Upload document'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Demo completed booking creates a read-only linked visit report',
    (tester) async {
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
      await tapVisible(tester, find.text('Send request'));
      await tapVisible(tester, find.text('Demo controls'));
      await tapVisible(tester, find.text('Simulate approval (demo)'));
      if (find.text('Simulate completed visit (demo)').evaluate().isEmpty) {
        await tapVisible(tester, find.text('Demo controls'));
      }
      await tapVisible(tester, find.text('Simulate completed visit (demo)'));
      await tapVisible(tester, find.text('View visit report'));
      expect(find.text('Clinic report (demo) · Read only'), findsOneWidget);
      expect(find.text('Visit · General checkup'), findsOneWidget);
      expect(find.byTooltip('Edit Visit · General checkup'), findsNothing);
      expect(find.byTooltip('Delete Visit · General checkup'), findsNothing);
      expect(find.text('Add record'), findsNothing);
      await tapVisible(tester, find.text('View report details'));
      expect(find.text('Visit report details'), findsOneWidget);
      expect(find.text('Koko · Dog'), findsOneWidget);
      expect(find.text('Happy Paws Veterinary'), findsOneWidget);
      expect(find.text('Dr. Sara Ahmed'), findsOneWidget);
      expect(find.text('Clinic report (demo) · Read only'), findsOneWidget);
      expect(find.byTooltip('Edit Visit · General checkup'), findsNothing);
      expect(find.byTooltip('Delete Visit · General checkup'), findsNothing);
      // Return from report, records, booking, and clinic routes to the shell.
      final notification = find.byTooltip('Notifications');
      for (var i = 0; i < 8 && notification.evaluate().isEmpty; i++) {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tapVisible(tester, notification);
      await tapVisible(tester, find.text('Demo visit report available'));
      expect(find.text('Visit report details'), findsOneWidget);
      expect(find.text('Clinic report (demo) · Read only'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
