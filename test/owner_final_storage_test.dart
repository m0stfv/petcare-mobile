import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/owner/owner_local_account_store.dart';
import 'package:petcare/features/owner/owner_local_files.dart';
import 'package:petcare/features/owner/owner_session.dart';

void main() {
  late Directory directory;
  late File accountFile;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('petcare-final-c-');
    accountFile = File('${directory.path}/accounts.json');
    OwnerLocalAccountStore.useFileForTesting(accountFile);
  });
  tearDown(() async {
    OwnerLocalAccountStore.resetTestingOverrides();
    await directory.delete(recursive: true);
  });

  test('Workspace identity must match; anonymous legacy data is rejected', () {
    final data = {'id': 'local_a', 'email': 'a@example.com'};
    expect(
      OwnerLocalFiles.matchesAccount(data, 'local_b', 'a@example.com'),
      isFalse,
    );
    expect(
      OwnerLocalFiles.matchesAccount(data, 'local_a', 'new@example.com'),
      isTrue,
    );
    expect(
      OwnerLocalFiles.matchesAccount(
        data,
        'local_a',
        ' A@EXAMPLE.COM ',
        legacy: true,
      ),
      isTrue,
    );
    expect(
      OwnerLocalFiles.matchesAccount(
        data,
        'local_a',
        'b@example.com',
        legacy: true,
      ),
      isFalse,
    );
    expect(
      OwnerLocalFiles.matchesAccount(
        {},
        'local_a',
        'a@example.com',
        legacy: true,
      ),
      isFalse,
    );
  });

  test(
    'Photos and documents are separate files and identical bytes are reused',
    () async {
      final files = OwnerLocalFiles(Directory('${directory.path}/attachments'));
      final bytes = base64Encode([1, 2, 3]);
      final raw = <String, dynamic>{
        'profilePhoto': bytes,
        'pets': [
          {'photo': bytes, 'name': 'Koko'},
        ],
        'records': [
          [
            {
              'document': base64Encode([4, 5]),
            },
          ],
        ],
        'listings': [
          {
            'photos': [bytes],
          },
        ],
      };
      final external = await files.externalize(raw);
      expect(external['profilePhoto'], isA<Map>());
      expect(await files.directory.list().length, 2);
      expect(await files.hydrate(external), raw);
      final smaller = await files.externalize({'profilePhoto': bytes});
      await files.prune(smaller);
      expect(await files.directory.list().length, 1);
      expect(await files.hydrate(smaller), {'profilePhoto': bytes});
    },
  );

  test(
    'Missing or tampered attachment cannot silently restore empty data',
    () async {
      final files = OwnerLocalFiles(Directory('${directory.path}/attachments'));
      final external = await files.externalize({
        'photo': base64Encode([1, 2, 3]),
      });
      final file = (await files.directory.list().single) as File;
      await file.writeAsBytes([9]);
      await expectLater(files.hydrate(external), throwsFormatException);
      await file.delete();
      await expectLater(
        files.hydrate(external),
        throwsA(isA<FileSystemException>()),
      );
      await expectLater(
        files.hydrate({
          'photo': {'blobSha256': '../other'},
        }),
        throwsFormatException,
      );
    },
  );

  test(
    'Legacy inline account photo migrates without losing its contents',
    () async {
      final old = OwnerSession(
        id: 'local_old',
        email: 'old@example.com',
        profilePhoto: Uint8List.fromList([1, 2, 3]),
      );
      await accountFile.writeAsString(
        jsonEncode({
          'version': 1,
          'activeId': old.id,
          'accounts': {old.id: old.toJson()},
        }),
      );
      final restored = (await OwnerLocalAccountStore.restoreActiveSession())!;
      expect(restored.profilePhoto, orderedEquals([1, 2, 3]));
      await OwnerLocalAccountStore.saveSession(restored);
      final json = jsonDecode(await accountFile.readAsString()) as Map;
      expect(json['accounts'][old.id]['profilePhoto'], isA<Map>());
      expect(
        (await OwnerLocalAccountStore.restoreActiveSession())!.profilePhoto,
        orderedEquals([1, 2, 3]),
      );
    },
  );

  test('A local email cannot be assigned to a second profile', () async {
    final a = await OwnerLocalAccountStore.findOrCreateByEmail('a@example.com');
    final b = await OwnerLocalAccountStore.findOrCreateByEmail('b@example.com');
    await OwnerLocalAccountStore.activate(a);
    b.email = ' A@EXAMPLE.COM ';
    await expectLater(
      OwnerLocalAccountStore.saveSession(b),
      throwsFormatException,
    );
    expect(
      (await OwnerLocalAccountStore.findOrCreateByEmail('b@example.com')).id,
      b.id,
    );
    expect((await OwnerLocalAccountStore.restoreActiveSession())!.id, a.id);
  });

  test('Account key and embedded identity must agree', () async {
    final old = OwnerSession(id: 'local_other', email: 'old@example.com');
    await accountFile.writeAsString(
      jsonEncode({
        'version': 1,
        'activeId': 'local_a',
        'accounts': {'local_a': old.toJson()},
      }),
    );
    await expectLater(
      OwnerLocalAccountStore.restoreActiveSession(),
      throwsFormatException,
    );
    await expectLater(
      OwnerLocalAccountStore.findOrCreateByEmail(old.email),
      throwsFormatException,
    );
  });
}
