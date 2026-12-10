import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;
import 'owner_frontend_test.dart' show samplePet;

void main() {
  testWidgets('Profile offers a direct My Pets entry', (tester) async {
    final session = OwnerSession()..pets.add(samplePet('Koko'));
    await launchOwner(tester, session);
    await tapVisible(tester, find.byKey(const Key('owner_tab_4')));
    await tapVisible(tester, find.text('My Pets'));
    expect(find.text('My pets'), findsOneWidget);
    expect(find.text('Koko'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Weight tracker saves a local measurement', (tester) async {
    final session = OwnerSession()..pets.add(samplePet('Koko'));
    await launchOwner(tester, session);
    await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
    await tapVisible(tester, find.text('Weight tracker'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Weight (kg)'),
      '12.5',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Log weight'));
    expect(session.pets.single.weight, '12.5 kg');
    expect(find.text('12.5 kg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Adoption shows optional owner delivery separately from free adoption',
    (tester) async {
      await launchOwner(tester, OwnerSession());
      await tapVisible(tester, find.text('Adoption'));
      await tapVisible(tester, find.text('View details').first);
      expect(find.text('Adoption fee: EGP 0'), findsOneWidget);
      expect(find.text('Owner delivery · EGP 100 · Cairo'), findsOneWidget);
      await tapVisible(tester, find.text('Request adoption'));
      await tapVisible(tester, find.text('Owner delivery'));
      expect(
        find.widgetWithText(TextField, 'Private delivery address'),
        findsOneWidget,
      );
      expect(
        find.text('Adoption fee: EGP 0\nDelivery fee: EGP 100'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
