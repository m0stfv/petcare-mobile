import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;

OwnerPet samplePet(String name) => OwnerPet(
  name: name,
  species: 'Dog',
  breed: 'Mixed breed',
  age: '2 years',
  gender: 'Male',
  neutered: 'Not sure',
  conditions: [],
  notes: '',
);

void main() {
  testWidgets('Multi pet controls select the next companion', (tester) async {
    final session = OwnerSession()
      ..pets.addAll([samplePet('Koko'), samplePet('Max')]);
    await launchOwner(tester, session);
    expect(find.text('Koko'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Switch pet'));
    await tapVisible(tester, find.text('Max'));
    expect(find.text('1 / 2'), findsNothing);
    expect(find.text('Max'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Unified search matches real demo catalog entries', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession());
    await tapVisible(tester, find.text('Search vets, products and services'));
    await tester.enterText(find.byKey(const Key('owner_search_input')), 'rope');
    await tester.pumpAndSettle();
    expect(find.text('Rope chew toy'), findsOneWidget);
    expect(find.text('Happy Paws Veterinary'), findsNothing);
    await tapVisible(tester, find.text('Rope chew toy'));
    expect(find.text('Product details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Store catalog adds an item to shared cart', (tester) async {
    await launchOwner(tester, OwnerSession());
    await tapVisible(tester, find.byKey(const Key('owner_tab_3')));
    await tapVisible(tester, find.text('Browse'));
    await tapVisible(tester, find.byTooltip('Add Rope chew toy to cart'));
    await tapVisible(tester, find.text('View cart (1)'));
    expect(find.text('Subtotal · EGP 180'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Lost and found toggles sample listing filters', (tester) async {
    await launchOwner(tester, OwnerSession());
    await tapVisible(tester, find.text('Lost pets'));
    expect(find.text('Rocky'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Found'));
    expect(find.text('Grey cat'), findsOneWidget);
    expect(find.text('Rocky'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Care schedule accepts a reminder in the current session', (
    tester,
  ) async {
    final session = OwnerSession()..pets.add(samplePet('Koko'));
    await launchOwner(tester, session);
    await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
    await tapVisible(tester, find.text('Health reminders'));
    await tapVisible(tester, find.text('Add reminder'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Rabies booster',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Rabies booster'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
