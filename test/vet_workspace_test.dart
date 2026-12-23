import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare/features/owner/owner_session.dart';
import 'package:petcare/features/veterinarian/vet_demo_store.dart';
import 'package:petcare/features/veterinarian/vet_workspace.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('demo store isolates account data and restores final report', () async {
    final a = VetDemoStore('account-a'), b = VetDemoStore('account-b');
    final visit = vetDemoVisits(DateTime(2026, 12, 18)).first
      ..diagnosis = 'Sample finding'..treatment = 'Sample plan'..status = 'Completed';
    await a.save({'visits': [visit.toJson()]});
    expect(await b.load(), isNull);
    final saved = (await a.load())!;
    final restored = VetVisit.fromJson(Map<String,dynamic>.from((saved['visits'] as List).first as Map));
    expect(restored.isFinal, isTrue);
    expect(restored.hasReport, isTrue);
    expect(restored.diagnosis, 'Sample finding');
  });
  testWidgets('doctor onboarding, navigation and account switch', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var switched = false;
    await tester.pumpWidget(MaterialApp(home: VeterinarianWorkspace(
      session: OwnerSession(id:'demo-test',requestedAccountType:'VETERINARIAN'),
      onSwitch: () => switched = true, onSignOut: () async {},
    )));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Open demo workspace'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Open demo workspace'));
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsOneWidget);
    await tester.tap(find.byKey(const Key('vet_tab_1')));
    await tester.pumpAndSettle();
    expect(find.text('Schedule'), findsWidgets);
    await tester.tap(find.byTooltip('Switch account'));
    expect(switched,isTrue);
    expect(tester.takeException(),isNull);
  });
}
