import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_frontend_test.dart' show samplePet;
import 'owner_home_test.dart' show launchOwner, tapVisible;

void main() {
  testWidgets('Recurring reminder completion is shared with the calendar', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession()..pets.add(samplePet('Koko')));
    await tapVisible(tester, find.byKey(const Key('owner_pet_card')));
    await tapVisible(tester, find.text('Reminders'));
    await tapVisible(tester, find.text('Add reminder'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Fresh water',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Daily'));
    await tapVisible(tester, find.text('Save'));
    final completed = find.widgetWithText(CheckboxListTile, 'Completed today');
    expect(tester.widget<CheckboxListTile>(completed).value, isFalse);
    await tapVisible(tester, completed);
    expect(tester.widget<CheckboxListTile>(completed).value, isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Health reminders'));
    final calendarTask = find.widgetWithText(CheckboxListTile, 'Fresh water');
    expect(tester.widget<CheckboxListTile>(calendarTask).value, isTrue);
    await tapVisible(tester, calendarTask);
    expect(tester.widget<CheckboxListTile>(calendarTask).value, isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Reminders'));
    expect(tester.widget<CheckboxListTile>(completed).value, isFalse);
    expect(tester.takeException(), isNull);
  });
}
