part of 'owner_home_screen.dart';

// Phase 4: owner-only presentation and local interaction improvements.
Widget _serviceTile(
  String title,
  String subtitle,
  String photo,
  IconData icon,
  VoidCallback tap, {
  bool large = false,
}) => Material(
  color: _peach,
  borderRadius: BorderRadius.circular(18),
  child: InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: tap,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: _column([
        _demoPhoto(photo, icon, height: large ? 135 : 90),
        const SizedBox(height: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: large ? 23 : 17,
            fontWeight: FontWeight.w700,
            color: _ink,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13)),
        const SizedBox(height: 8),
        const Align(
          alignment: Alignment.centerRight,
          child: Icon(Icons.arrow_forward, color: _rust),
        ),
      ]),
    ),
  ),
);
Widget _petCard4(_OwnerHomeScreenState owner, OwnerPet p) => _box(
  child: _column([
    Row(
      children: [
        InkWell(
          onTap: () => _changePetPhoto4(owner._flows, p, owner.context),
          child: _petPhoto(p, 88),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: () => owner._passport(p),
            child: _column([
              Text(
                p.name,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              Text(p.breed, style: const TextStyle(color: _muted)),
              Text(
                '${p.age} · ${p.gender}',
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
            ]),
          ),
        ),
        IconButton(
          tooltip: 'Edit ${p.name}',
          onPressed: () => owner._flows.editPet(p),
          icon: const Icon(Icons.more_vert),
        ),
      ],
    ),
    if (p.photo == null)
      const Padding(
        padding: EdgeInsets.only(top: 6),
        child: Text(
          'Tap pet photo to add a picture',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      ),
    _gap(),
    _detail4(
      Icons.monitor_weight_outlined,
      'Weight',
      p.weight.isEmpty ? 'Not recorded' : p.weight,
    ),
    const Divider(color: _line),
    Row(
      children: [
        _quick(
          'Health records',
          Icons.description_outlined,
          () => owner._flows.records(p),
        ),
        _quick(
          'Reminders',
          Icons.calendar_today_outlined,
          () => owner._flows.records(p, reminder: true),
        ),
        _quick(
          'AI Scan',
          Icons.center_focus_strong,
          () => owner._open(
            'AI Scan',
            _ScanPreview(
              pets: owner.session.pets,
              onFindVet: owner._clinics,
              data: owner._demo,
              initial: p,
            ),
          ),
        ),
      ],
    ),
    _gap(),
    OutlinedButton(
      onPressed: () => owner._passport(p),
      child: const Text('View pet profile'),
    ),
  ]),
);
Future<void> _changePetPhoto4(
  _OwnerFlows f,
  OwnerPet p,
  BuildContext context,
) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Camera'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) {
    return;
  }
  try {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) {
      return;
    }
    final bytes = await picked.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      throw StateError('Image too large');
    }
    if (context.mounted) {
      f.d.change(() => p.photo = bytes);
      f.notice(context, 'Pet photo updated for this session');
    }
  } catch (_) {
    if (context.mounted) {
      f.notice(context, 'Could not open photo. Try another image.');
    }
  }
}

Widget _petId4(OwnerPet p) => _box(
  color: _peach,
  child: _column([
    const _Section('Digital Pet ID'),
    const Text(
      'Local profile · Not an official identity document',
      style: TextStyle(color: _muted, fontSize: 12),
    ),
    _gap(),
    _detail4(Icons.pets, 'Species', p.species),
    _detail4(Icons.info_outline, 'Gender', p.gender),
    _detail4(
      Icons.monitor_weight_outlined,
      'Weight',
      p.weight.isEmpty ? 'Not recorded' : p.weight,
    ),
    _detail4(Icons.medical_services_outlined, 'Neutered / spayed', p.neutered),
  ]),
);
Widget _detail4(IconData icon, String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 6),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: _rust, size: 20),
      const SizedBox(width: 8),
      Expanded(
        child: Text(label, style: const TextStyle(color: _muted, fontSize: 13)),
      ),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(color: _ink, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  ),
);
Widget _choice4(
  String title,
  String sub,
  bool selected,
  VoidCallback tap, {
  Widget? leading,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Material(
    color: selected ? _peach : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: BorderSide(color: selected ? _rust : _line),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (leading != null) ...[leading, const SizedBox(width: 10)],
            Expanded(
              child: _column([
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                Text(sub, style: const TextStyle(color: _muted, fontSize: 12)),
              ]),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: _rust,
            ),
          ],
        ),
      ),
    ),
  ),
);
Widget _dateField4(
  String label,
  String value,
  VoidCallback tap, {
  VoidCallback? clear,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: _box(
    color: _soft,
    child: Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: tap,
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, color: _rust),
                const SizedBox(width: 10),
                Expanded(
                  child: _column([
                    Text(
                      label,
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: _muted),
              ],
            ),
          ),
        ),
        if (clear != null)
          IconButton(
            tooltip: 'Clear date',
            onPressed: clear,
            icon: const Icon(Icons.close),
          ),
      ],
    ),
  ),
);

