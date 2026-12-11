import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/owner/owner_session.dart';

void main() {
  test('local owner session round-trips profile and pet photos', () {
    final original = OwnerSession(
      id: 'local_test_1',
      email: 'owner@example.com',
      phone: '+201000000000',
      name: 'Pet Owner',
      country: 'Egypt',
      city: 'Ismailia, Ismailia',
      profilePhoto: Uint8List.fromList([1, 2, 3, 4]),
    );
    original.pets.add(
      OwnerPet(
        name: 'Luna',
        species: 'Dog',
        breed: 'Golden Retriever',
        age: '2 years, 0 months',
        gender: 'Female',
        neutered: 'Yes',
        conditions: const ['Allergies'],
        notes: 'Friendly',
        photo: Uint8List.fromList([5, 6, 7, 8]),
      )..weight = '24 kg',
    );

    final restored = OwnerSession.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.email, original.email);
    expect(restored.phone, original.phone);
    expect(restored.name, original.name);
    expect(restored.country, original.country);
    expect(restored.city, original.city);
    expect(restored.profilePhoto!.toList(), original.profilePhoto!.toList());
    expect(restored.pets, hasLength(1));
    expect(restored.pets.single.name, 'Luna');
    expect(restored.pets.single.weight, '24 kg');
    expect(restored.pets.single.conditions, ['Allergies']);
    expect(
      restored.pets.single.photo!.toList(),
      original.pets.single.photo!.toList(),
    );
  });
}
