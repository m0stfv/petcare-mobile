import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/clinic_manager/clinic_data.dart';
import 'package:petcare/features/clinic_manager/clinic_operations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ClinicBranch branch;
  late String id;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    branch = ClinicBranch(
      profile: {
        'branchName': 'Test clinic',
        'shopDelivery': 'yes',
        'shopFee': '30',
      },
    );
    ClinicShop.saveProduct(branch, {
      'name': 'Pet brush',
      'category': 'Care',
      'price': '100',
      'stock': '5',
      'status': 'Active',
    });
    id = branch.rows(ClinicShop.products).single['id']!;
  });
  ClinicRow order({
    int quantity = 2,
    String method = 'Pickup',
    String address = '',
  }) => ClinicShop.placeOrder(
    branch,
    ownerId: 'owner-1',
    name: 'Demo owner',
    phone: '01012345678',
    cart: {id: quantity},
    method: method,
    address: address,
  );
  test('Pickup reserves stock and preserves price snapshots', () {
    final row = order();
    expect(row['total'], '200');
    expect(branch.find(ClinicShop.products, id)['stock'], '3');
    branch.find(ClinicShop.products, id)['price'] = '150';
    expect(ClinicShop.orderLines(branch, row['id']!).single['price'], '100');
  });
  test('Delivery adds fee and requires address', () {
    expect(() => order(method: 'Delivery'), throwsStateError);
    expect(
      order(method: 'Delivery', address: 'Badr City, street 1')['total'],
      '230',
    );
  });
  test('Out of stock and hidden products cannot be ordered', () {
    expect(() => order(quantity: 6), throwsStateError);
    branch.find(ClinicShop.products, id)['status'] = 'Hidden';
    expect(order, throwsStateError);
    expect(branch.rows(ClinicShop.orders), isEmpty);
    expect(branch.find(ClinicShop.products, id)['stock'], '5');
  });
  test('Cancellation restores stock once and enforces owner identity', () {
    final row = order();
    expect(
      () => ClinicShop.transition(
        branch,
        row['id']!,
        'Cancelled',
        manager: false,
        ownerId: 'other',
      ),
      throwsStateError,
    );
    ClinicShop.transition(
      branch,
      row['id']!,
      'Cancelled',
      manager: false,
      ownerId: 'owner-1',
    );
    expect(branch.find(ClinicShop.products, id)['stock'], '5');
    expect(
      () =>
          ClinicShop.transition(branch, row['id']!, 'Cancelled', manager: true),
      throwsStateError,
    );
    expect(branch.find(ClinicShop.products, id)['stock'], '5');
  });
  test('Manager fulfills pickup and records cash only at completion', () {
    final row = order();
    final orderId = row['id']!;
    expect(
      () => ClinicShop.transition(branch, orderId, 'Completed', manager: true),
      throwsStateError,
    );
    ClinicShop.transition(branch, orderId, 'Confirmed', manager: true);
    expect(row['payment'], 'Unpaid');
    ClinicShop.transition(branch, orderId, 'Ready for pickup', manager: true);
    ClinicShop.transition(branch, orderId, 'Completed', manager: true);
    expect(row['payment'], 'Cash collected');
    expect(branch.find(ClinicShop.products, id)['stock'], '3');
  });
  test(
    'Shop data survives reload without changing clinical inventory',
    () async {
      final data = ClinicData();
      data.branches['clinic'] = branch;
      branch.add('inventory', {'name': 'Clinical supply', 'quantity': '8'});
      order();
      await data.save();
      final restored = (await ClinicData.load()).branches['clinic']!;
      expect(restored.rows(ClinicShop.orders).single['ownerId'], 'owner-1');
      expect(restored.find(ClinicShop.products, id)['stock'], '3');
      expect(restored.rows('inventory').single['quantity'], '8');
    },
  );
}
