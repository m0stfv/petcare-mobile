part of 'owner_home_screen.dart';

int _localSequence = 0;
String _newLocalId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_localSequence++}';
int _demoStock(_Product p) {
  for (final option in p.catalogProduct.options) {
    if (option.label == p.optionLabel) return option.stock;
  }
  return OwnerPreviewRules.stockForCategory(p.category);
}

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
      await PetCareAuth.saveProfile(candidate);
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

  Future<void> _chooseGovernorate() async {
    String query = '';
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Select governorate'),
          content: SizedBox(
            width: 320,
            height: 330,
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search governorates',
                  ),
                  onChanged: (value) =>
                      update(() => query = value.toLowerCase().trim()),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    children: [
                      for (final name in _governorates6.where(
                        (name) => name.toLowerCase().contains(query),
                      ))
                        ListTile(
                          title: Text(name),
                          trailing: name == _governorate
                              ? const Icon(Icons.check, color: _rust)
                              : null,
                          onTap: () => Navigator.pop(dialogContext, name),
                        ),
                      if (!_governorates6.any(
                        (name) => name.toLowerCase().contains(query),
                      ))
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('No matching governorates'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    if (mounted && result != null) setState(() => _governorate = result);
  }

  Widget _profileField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType? keyboard,
    bool readOnly = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _muted),
        fillColor: Colors.white,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            _box(
              color: _peach,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: Colors.white,
                    backgroundImage: _photo == null
                        ? null
                        : MemoryImage(_photo!),
                    child: _photo == null
                        ? const Icon(
                            Icons.person_outline_rounded,
                            color: _rust,
                            size: 36,
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _column([
                      Text(
                        widget.owner.session.name.isEmpty
                            ? 'Your PetCare profile'
                            : widget.owner.session.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      const Text(
                        'Pet Owner',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _pickingPhoto ? null : _changePhoto,
                          icon: const Icon(Icons.camera_alt_outlined, size: 20),
                          label: Text(
                            _pickingPhoto
                                ? 'Loading...'
                                : 'Change profile photo',
                          ),
                        ),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
            _gap(),
            const _Section('Personal details'),
            _gap(),
            _profileField('Full name', _name, Icons.person_outline),
            _profileField(
              'Email address',
              _email,
              Icons.mail_outline,
              keyboard: TextInputType.emailAddress,
              readOnly: widget.owner.session.id.startsWith('firebase_'),
            ),
            _profileField(
              'Phone number (optional)',
              _phone,
              Icons.phone_outlined,
              keyboard: TextInputType.phone,
            ),
            _gap(),
            const _Section('Location'),
            _gap(),
            _box(
              child: _column([
                const Text(
                  'Country',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(Icons.location_on_outlined, color: _rust),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Egypt',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Icon(Icons.lock_outline, color: _muted, size: 18),
                  ],
                ),
                const Divider(color: _line, height: 28),
                const Text(
                  'Governorate',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 6),
                OutlinedButton(
                  onPressed: _chooseGovernorate,
                  child: Row(
                    children: [
                      const Icon(Icons.map_outlined, color: _rust),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _governorate ?? 'Select governorate',
                          style: const TextStyle(color: _ink),
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down, color: _muted),
                    ],
                  ),
                ),
                _gap(),
                _profileField(
                  'City / district',
                  _city,
                  Icons.location_city_outlined,
                ),
              ]),
            ),
          ],
        ),
      ),
      Material(
        color: Colors.white,
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: _column([
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error, style: const TextStyle(color: _rust)),
              ),
            FilledButton(
              key: const Key('personal_information_save'),
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save changes'),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text(
                'Saved locally on this device only.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ),
          ]),
        ),
      ),
    ],
  );
}
