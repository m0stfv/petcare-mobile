import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/owner/owner_session.dart';

import 'owner_home_test.dart' show launchOwner, tapVisible;

void main() {
  testWidgets('Glass dock retains five accessible destinations', (
    tester,
  ) async {
    await launchOwner(tester, OwnerSession());
    expect(find.byKey(const Key('owner_glass_dock')), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      expect(find.byKey(Key('owner_tab_$i')), findsOneWidget);
    }
    for (final i in [2, 3, 4, 1, 0]) {
      await tapVisible(tester, find.byKey(Key('owner_tab_$i')));
      for (var j = 0; j < 5; j++) {
        final semantics = tester.widget<Semantics>(
          find.byKey(Key('owner_glass_semantics_$j')),
        );
        expect(semantics.properties.selected, j == i);
        final raised = tester.getCenter(find.byKey(Key('owner_glass_icon_$i')));
        final icon = tester.getCenter(find.byKey(Key('owner_glass_icon_$j')));
        if (j != i) expect(raised.dy, lessThan(icon.dy));
      }
      expect(tester.takeException(), isNull);
    }
  });
}
