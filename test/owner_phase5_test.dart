import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;
import 'owner_frontend_test.dart' show samplePet;

void main() {
  testWidgets('Health reminders opens the actual calendar', (tester) async {
    final session = OwnerSession()..pets.add(samplePet('Koko'));
    await launchOwner(tester, session);
    await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
    await tapVisible(tester, find.text('Health reminders'));
    expect(find.text('Care calendar'), findsOneWidget);
    expect(find.byTooltip('Next month'), findsOneWidget);
    expect(find.text('All pets'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Next month'));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Product variant price and quantity are carried into cart', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession());
    await tapVisible(tester, find.text('Search vets, products and services'));
    await tester.enterText(find.byKey(const Key('owner_search_input')), 'rope');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Rope chew toy'));
    await tapVisible(tester, find.text('Large'));
    await tapVisible(tester, find.text('Add to cart'));
    await tapVisible(tester, find.text('View cart (1)'));
    expect(find.text('Rope chew toy · Large\nEGP 240'), findsOneWidget);
    expect(find.text('Subtotal · EGP 240'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Profile uses one unified activity destination', (tester) async {
    await launchOwner(tester, OwnerSession());
    await tapVisible(tester, find.byKey(const Key('owner_tab_4')));
    await tapVisible(tester, find.text('Activity'));
    expect(find.text('Your updates'), findsOneWidget);
    expect(find.text('Mark all as read'), findsOneWidget);
    expect(find.text('You’re all caught up!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
