part of 'owner_home_screen.dart';

int _localSequence = 0;
String _newLocalId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_localSequence++}';
int _demoStock(_Product p) => OwnerPreviewRules.stockForCategory(p.category);
int? _deliveryFee6(String store, String address) =>
    OwnerPreviewRules.deliveryFee(store, address);
bool _publicListing6(_Listing a) => OwnerPreviewRules.publicListing(a.status);

void _refreshWeight6(_OwnerDemo d, OwnerPet pet) {
  final entries = d.weights[pet];
  if (entries == null || entries.isEmpty) {
    pet.weight = '';
    return;
  }
  entries.sort((a, b) => a.date.compareTo(b.date));
  pet.weight = '${entries.last.kg} kg';
}

void _removeMedicalLinks6(_OwnerDemo d, OwnerPet pet, String id) {
  d.care(pet, true).removeWhere((r) => r.sourceRecordId == id);
  final entries = d.weights[pet];
  if (entries != null && entries.any((w) => w.sourceRecordId == id)) {
    entries.removeWhere((w) => w.sourceRecordId == id);
    _refreshWeight6(d, pet);
  }
}

void _syncMedical6(_OwnerDemo d, OwnerPet pet, _Care record) {
  final old = d
      .care(pet, true)
      .where((r) => r.sourceRecordId == record.id)
      .toList();
  _removeMedicalLinks6(d, pet, record.id);
  if (record.type == 'Vaccinations' &&
      record.remindNext &&
      record.nextDose != null) {
    final reminder = _Care(
      record.title,
      'Vaccinations',
      record.nextDose!,
      'Next vaccination',
    )..sourceRecordId = record.id;
    if (old.isNotEmpty && DateUtils.isSameDay(old.first.date, reminder.date)) {
      reminder.id = old.first.id;
      reminder.done = old.first.done;
      reminder.taken.addAll(old.first.taken);
    }
    d.care(pet, true).add(reminder);
  }
  if (record.type == 'Visits' && record.visitWeight != null) {
    d.weights
        .putIfAbsent(pet, () => [])
        .add(
          _WeightEntry(
            record.date,
            record.visitWeight!,
            sourceRecordId: record.id,
          ),
        );
    _refreshWeight6(d, pet);
  }
}

bool _upcoming6(_Booking b) =>
    ['Pending', 'Approved'].contains(b.status) &&
    !DateUtils.dateOnly(b.date).isBefore(DateUtils.dateOnly(DateTime.now()));

class _Notice6 {
  _Notice6(this.text, {this.target, String? id, DateTime? date})
    : id = id ?? _newLocalId(),
      date = date ?? DateTime.now();
  final String id, text;
  final String? target;
  final DateTime date;
  String get category {
    final v = text.toLowerCase();
    if (v.contains('appointment') ||
        v.contains('booking') ||
        v.contains('visit')) {
      return 'Bookings';
    }
    if (v.contains('order')) return 'Orders';
    if (v.contains('adoption') || v.contains('handover')) return 'Adoption';
    if (v.contains('sighting') ||
        v.contains('lost') ||
        v.contains('found') ||
        v.contains('claim')) {
      return 'Lost & found';
    }
    return 'Health';
  }
}

void _openNotice6(_OwnerFlows f, _Notice6 n) {
  if (n.category == 'Bookings') {
    for (final b in f.d.bookings) {
      if (b.id == n.target) {
        f.booking(b);
        return;
      }
    }
    f.bookings();
    return;
  }
  if (n.category == 'Orders') {
    for (final o in f.d.orders) {
      if (o.id.toString() == n.target) {
        f.order(o);
        return;
      }
    }
    f.orders();
    return;
  }
  if (n.category == 'Adoption') {
    f.listings(true);
    return;
  }
  if (n.category == 'Lost & found') {
    f.listings(false);
    return;
  }
  f.calendar();
}

const _governorates6 = [
  'Alexandria',
  'Aswan',
  'Asyut',
  'Beheira',
  'Beni Suef',
  'Cairo',
  'Dakahlia',
  'Damietta',
  'Faiyum',
  'Gharbia',
  'Giza',
  'Ismailia',
  'Kafr El Sheikh',
  'Luxor',
  'Matrouh',
  'Minya',
  'Monufia',
  'New Valley',
  'North Sinai',
  'Port Said',
  'Qalyubia',
  'Qena',
  'Red Sea',
  'Sharqia',
  'Sohag',
  'South Sinai',
  'Suez',
];

class _LocationForm6 extends StatefulWidget {
  const _LocationForm6({required this.session});
  final OwnerSession session;
  @override
  State<_LocationForm6> createState() => _LocationForm6State();
}

class _LocationForm6State extends State<_LocationForm6> {
  late final name = TextEditingController(text: widget.session.name);
  late final city = TextEditingController(
    text: widget.session.city.split(',').first.trim(),
  );
  late String? governorate =
      _governorates6.contains(widget.session.city.split(',').last.trim())
      ? widget.session.city.split(',').last.trim()
      : null;
  String error = '';
  @override
  void dispose() {
    name.dispose();
    city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const _Section('Personal information'),
          _gap(),
          _field('Full name', name),
          const Text('Country: Egypt'),
          _gap(),
          const Text('Governorate'),
          _chips(
            _governorates6,
            governorate ?? '',
            (v) => setState(() => governorate = v),
          ),
          _gap(),
          _field('City / district', city),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: _rust)),
          _primary('Save changes', () {
            if (name.text.trim().isEmpty ||
                governorate == null ||
                city.text.trim().isEmpty) {
              setState(() => error = 'Enter a name, governorate and city.');
              return;
            }
            Navigator.pop(context, [
              name.text.trim(),
              [
                city.text.trim(),
                if (city.text.trim() != governorate) governorate!,
              ].join(', '),
            ]);
          }),
        ],
      ),
    ),
  );
}