const _services4 = ['General checkup', 'Vaccination', 'Dental care'];
int _fee4(String service) => switch (service) {
  'Vaccination' => 350,
  'Dental care' => 400,
  _ => 250,
};
List<String> _doctors4(_Clinic c) => [
  c.doctor,
  switch (c.name) {
    'Happy Paws Veterinary' => 'Dr. Youssef Ali',
    'Vet Care Center' => 'Dr. Mariam Adel',
    _ => 'Dr. Salma Hassan',
  },
];
const _times4 = [
  '09:00 AM',
  '10:30 AM',
  '11:30 AM',
  '01:00 PM',
  '02:30 PM',
  '04:00 PM',
];
const _hours4 = [9, 10, 11, 13, 14, 16];
const _minutes4 = [0, 30, 30, 0, 30, 0];
List<String> _slots4(
  _OwnerFlows f,
  _Clinic c,
  String doctor,
  DateTime date, {
  _Booking? except,
}) {
  if (doctor == 'Any available doctor') {
    final union = <String>{
      for (final name in _doctors4(c))
        ..._slots4(f, c, name, date, except: except),
    };
    return _times4.where(union.contains).toList();
  }
  final index = _doctors4(c).indexOf(doctor);
  if (index < 0) {
    return [];
  }
  return [
    for (var i = 0; i < _times4.length; i++)
      if ((i + date.day + index) % 4 != 0 &&
          DateTime(
            date.year,
            date.month,
            date.day,
            _hours4[i],
            _minutes4[i],
          ).isAfter(DateTime.now()) &&
          !f.d.bookings.any(
            (b) =>
                b != except &&
                b.clinic == c &&
                (b.doctor.isEmpty ? c.doctor : b.doctor) == doctor &&
                DateUtils.isSameDay(b.date, date) &&
                b.time == _times4[i] &&
                (b.status == 'Pending' || b.status == 'Approved'),
          ))
        _times4[i],
  ];
}

