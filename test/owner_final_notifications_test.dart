import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;

void main() {
  testWidgets('Adoption update opens the exact listing rather than the list', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession());
    await tapVisible(tester, find.text('Adoption'));
    await tapVisible(tester, find.text('View details').first);
    await tapVisible(tester, find.text('Request adoption'));
    final notes = find.widgetWithText(
      TextField,
      'Tell the owner about your home',
    );
    await Scrollable.ensureVisible(tester.element(notes));
    await tester.enterText(notes, 'A safe home for a pet');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.text('I understand the responsibilities of caring for a pet.'),
    );
    await tapVisible(tester, find.text('Send adoption request'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Notifications'));
    await tapVisible(tester, find.text('Demo adoption request sent'));
    expect(find.text('Meet Milo'), findsOneWidget);
    expect(find.text('Adoption fee: EGP 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
