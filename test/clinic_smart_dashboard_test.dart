import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/clinic_manager/clinic_application.dart';
import 'package:petcare/features/clinic_manager/clinic_data.dart';
import 'package:petcare/features/clinic_manager/clinic_operations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clinic_application_test.dart' show managerDraft;
import 'clinic_operations_test.dart' show fixture, request;
import 'clinic_workspace_test.dart' show launchClinic;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openManager(WidgetTester tester, {bool seeded = false}) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await ClinicLocalStore('id:demo').save(managerDraft().submit().demoApprove());
    if (seeded) {
      final f = fixture();
      f.data.createBooking('a', request(f));
      f.branch.saveStock({
        'name': 'Bandage', 'category': 'Supply', 'batch': 'B1',
        'quantity': '1', 'minimum': '2', 'price': '10', 'expiry': '',
      });
      ClinicShop.saveProduct(f.branch, {
        'name': 'Pet brush', 'category': 'Care', 'price': '100',
        'stock': '5', 'status': 'Active',
      });
      ClinicShop.placeOrder(f.branch, ownerId: 'owner', name: 'Demo owner',
        phone: '01012345678', cart: {f.branch.rows(ClinicShop.products).single['id']!: 1},
        method: 'Pickup');
      f.data.branches['id:demo'] = f.data.branches.remove('a')!;
      await f.data.save();
    }
    await launchClinic(tester);
    await tester.tap(find.text('Clinic Manager'));
    await tester.pumpAndSettle();
  }

  testWidgets('Smart dashboard uses real empty state and opens attention center', (tester) async {
    await openManager(tester);
    expect(find.text('0 items need attention'), findsOneWidget);
    final action = find.byKey(const ValueKey('clinic_smart_action_0'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('All caught up'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Swipe reveals actual pending booking and opens filtered list', (tester) async {
    await openManager(tester, seeded: true);
    expect(find.text('3 items need attention'), findsOneWidget);
    final carousel = find.byKey(const ValueKey('clinic_smart_carousel'));
    await tester.drag(carousel, const Offset(-330, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 new appointment'), findsOneWidget);
    final action = find.byKey(const ValueKey('clinic_smart_action_1'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Appointments'), findsOneWidget);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Pending')).selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Shop card opens orders directly and saves manager response', (tester) async {
    await openManager(tester, seeded: true);
    for (var i = 0; i < 2; i++) {
      final arrow = find.byTooltip('Next overview card');
      await tester.ensureVisible(arrow);
      await tester.tap(arrow);
      await tester.pumpAndSettle();
    }
    expect(find.text('1 new order'), findsOneWidget);
    final action = find.byKey(const ValueKey('clinic_smart_action_2'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Shop orders'), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, 'Confirmed');
    await tester.scrollUntilVisible(confirm, 150, scrollable: find.byType(Scrollable).last);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect((await ClinicData.load()).branches['id:demo']!.rows(ClinicShop.orders).single['status'], 'Confirmed');
    expect(tester.takeException(), isNull);
  });
}
