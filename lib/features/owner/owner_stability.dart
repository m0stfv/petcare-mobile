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
    if (target?.startsWith('adoption:') ?? false) return 'Adoption';
    if (target?.startsWith('lost:') ?? false) return 'Lost & found';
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
        if (n.text == 'Demo visit report available') {
          for (final report in f.d.records[b.pet] ?? <_Care>[]) {
            if (report.isVisitReport && report.reportBookingId == b.id) {
              f.visitReport(b.pet, report);
              return;
            }
          }
        }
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
    for (final listing in f.d.adoption) {
      if (listing.noticeTarget == n.target) {
        f.listing(listing);
        return;
      }
    }
    f.listings(true);
    return;
  }
  if (n.category == 'Lost & found') {
    for (final listing in f.d.lost) {
      if (listing.noticeTarget == n.target) {
        f.listing(listing);
        return;
      }
    }
    f.listings(false);
    return;
  }
  for (final entry in f.d.records.entries) {
    if (entry.value.any((record) => 'care:${record.id}' == n.target)) {
      final record = entry.value.firstWhere(
        (record) => 'care:${record.id}' == n.target,
      );
      f.records(entry.key, initial: record.type);
      return;
    }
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

Widget _ownerAvatar6(OwnerSession session, double diameter) => CircleAvatar(
  radius: diameter / 2,
  backgroundColor: _peach,
  backgroundImage: session.profilePhoto == null
      ? null
      : MemoryImage(session.profilePhoto!),
  child: session.profilePhoto == null
      ? Icon(Icons.person_outline_rounded, color: _rust, size: diameter * .52)
      : null,
);

Widget _profileRoundAction6(OwnerSession session, VoidCallback onTap) =>
    Material(
      color: _peach,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: 'Profile',
        onPressed: onTap,
        constraints: const BoxConstraints(minHeight: 42, minWidth: 42),
        icon: CircleAvatar(
          radius: 15,
          backgroundColor: Colors.white,
          backgroundImage: session.profilePhoto == null
              ? null
              : MemoryImage(session.profilePhoto!),
          child: session.profilePhoto == null
              ? const Icon(Icons.person_outline_rounded, color: _rust, size: 19)
              : null,
        ),
      ),
    );

class _PersonalInformationForm6 extends StatefulWidget {
  const _PersonalInformationForm6({required this.owner});
  final _OwnerHomeScreenState owner;

  @override
  State<_PersonalInformationForm6> createState() =>
      _PersonalInformationForm6State();
}

class _PersonalInformationForm6State extends State<_PersonalInformationForm6> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  String? _governorate;
  Uint8List? _photo;
  bool _pickingPhoto = false;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final session = widget.owner.session;
    _name = TextEditingController(text: session.name);
    _email = TextEditingController(text: session.email);
    _phone = TextEditingController(text: session.phone);
    final locationParts = session.city
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    _city = TextEditingController(
      text: locationParts.isEmpty ? '' : locationParts.first,
    );
    final lastPart = locationParts.isEmpty ? '' : locationParts.last;
    _governorate = _governorates6.contains(lastPart) ? lastPart : null;
    _photo = session.profilePhoto;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    if (_pickingPhoto) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: _rust),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: _rust),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, 'camera'),
            ),
            if (_photo != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: _rust),
                title: const Text('Remove photo'),
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'remove') {
      setState(() => _photo = null);
      return;
    }

    setState(() => _pickingPhoto = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: action == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 82,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        throw StateError('Profile photo is too large');
      }
      if (mounted) setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this photo. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _save() async {
    final email = OwnerLocalAccountStore.normalizeEmail(_email.text);
    if (_name.text.trim().isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        _governorate == null ||
        _city.text.trim().isEmpty) {
      setState(() {
        _error =
            'Enter your name, a valid email, governorate and city / district.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = '';
    });
    final session = widget.owner.session;
    final candidate = OwnerSession.fromJson(session.toJson())
      ..name = _name.text.trim()
      ..email = email
      ..phone = _phone.text.trim()
      ..country = 'Egypt'
      ..city = [
        _city.text.trim(),
        if (_city.text.trim() != _governorate) _governorate!,
      ].join(', ')
      ..profilePhoto = _photo;

    try {
      await OwnerLocalAccountStore.saveSession(candidate);
      session
        ..name = candidate.name
        ..email = candidate.email
        ..phone = candidate.phone
        ..country = candidate.country
        ..city = candidate.city
        ..profilePhoto = candidate.profilePhoto;
      await widget.owner._workspace.schedule();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save changes. Check storage or use an email not already linked to another local profile.';
        });
      }
    }
  }

  Widget _photoEditor() => Center(
    child: Column(
      children: [
        InkWell(
          onTap: _pickingPhoto ? null : _changePhoto,
          borderRadius: BorderRadius.circular(70),
          child: Stack(
            children: [
              CircleAvatar(
                radius: 54,
                backgroundColor: _peach,
                backgroundImage: _photo == null ? null : MemoryImage(_photo!),
                child: _photo == null
                    ? const Icon(
                        Icons.person_outline_rounded,
                        color: _rust,
                        size: 54,
                      )
                    : null,
              ),
              Positioned(
                right: 0,
                bottom: 2,
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: _rust,
                  child: _pickingPhoto
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.camera_alt_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _pickingPhoto ? null : _changePhoto,
          child: const Text(
            'Change profile photo',
            style: TextStyle(color: _rust, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => _column([
    _box(
      color: Colors.white,
      child: _column([
        _photoEditor(),
        const Center(
          child: Text(
            'Your PetCare profile',
            style: TextStyle(
              color: _ink,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Center(
          child: Text(
            'Keep your contact details up to date.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 13),
          ),
        ),
      ]),
    ),
    _gap(),
    const _Section('Personal details'),
    _gap(),
    _field('Full name', _name),
    _field('Email address', _email),
    _field('Phone number (optional)', _phone),
    _gap(),
    const _Section('Location'),
    _gap(),
    _box(
      child: _column([
        const Text(
          'Country',
          style: TextStyle(color: _muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 7),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          decoration: BoxDecoration(
            color: _soft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _line),
          ),
          child: const Row(
            children: [
              Icon(Icons.location_on_outlined, color: _rust, size: 19),
              SizedBox(width: 8),
              Text(
                'Egypt',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        _gap(),
        const Text(
          'Governorate',
          style: TextStyle(color: _muted, fontWeight: FontWeight.w600),
        ),
        _gap(),
        _chips(
          _governorates6,
          _governorate ?? '',
          (value) => setState(() => _governorate = value),
        ),
        _gap(),
        _field('City / district', _city),
      ]),
    ),
    if (_error.isNotEmpty) ...[
      _gap(),
      Text(_error, style: const TextStyle(color: _rust)),
    ],
    _gap(),
    _primary(
      _saving ? 'Saving...' : 'Save changes',
      _saving ? () {} : _save,
      key: const Key('personal_information_save'),
    ),
    const SizedBox(height: 8),
    const Center(
      child: Text(
        'Saved locally on this device only.',
        style: TextStyle(color: _muted, fontSize: 12),
      ),
    ),
  ]);
}
