import 'package:flutter_test/flutter_test.dart';
import 'package:petcare/features/owner/owner_rules.dart';

void main() {
  test('Delivery depends on store and supported area', () {
    expect(OwnerPreviewRules.deliveryFee('Paw Mart', 'Nasr City, Cairo'), 40);
    expect(OwnerPreviewRules.deliveryFee('Pet Zone', 'Nasr City, Cairo'), 50);
    expect(OwnerPreviewRules.deliveryFee('Paw Mart', 'Giza'), 65);
    expect(OwnerPreviewRules.deliveryFee('Pet Zone', 'الجيزة'), 55);
  });
  test('Missing, unsupported and ambiguous delivery areas are rejected', () {
    expect(OwnerPreviewRules.deliveryFee('Paw Mart', ''), isNull);
    expect(OwnerPreviewRules.deliveryFee('Paw Mart', 'Ismailia'), isNull);
    expect(OwnerPreviewRules.deliveryFee('Paw Mart', 'Cairo Giza'), isNull);
    expect(OwnerPreviewRules.deliveryFee('Unknown store', 'Cairo'), isNull);
  });
  test('Preview inventory caps are deterministic', () {
    expect(OwnerPreviewRules.stockForCategory('Food'), 12);
    expect(OwnerPreviewRules.stockForCategory('Toys'), 8);
  });
  test('Unapproved, adopted and closed listings cannot appear publicly', () {
    expect(OwnerPreviewRules.publicListing('Available'), isTrue);
    for (final state in [
      'Pending review',
      'Adopted',
      'Rejected',
      'Resolved',
      'Requested',
    ]) {
      expect(OwnerPreviewRules.publicListing(state), isFalse);
    }
  });
}
