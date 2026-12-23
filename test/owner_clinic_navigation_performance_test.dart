import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;
import 'owner_frontend_test.dart' show samplePet;

void main() {
  testWidgets(
    'Clinic tabs are independent and search carries the selected service into booking',
    (tester) async {
      await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
      await tapVisible(tester, find.text('Vet'));
      await tapVisible(tester, find.text('Happy Paws Veterinary'));
      expect(find.text('Available services'), findsNothing);
      expect(find.text('General checkup'), findsNothing);
      expect(find.text('Dr. Sara Ahmed'), findsNothing);
      final explore = find.byKey(const Key('clinic_explore_services'));
      expect(explore.hitTestable(), findsOneWidget);
      await tapVisible(tester, explore);
      expect(find.text('6 services'), findsOneWidget);
      final search = find.byKey(const Key('clinic_service_search'));
      await tapVisible(tester, search);
      await tester.enterText(search, 'imaging');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('1 service'), findsOneWidget);
      expect(find.text('General checkup'), findsNothing);
      expect(find.text('Diagnostic imaging'), findsOneWidget);
      await tapVisible(tester, find.text('Diagnostic imaging'));
      expect(find.text('Selected service'), findsOneWidget);
      expect(find.text('Diagnostic imaging'), findsOneWidget);
      expect(find.text('Select service'), findsNothing);
      expect(find.byKey(const Key('owner_glass_dock')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Main dock hides on downward scroll and returns on upward scroll',
    (tester) async {
      await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
      final list = find.byKey(const ValueKey('owner-tab-0'));
      final dock = find.byKey(const Key('owner_glass_dock'));
      expect(dock, findsOneWidget);
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(dock, findsNothing);
      await tester.drag(list, const Offset(0, 180));
      await tester.pumpAndSettle();
      expect(dock, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
