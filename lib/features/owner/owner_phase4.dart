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
// Illustrative catalog for the first demo clinic; other clinics keep their own list.
const _extendedServices4 = [
  ..._services4,
  'Laboratory tests',
  'Diagnostic imaging',
  'Minor surgery',
];
int _fee4(String service) => switch (service) {
  'Vaccination' => 350,
  'Dental care' => 400,
  'Laboratory tests' => 450,
  'Diagnostic imaging' => 600,
  'Minor surgery' => 900,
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

Widget _clinicMetric(IconData icon, String value, String label) => _box(
  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
  child: Column(
    children: [
      Icon(icon, color: _rust, size: 25),
      const SizedBox(height: 6),
      Text(
        value,
        maxLines: 1,
        style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
      ),
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11, color: _muted),
      ),
    ],
  ),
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
  String query = '';
  final _search = TextEditingController();
  final _tabsAnchor = GlobalKey();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(String value) {
    if (tab == value) return;
    FocusScope.of(context).unfocus();
    setState(() => tab = value);
  }

  void _selectFromHero(String value) {
    _select(value);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final anchor = _tabsAnchor.currentContext;
      if (anchor != null) {
        unawaited(
          Scrollable.ensureVisible(
            anchor,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.flows, c = widget.clinic;
    final services = c.services
        .where((s) => s.toLowerCase().contains(query))
        .toList();
    return f.live(
      (context) => fw.CustomScrollView(
        key: const Key('clinic_details_scroll'),
        slivers: [
          fw.SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: fw.SliverToBoxAdapter(
              child: _column([
                _demoPhoto(
                  _clinicPhoto5(c),
                  Icons.medical_services_outlined,
                  height: 184,
                ),
                _gap(),
                const Text(
                  'VETERINARY CLINIC · DEMO',
                  style: TextStyle(
                    color: _rust,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .7,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: _Heading(c.name, '${c.area}, Cairo')),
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
                Row(
                  children: [
                    Expanded(
                      child: _clinicMetric(
                        Icons.star_outline,
                        c.rating,
                        'Demo rating',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _clinicMetric(
                        Icons.location_on_outlined,
                        '${c.distance} km',
                        'Distance',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _clinicMetric(
                        Icons.access_time,
                        c.open ? 'Open' : 'Closed',
                        'Demo hours',
                      ),
                    ),
                  ],
                ),
                _gap(),
                const Text(
                  'Sample provider · Verification is simulated. Illustrative photograph, not an actual clinic.',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
                _gap(),
                FilledButton(
                  key: const Key('clinic_explore_services'),
                  onPressed: () => _selectFromHero('Services'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _rust,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.medical_services_outlined, size: 25),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Explore services',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Discover treatments & prices',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward, size: 20),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _selectFromHero('Doctors'),
                        child: const Text(
                          'Meet doctors',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => f.book(c),
                        child: const Text(
                          'Book appointment',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
                _gap(),
                SizedBox(key: _tabsAnchor, height: 1),
              ]),
            ),
          ),
          fw.SliverPersistentHeader(
            pinned: true,
            delegate: _ClinicTabsHeader(tab, _select),
          ),
          if (tab == 'Overview')
            fw.SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: fw.SliverToBoxAdapter(
                child: _column([
                  _Section('About ${c.name}'),
                  const Text(
                    'Illustrative clinic profile. Services and schedules are sample data.',
                  ),
                  _gap(),
                  _box(
                    child: _column([
                      _detail4(Icons.location_on_outlined, 'Branch', c.area),
                      _detail4(
                        Icons.access_time,
                        'Schedule',
                        c.open ? 'Open in demo' : 'Closed in demo',
                      ),
                      _detail4(
                        Icons.phone_outlined,
                        'Contact',
                        'Not supplied in demo',
                      ),
                    ]),
                  ),
                  _gap(),
                  OutlinedButton(
                    onPressed: () async {
                      final v = await f.form(context, 'Report clinic', [
                        'Reason',
                      ]);
                      if (v != null && v[0].isNotEmpty) {
                        f.d.change(() {}, 'Demo clinic report saved');
                      }
                    },
                    child: const Text('Report a problem'),
                  ),
                ]),
              ),
            ),
          if (tab == 'Services') ...[
            fw.SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: fw.SliverToBoxAdapter(
                child: _column([
                  Row(
                    children: [
                      const Expanded(child: _Section('Our services')),
                      Text(
                        '${services.length} ${services.length == 1 ? 'service' : 'services'}',
                        style: const TextStyle(color: _muted),
                      ),
                    ],
                  ),
                  _gap(),
                  TextField(
                    key: const Key('clinic_service_search'),
                    controller: _search,
                    onChanged: (v) =>
                        setState(() => query = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search services',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear service search',
                              onPressed: () {
                                _search.clear();
                                setState(() => query = '');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                  _gap(),
                  if (services.isEmpty)
                    _emptyPanel(
                      Icons.search,
                      'No matching services',
                      'Try another search.',
                    ),
                ]),
              ),
            ),
            fw.SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: fw.SliverList(
                delegate: fw.SliverChildBuilderDelegate(
                  (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _clinicServiceCard(f, c, services[index]),
                  ),
                  childCount: services.length,
                ),
              ),
            ),
          ],
          if (tab == 'Doctors')
            fw.SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: fw.SliverToBoxAdapter(
                child: _column([
                  const _Section('Our veterinarians'),
                  _gap(),
                  for (final name in _doctors4(c))
                    _item(
                      name,
                      'Veterinarian · Demo profile',
                      Icons.person_outline,
                      () => f.page(
                        'Doctor profile',
                        _doctor5(f, c, name),
                        navigationTab: 1,
                      ),
                    ),
                ]),
              ),
            ),
          if (tab == 'Reviews')
            fw.SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: fw.SliverToBoxAdapter(
                child: _column([
                  const _Section('Patient reviews'),
                  _gap(),
                  _box(
                    child: _column([
                      _clinicMetric(
                        Icons.star_outline,
                        c.rating,
                        'Demo rating',
                      ),
                      _gap(),
                      const Text(
                        'Sample review · Friendly and professional team.',
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          fw.SliverToBoxAdapter(
            child: SizedBox(height: _dockBottomPadding(context)),
          ),
        ],
      ),
    );
  }
}

class _ClinicTabsHeader extends fw.SliverPersistentHeaderDelegate {
  _ClinicTabsHeader(this.selected, this.onSelect);
  final String selected;
  final ValueChanged<String> onSelect;
  @override
  double get minExtent => 58;
  @override
  double get maxExtent => 58;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: const Color(0xFFFAF8F5),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _soft,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            for (final label in const [
              'Overview',
              'Services',
              'Doctors',
              'Reviews',
            ])
              Expanded(
                child: Semantics(
                  selected: selected == label,
                  button: true,
                  child: InkWell(
                    key: Key('clinic_tab_$label'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onSelect(label),
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected == label
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected == label ? _rust : _muted,
                          fontSize: 12,
                          fontWeight: selected == label
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  @override
  bool shouldRebuild(covariant _ClinicTabsHeader oldDelegate) =>
      oldDelegate.selected != selected || oldDelegate.onSelect != onSelect;
}

Widget _clinicServiceCard(_OwnerFlows f, _Clinic c, String service) => _box(
  child: Row(
    children: [
      _iconTile(switch (service) {
        'Vaccination' => Icons.vaccines_outlined,
        'Dental care' => Icons.health_and_safety_outlined,
        'Laboratory tests' => Icons.science_outlined,
        'Diagnostic imaging' => Icons.monitor_heart_outlined,
        'Minor surgery' => Icons.medical_services_outlined,
        _ => Icons.medical_services_outlined,
      }),
      const SizedBox(width: 12),
      Expanded(
        child: InkWell(
          onTap: () => f.book(c, service: service),
          child: _column([
            Text(
              service,
              style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
            ),
            const SizedBox(height: 4),
            Text(
              'Estimated ${_money(_fee4(service))}',
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ]),
        ),
      ),
      TextButton(
        onPressed: () => f.book(c, service: service),
        child: const Text('Book'),
      ),
    ],
  ),
);

Widget _myListings4(_OwnerFlows f) => f.live(
  (context) => _column([
    const _Heading('My listings', 'Adoption and lost pet reports'),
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
    const _Heading('Saved addresses', 'Session-only delivery details'),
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
