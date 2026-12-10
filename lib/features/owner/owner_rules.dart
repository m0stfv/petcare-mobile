/// Deterministic rules for the offline marketplace preview. Not real store tariffs.
class OwnerPreviewRules {
  static int stockForCategory(String category) => category == 'Food' ? 12 : 8;
  static int? deliveryFee(String store, String address) {
    if (store != 'Paw Mart' && store != 'Pet Zone') return null;
    final text = address.toLowerCase();
    final cairo =
        RegExp(r'\bcairo\b').hasMatch(text) || text.contains('القاهرة');
    final giza = RegExp(r'\bgiza\b').hasMatch(text) || text.contains('الجيزة');
    if (cairo == giza) return null;
    return cairo
        ? (store == 'Paw Mart' ? 40 : 50)
        : (store == 'Paw Mart' ? 65 : 55);
  }

  static bool publicListing(String status) => status == 'Available';
}
