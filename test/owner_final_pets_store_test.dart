import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/owner/owner_session.dart';
import 'package:petcare/features/owner/owner_rules.dart';
import 'package:material_ui/material_ui.dart';

import 'owner_frontend_test.dart' show samplePet;
import 'owner_home_test.dart' show launchOwner, tapVisible;

void main() {
  testWidgets('Archive and restore pet through My pets', (tester) async {
    final session = OwnerSession()..pets.add(samplePet('Koko'));
    await launchOwner(tester, session);
    await tapVisible(tester, find.byKey(const Key('owner_tab_2')));
    await tapVisible(tester, find.byTooltip('Edit Koko'));
    await tapVisible(tester, find.text('Archive pet'));
    await tapVisible(tester, find.text('Confirm'));
    expect(session.pets, isEmpty);
    expect(session.archivedPets.single.name, 'Koko');
    await tapVisible(tester, find.text('Archived pets'));
    await tapVisible(tester, find.text('Restore pet'));
    expect(session.pets.single.name, 'Koko');
    expect(session.archivedPets, isEmpty);
    expect(tester.takeException(), isNull);
  });
  test(
    'Archived pets survive account serialization without active ownership',
    () {
      final p = samplePet('Koko');
      final s = OwnerSession()..pets.add(p);
      expect(s.archivePet(p), isTrue);
      expect(s.archivePet(p), isFalse);
      final restored = OwnerSession.fromJson(s.toJson());
      expect(restored.pets, isEmpty);
      expect(restored.archivedPets.single.name, 'Koko');
      final archived = restored.archivedPets.single;
      expect(restored.restorePet(archived), isTrue);
      expect(restored.restorePet(archived), isFalse);
      expect(restored.pets.single, same(archived));
      expect(restored.archivedPets, isEmpty);
    },
  );
  test('Legacy session without archive list remains readable', () {
    final s = OwnerSession()..pets.add(samplePet('Koko'));
    final json = s.toJson()..remove('archivedPets');
    final restored = OwnerSession.fromJson(json);
    expect(restored.pets.single.name, 'Koko');
    expect(restored.archivedPets, isEmpty);
  });
  test('Structured delivery requires a matching area and nonempty street', () {
    expect(
      OwnerPreviewRules.structuredAddress('Cairo', 'Badr', 'Street 1'),
      'Street 1, Badr, Cairo',
    );
    expect(
      OwnerPreviewRules.structuredAddress('Giza', 'Badr', 'Street 1'),
      isNull,
    );
    expect(OwnerPreviewRules.structuredAddress('Cairo', 'Badr', ' '), isNull);
    expect(OwnerPreviewRules.structuredAddress(null, null, 'Street 1'), isNull);
  });
}
