import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:petcare/features/clinic_manager/clinic_data.dart';
import 'package:petcare/features/clinic_manager/clinic_operations.dart';
import 'package:petcare/features/owner/owner_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('Owner can browse, place pickup order and see only own orders', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = ClinicData();
    final branch = ClinicBranch(profile: {'branchName': 'Demo clinic'});
    data.branches['clinic'] = branch;
    ClinicShop.saveProduct(branch, {
      'name': 'Pet brush',
      'category': 'Care',
      'price': '100',
      'stock': '5',
      'status': 'Active',
    });
    final id = branch.rows(ClinicShop.products).single['id']!;
    ClinicShop.placeOrder(
      branch,
      ownerId: 'other',
      name: 'Other owner',
      phone: '01012345678',
      cart: {id: 1},
      method: 'Pickup',
    );
    await data.save();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => ClinicShopPage(
            branchId: 'clinic',
            session: OwnerSession(
              id: 'owner',
              name: 'Demo owner',
              phone: '01012345678',
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Pet brush'), findsOneWidget);
    final add = find.text('Add to cart (0)');
    await tester.scrollUntilVisible(
      add,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    final cart = find.text('Cart (1)');
    await tester.scrollUntilVisible(
      cart,
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(cart);
    await tester.pumpAndSettle();
    final place = find.text('Place cash order');
    await tester.scrollUntilVisible(
      place,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(place);
    await tester.pumpAndSettle();
    expect(find.text('My clinic orders'), findsOneWidget);
    expect(find.text('Pending · EGP 100'), findsOneWidget);
    expect(
      (await ClinicData.load()).branches['clinic']!.rows(ClinicShop.orders),
      hasLength(2),
    );
    expect(tester.takeException(), isNull);
  });
}