Widget _bookingSummary4(
  _Clinic c,
  OwnerPet p,
  String service,
  String doctor,
  DateTime date,
  String time,
  String note,
) => _box(
  child: _column([
    const _Section('Appointment summary'),
    _gap(),
    _detail4(Icons.medical_services_outlined, 'Clinic', c.name),
    _detail4(Icons.pets, 'Patient', p.name),
    _detail4(Icons.person_outline, 'Doctor', doctor),
    _detail4(Icons.medical_services_outlined, 'Service', service),
    _detail4(Icons.calendar_today_outlined, 'Date', _day(date)),
    _detail4(Icons.access_time, 'Time', time),
    const Divider(color: _line),
    _detail4(Icons.payments_outlined, 'Estimated fee', _money(_fee4(service))),
    if (note.trim().isNotEmpty) ...[
      const Divider(color: _line),
      const Text(
        'Reason for visit',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      Text(note),
    ],
  ]),
);

class _ClinicDetails4 extends StatefulWidget {
  const _ClinicDetails4({required this.flows, required this.clinic});
  final _OwnerFlows flows;
  final _Clinic clinic;
  @override
  State<_ClinicDetails4> createState() => _ClinicDetails4State();
}

class _ClinicDetails4State extends State<_ClinicDetails4> {
  String tab = 'Overview';
  @override
  Widget build(BuildContext context) {
    final f = widget.flows, c = widget.clinic;
    return f.live(
      (context) => _column([
        _demoNote(),
        _gap(),
        _demoPhoto(
          _clinicPhoto5(c),
          Icons.medical_services_outlined,
          height: 180,
        ),
        _gap(),
        Row(
          children: [
            Expanded(
              child: _Heading(
                c.name,
                '${c.area} · ★ ${c.rating} · ${c.distance} km',
                serif: true,
              ),
            ),
            _roundAction(
              f.d.savedClinics.contains(c)
                  ? Icons.favorite
                  : Icons.favorite_border,
              'Save clinic',
              () => f.d.change(() {
                if (!f.d.savedClinics.add(c)) {
                  f.d.savedClinics.remove(c);
                }
              }),
            ),
          ],
        ),
        _box(
          color: _peach,
          child: _column([
            const Text(
              'Sample provider · Verification is simulated',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(c.open ? 'Open in demo schedule' : 'Closed in demo schedule'),
            const Text('Illustrative photograph, not an actual clinic.'),
          ]),
        ),
        _gap(),
        _tabs5(
          ['Overview', 'Services', 'Doctors', 'Reviews'],
          tab,
          (v) => setState(() => tab = v),
        ),
        _gap(),
        if (tab == 'Overview') ...[
          _Section('About ${c.name}'),
          const Text(
            'Illustrative clinic profile. Services and schedules are sample data.',
          ),
          _gap(),
          _detail4(Icons.location_on_outlined, 'Branch', c.area),
          _detail4(
            Icons.access_time,
            'Schedule',
            c.open ? 'Open in demo' : 'Closed in demo',
          ),
          _gap(),
        ],
        if (tab == 'Overview' || tab == 'Services') ...[
          const _Section('Available services'),
          _gap(),
          for (final s in _services4)
            _item(
              s,
              'Estimated ${_money(_fee4(s))}',
              Icons.medical_services_outlined,
              () => f.book(c, service: s),
            ),
        ],
        if (tab == 'Overview' || tab == 'Doctors') ...[
          const _Section('Meet our doctors'),
          _gap(),
          for (final name in _doctors4(c))
            _item(
              name,
              'Veterinarian · Demo profile',
              Icons.person_outline,
              () => f.page('Doctor profile', _doctor5(f, c, name)),
            ),
        ],
        if (tab == 'Reviews') ...[
          const _Section('Reviews'),
          _gap(),
          _box(
            child: const Text(
              'Sample review · Friendly and professional team.',
            ),
          ),
        ],
        _gap(),
        _primary('Book appointment', () => f.book(c)),
        OutlinedButton(
          onPressed: () async {
            final v = await f.form(context, 'Report clinic', ['Reason']);
            if (v != null && v[0].isNotEmpty) {
              f.d.change(() {}, 'Demo clinic report saved');
            }
          },
          child: const Text('Report a problem'),
        ),
      ]),
    );
  }
}

Widget _myListings4(_OwnerFlows f) => f.live(
  (context) => _column([
    const _Heading('My listings', 'Adoption and lost pet reports', serif: true),
    for (final a in [...f.d.adoption, ...f.d.lost].where((a) => a.mine))
      _item(a.name, '${a.kind} · ${a.status}', Icons.pets, () => f.listing(a)),
    if (![...f.d.adoption, ...f.d.lost].any((a) => a.mine))
      _emptyPanel(
        Icons.list_alt,
        'No listings yet',
        'Create an adoption listing or lost pet report.',
      ),
    _gap(),
    _primary('List a pet for adoption', () => f.createListing(true)),
    OutlinedButton(
      onPressed: () => f.createListing(false),
      child: const Text('Report lost or found pet'),
    ),
  ]),
);
Widget _addresses4(_OwnerFlows f) => f.live(
  (context) => _column([
    const _Heading(
      'Saved addresses',
      'Session-only delivery details',
      serif: true,
    ),
    for (final address in f.d.addresses)
      _box(
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined, color: _rust),
            const SizedBox(width: 8),
            Expanded(child: Text(address)),
            IconButton(
              tooltip: 'Remove address',
              onPressed: () async {
                if (await f.confirm(
                  context,
                  'Remove address?',
                  'This removes the address from this preview.',
                )) {
                  f.d.change(() => f.d.addresses.remove(address));
                }
              },
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    if (f.d.addresses.isEmpty)
      _emptyPanel(
        Icons.location_on_outlined,
        'No saved addresses',
        'Add a delivery address.',
      ),
    _gap(),
    _primary('Add address', () async {
      final result = await f.form(context, 'Add address', ['Address']);
      if (result != null &&
          result[0].isNotEmpty &&
          !f.d.addresses.contains(result[0])) {
        f.d.change(() => f.d.addresses.add(result[0]));
      }
    }),
  ]),
);
ThemeData _ownerTheme4(BuildContext context) {
  final base = Theme.of(context);
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: _rust,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: _ink,
      secondary: _hero,
    ),
    scaffoldBackgroundColor: const Color(0xFFFAF8F5),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _soft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _rust),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _rust,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _rust,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: _line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: _peach,
      backgroundColor: Colors.white,
      side: const BorderSide(color: _line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
