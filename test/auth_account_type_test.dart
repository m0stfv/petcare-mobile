import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/core/router/app_routes.dart';
import 'package:petcare/features/auth/account_destination.dart';
import 'package:petcare/features/owner/owner_session.dart';

void main() {
  test('Professional selection survives local serialization', () {
    final session = OwnerSession(requestedAccountType: 'CLINIC_MANAGER');
    final restored = OwnerSession.fromJson(session.toJson());
    expect(restored.requestedAccountType, 'CLINIC_MANAGER');
    expect(accountDestination(restored), AppRoutes.professionalSetup);
  });
  test('Multiple types survive serialization and switching', () {
    final session = OwnerSession(requestedAccountType: 'CLINIC_MANAGER')
      ..requestedAccountTypes.addAll(['PET_OWNER', 'CLINIC_MANAGER']);
    session.pets.add(OwnerPet(name: 'Luna', species: 'Cat', breed: '', age: '', gender: 'Female', neutered: 'Not sure', conditions: const [], notes: ''));
    final restored = OwnerSession.fromJson(session.toJson());
    expect(restored.pets.single.name, 'Luna');
    expect(restored.requestedAccountTypes, containsAll(['PET_OWNER', 'CLINIC_MANAGER']));
    expect(restored.requestedAccountType, 'CLINIC_MANAGER');
    expect(accountDestination(restored), AppRoutes.professionalSetup);
    restored.requestedAccountType = 'PET_OWNER';
    expect(accountDestination(restored), AppRoutes.profileSetup);
    expect(restored.requestedAccountTypes, hasLength(2));
  });
  test('Legacy single role is preserved', () {
    final session = OwnerSession.fromJson({'requestedAccountType': 'PET_OWNER'});
    expect(session.requestedAccountTypes, ['PET_OWNER']);
  });
  test('Owner selection goes to normal profile setup', () {
    final session = OwnerSession(requestedAccountType: 'PET_OWNER');
    expect(accountDestination(session), AppRoutes.profileSetup);
    session.name = 'Demo'; session.city = 'Cairo'; session.country = 'Egypt';
    expect(accountDestination(session), AppRoutes.dashboard);
  });
}
