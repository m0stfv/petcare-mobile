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

  /// Calendar-day comparison: a treatment starting today is active today,
  /// even if its stored timestamp is later than the current clock time.
  static DateTime careDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String careDayKey(DateTime value) =>
      careDay(value).toIso8601String().substring(0, 10);

  static bool medicationScheduledOn(
    DateTime day,
    DateTime start,
    DateTime? end, {
    bool completed = false,
  }) {
    final target = careDay(day);
    return !completed &&
        !target.isBefore(careDay(start)) &&
        (end == null || !target.isAfter(careDay(end)));
  }

  // Limited synthetic delivery coverage, not real seller service areas.
  static const Map<String, List<String>> deliveryAreas = {
    'Cairo': ['Nasr City', 'Heliopolis', 'New Cairo', 'Maadi', 'Badr'],
    'Giza': ['Dokki', 'Mohandessin', 'Haram', '6th of October', 'Sheikh Zayed'],
  };

  static String? structuredAddress(
    String? governorate,
    String? area,
    String details,
  ) {
    if (!(deliveryAreas[governorate]?.contains(area) ?? false) ||
        details.trim().isEmpty) {
      return null;
    }
    return '${details.trim()}, $area, $governorate';
  }

  static bool publicListing(String status) => status == 'Available';
}
