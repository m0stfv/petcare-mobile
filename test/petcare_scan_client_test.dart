import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/owner/petcare_scan_client.dart' as pc;

void main() {
  test('V6 supports dogs', () {
    expect(pc.supportsPet('Dog'), isTrue);
    expect(pc.supportsPet(' dog '), isTrue);
  });

  test('V6 supports cats', () {
    expect(pc.supportsPet('Cat'), isTrue);
    expect(pc.supportsPet(' CAT '), isTrue);
  });

  test('Reject unsupported species', () {
    expect(pc.supportsPet('Bird'), isFalse);
    expect(pc.supportsPet('Rabbit'), isFalse);
    expect(pc.supportsPet(''), isFalse);
  });

  test('Reject empty dog image', () async {
    await expectLater(
      pc.scanPet(Uint8List(0), 'Dog'),
      throwsA(isA<pc.ScanProblem>()),
    );
  });

  test('Reject empty cat image', () async {
    await expectLater(
      pc.scanPet(Uint8List(0), 'Cat'),
      throwsA(isA<pc.ScanProblem>()),
    );
  });

  test('Reject invalid image', () async {
    await expectLater(
      pc.scanPet(Uint8List(20), 'Cat'),
      throwsA(isA<pc.ScanProblem>()),
    );
  });

  test('Reject oversized image', () async {
    await expectLater(
      pc.scanPet(
        Uint8List(pc.maxPhotoBytes + 1),
        'Dog',
      ),
      throwsA(isA<pc.ScanProblem>()),
    );
  });

  test('Reject unsupported species before connection', () async {
    await expectLater(
      pc.scanPet(Uint8List(20), 'Rabbit'),
      throwsA(isA<pc.ScanProblem>()),
    );
  });
}
