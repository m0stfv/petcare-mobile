import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;
import 'owner_frontend_test.dart' show samplePet;

void main() {
  testWidgets('Clinic browsing retains navigation and can switch tabs', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.text('Vet'));
    final store = find.byKey(const Key('owner_tab_3'));
    expect(store, findsOneWidget);
    final list = find.byType(ListView).first;
    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(store, findsNothing);
    await tester.drag(list, const Offset(0, 180));
    await tester.pumpAndSettle();
    expect(store, findsOneWidget);
    await tapVisible(tester, store);
    expect(find.text('Pet shop'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Service chosen in clinic is summarized instead of repeated', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.text('Vet'));
    await tapVisible(tester, find.text('Happy Paws Veterinary'));
    expect(find.byKey(const Key('owner_tab_1')), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('clinic_tab_Services')));
    await tapVisible(tester, find.text('Vaccination'));
    expect(find.text('Selected service'), findsOneWidget);
    expect(find.text('Vaccination'), findsOneWidget);
    expect(find.text('Select service'), findsNothing);
    expect(find.byKey(const Key('owner_tab_1')), findsNothing);
    await tapVisible(tester, find.text('Change'));
    await tapVisible(tester, find.text('Dental care'));
    expect(find.text('Selected service'), findsOneWidget);
    expect(find.text('Dental care'), findsOneWidget);
    expect(find.text('Select service'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Doctor and service selections are carried from doctor profile', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.text('Vet'));
    await tapVisible(tester, find.text('Happy Paws Veterinary'));
    await tapVisible(tester, find.byKey(const Key('clinic_tab_Doctors')));
    await tapVisible(tester, find.text('Dr. Sara Ahmed'));
    await tapVisible(tester, find.text('Vaccination'));
    expect(find.text('Selected doctor'), findsOneWidget);
    expect(find.text('Selected service'), findsOneWidget);
    expect(find.text('Dr. Sara Ahmed'), findsOneWidget);
    expect(find.text('Select doctor'), findsNothing);
    expect(find.text('Select service'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Personal information has searchable governorate and fixed save',
    (tester) async {
      await launchOwner(
        tester,
        OwnerSession(name: 'Demo User', email: 'demo@example.com'),
      );
      await tapVisible(tester, find.byKey(const Key('owner_tab_4')));
      await tapVisible(tester, find.text('Personal information'));
      expect(
        find.byKey(const Key('personal_information_save')).hitTestable(),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Select governorate'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Search governorates'),
        'Cairo',
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(ListTile, 'Cairo'));
      expect(find.text('Cairo'), findsOneWidget);
      expect(
        find.byKey(const Key('personal_information_save')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
