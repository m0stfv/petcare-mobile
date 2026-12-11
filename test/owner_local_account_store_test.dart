import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/owner/owner_local_account_store.dart';
import 'package:petcare/features/owner/owner_session.dart';

void main() {
  test(
    'disk storage restores active account, pets and photos after reopening',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'petcare-accounts-',
      );
      final file = File(
        '${directory.path}${Platform.pathSeparator}accounts.json',
      );
      addTearDown(() async {
        OwnerLocalAccountStore.resetTestingOverrides();
        await directory.delete(recursive: true);
      });
      OwnerLocalAccountStore.useFileForTesting(file);
      final first = await OwnerLocalAccountStore.findOrCreateByEmail(
        ' Owner@Example.com ',
      );
      first.name = 'Owner A';
      first.profilePhoto = Uint8List.fromList([1, 2, 3]);
      first.pets.add(
        OwnerPet(
          name: 'Luna',
          species: 'Dog',
          breed: 'Golden Retriever',
          age: '2 years',
          gender: 'Female',
          neutered: 'Yes',
          conditions: const [],
          notes: '',
          photo: Uint8List.fromList([4, 5, 6]),
        ),
      );
      await OwnerLocalAccountStore.activate(first);
      expect(await file.exists(), isTrue);
      OwnerLocalAccountStore.resetTestingOverrides();
      OwnerLocalAccountStore.useFileForTesting(file);
      final restored = await OwnerLocalAccountStore.restoreActiveSession();
      expect(restored, isNotNull);
      expect(restored!.id, first.id);
      expect(restored.email, 'owner@example.com');
      expect(restored.profilePhoto, orderedEquals([1, 2, 3]));
      expect(restored.pets.single.name, 'Luna');
      expect(restored.pets.single.photo, orderedEquals([4, 5, 6]));
      await OwnerLocalAccountStore.signOut();
      expect(await OwnerLocalAccountStore.restoreActiveSession(), isNull);
      final second = await OwnerLocalAccountStore.findOrCreateByEmail(
        'other@example.com',
      );
      expect(second.id, isNot(first.id));
      expect(second.pets, isEmpty);
      expect(second.profilePhoto, isNull);
      await OwnerLocalAccountStore.activate(second);
      final original = await OwnerLocalAccountStore.findOrCreateByEmail(
        'OWNER@example.com',
      );
      expect(original.id, first.id);
      expect(original.pets.single.name, 'Luna');
      expect(
        (await OwnerLocalAccountStore.restoreActiveSession())!.id,
        second.id,
      );
    },
  );

  test('concurrent account saves do not lose records or reactivate signed-out account', () async {
    OwnerLocalAccountStore.useMemoryStoreForTesting();
    addTearDown(OwnerLocalAccountStore.resetTestingOverrides);
    final sessions = await Future.wait([
      OwnerLocalAccountStore.findOrCreateByEmail('a@example.com'),
      OwnerLocalAccountStore.findOrCreateByEmail('b@example.com'),
    ]);
    final a = sessions[0]..name = 'A';
    final b = sessions[1]..name = 'B';
    expect(a.id, isNot(b.id));
    await Future.wait([
      OwnerLocalAccountStore.activate(a),
      OwnerLocalAccountStore.saveSession(b),
      OwnerLocalAccountStore.signOut(),
      OwnerLocalAccountStore.saveSession(a),
    ]);
    expect(await OwnerLocalAccountStore.restoreActiveSession(), isNull);
    expect(
      (await OwnerLocalAccountStore.findOrCreateByEmail(a.email)).name,
      'A',
    );
    expect(
      (await OwnerLocalAccountStore.findOrCreateByEmail(b.email)).name,
      'B',
    );
  });
}
