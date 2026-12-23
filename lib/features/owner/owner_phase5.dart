part of 'owner_home_screen.dart';

// Owner Phase 5: shared presentation and session-only interaction helpers.
String _clinicPhoto5(_Clinic c) => c == _clinicsData.first
    ? 'clinic'
    : c == _clinicsData[1]
    ? 'clinic2'
    : 'clinic3';
Widget _status5(String title, String text) => _box(
  color: _peach,
  child: _column([
    Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
    ),
    const SizedBox(height: 6),
    Text(text, style: const TextStyle(color: _muted)),
  ]),
);
Widget _tabs5(
  List<String> labels,
  String selected,
  ValueChanged<String> change,
) => Row(
  children: [
    for (final t in labels)
      Expanded(
        child: InkWell(
          onTap: () => change(t),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 1,
                ),
                child: Text(
                  t,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: t == selected ? _rust : _muted,
                    fontSize: 12,
                    fontWeight: t == selected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
              Container(height: 2, color: t == selected ? _rust : _line),
            ],
          ),
        ),
      ),
  ],
);
Widget _stat5(
  String label,
  String value,
  IconData icon, {
  VoidCallback? onTap,
  bool selected = false,
  bool shortcut = false,
}) => Material(
  color: selected ? _peach : Colors.white,
  borderRadius: BorderRadius.circular(16),
  child: InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shortcut)
            Row(
              children: [
                Icon(icon, color: _rust, size: 28),
                const Spacer(),
                const Icon(Icons.chevron_right, color: _muted, size: 18),
              ],
            )
          else
            Icon(icon, color: _rust, size: 28),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(value, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      ),
    ),
  ),
);
Widget _healthSummary5(_OwnerDemo d, OwnerPet p, _OwnerFlows flows) => _column([
  Row(
    children: [
      Expanded(
        child: _stat5(
          'Vaccinations',
          '${d.care(p, false).where((r) => r.matchesMedicalCategory('Vaccinations')).length} recorded',
          Icons.medical_services_outlined,
          shortcut: true,
          onTap: () => flows.records(p, initial: 'Vaccinations'),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _stat5(
          'Medications',
          '${d.care(p, false).where((r) => r.matchesMedicalCategory('Medications')).length} recorded',
          Icons.medication_outlined,
          shortcut: true,
          onTap: () => flows.records(p, initial: 'Medications'),
        ),
      ),
    ],
  ),
  _gap(),
  Row(
    children: [
      Expanded(
        child: _stat5(
          'Visit Reports',
          '${d.care(p, false).where((r) => r.isVisitReport).length} recorded',
          Icons.event_available_outlined,
          shortcut: true,
          onTap: () => flows.records(p, initial: 'Visits'),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _stat5(
          'Reminders',
          '${d.care(p, true).where((r) => !r.done).length} pending',
          Icons.calendar_today_outlined,
          shortcut: true,
          onTap: () => flows.page(
            'Care reminders',
            _CareScreen(pet: p, data: d, reminder: true),
          ),
        ),
      ),
    ],
  ),
]);
Widget _medicalTabs5(
  _OwnerDemo d,
  OwnerPet p,
  String selected,
  ValueChanged<String> change,
) => _column([
  for (final pair in [
    [
      ('Vaccinations', Icons.medical_services_outlined),
      ('Visits', Icons.event_available_outlined),
    ],
    [
      ('Medications', Icons.medication_outlined),
      ('Documents', Icons.folder_open),
    ],
  ]) ...[
    Row(
      children: [
        for (var i = 0; i < pair.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _stat5(
              pair[i].$1 == 'Visits' ? 'Visit Reports' : pair[i].$1,
              '${d.care(p, false).where((r) => r.matchesMedicalCategory(pair[i].$1)).length} records',
              pair[i].$2,
              selected: selected == pair[i].$1,
              onTap: () => change(pair[i].$1),
            ),
          ),
        ],
      ],
    ),
    const SizedBox(height: 8),
  ],
  Align(
    alignment: Alignment.centerRight,
    child: TextButton(
      onPressed: () => change('All'),
      child: const Text('View all records'),
    ),
  ),
]);
Widget _clinicCard5(_OwnerFlows f, _Clinic c) => f.live(
  (context) => _box(
    child: _column([
      InkWell(
        onTap: () => f.clinic(c),
        child: _demoPhoto(
          _clinicPhoto5(c),
          Icons.medical_services_outlined,
          height: 130,
        ),
      ),
      Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => f.clinic(c),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  c.name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Save ${c.name}',
            onPressed: () => f.d.change(() {
              if (!f.d.savedClinics.add(c)) {
                f.d.savedClinics.remove(c);
              }
            }),
            icon: Icon(
              f.d.savedClinics.contains(c)
                  ? Icons.favorite
                  : Icons.favorite_border,
              color: _rust,
            ),
          ),
        ],
      ),
      Text('${c.area} · ${c.distance} km'),
      Text(
        '★ ${c.rating} · ${c.open ? 'Open in demo' : 'Closed in demo'}',
        style: const TextStyle(color: _muted),
      ),
      const SizedBox(height: 8),
      const Text(
        'General checkup · Vaccination · Dental care',
        style: TextStyle(color: _muted, fontSize: 12),
      ),
      const Divider(color: _line),
      Row(
        children: [
          const Expanded(
            child: Text(
              'From EGP 250',
              style: TextStyle(color: _rust, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () => f.clinic(c),
            child: const Text('View clinic'),
          ),
        ],
      ),
    ]),
  ),
);
Widget _doctor5(_OwnerFlows f, _Clinic c, String name) => _column([
  _demoNote(),
  _gap(),
  _box(
    color: _peach,
    child: Row(
      children: [
        _iconTile(Icons.person_outline),
        const SizedBox(width: 12),
        Expanded(child: _Heading(name, 'Veterinarian · ${c.name}')),
      ],
    ),
  ),
  _gap(),
  const _Section('About the doctor'),
  const Text(
    'Illustrative doctor profile. Credentials, specialties and availability will be provided by approved clinics.',
  ),
  _gap(),
  const _Section('Practice location'),
  _item(c.name, c.area, Icons.medical_services_outlined, () => f.clinic(c)),
  _gap(),
  const _Section('Qualifications & experience'),
  const Text('Not supplied in this preview.'),
  _gap(),
  const _Section('Available services'),
  for (final s in c.services)
    _item(
      s,
      'Estimated ${_money(_fee4(s))}',
      Icons.medical_services_outlined,
      () => f.book(c, doctor: name, service: s),
    ),
  _gap(),
  const _Section('Next available appointment'),
  _DoctorAvailability5(flows: f, clinic: c, doctor: name),
  _gap(),
  _primary('Book appointment', () => f.book(c, doctor: name)),
]);

class _DoctorAvailability5 extends StatelessWidget {
  const _DoctorAvailability5({
    required this.flows,
    required this.clinic,
    required this.doctor,
  });
  final _OwnerFlows flows;
  final _Clinic clinic;
  final String doctor;
  @override
  Widget build(BuildContext context) {
    final day = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
    final slots = _slots4(flows, clinic, doctor, day);
    return _box(
      child: _column([
        Text(_day(day)),
        Wrap(
          spacing: 8,
          children: [for (final s in slots) Chip(label: Text(s))],
        ),
        if (slots.isEmpty) const Text('No sample times available.'),
        const Text(
          'Select your appointment time during booking.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      ]),
    );
  }
}

Widget _bookingTimeline5(_Booking b) => _box(
  child: _column([
    const _Section('Appointment timeline'),
    for (final step in [
      'Request submitted',
      'Clinic approval',
      'Veterinary visit',
    ])
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          step == 'Request submitted' ||
                  b.status == 'Done' ||
                  (step == 'Clinic approval' && b.status == 'Approved')
              ? Icons.check_circle
              : Icons.circle_outlined,
          color: _rust,
        ),
        title: Text(step),
      ),
    if (b.status == 'Cancelled' || b.status == 'Rejected')
      Text(b.status, style: const TextStyle(color: _rust)),
  ]),
);
Widget _bookingCard5(_OwnerFlows f, _Booking b) => _box(
  child: _column([
    Row(
      children: [
        _box(
          color: _peach,
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Text(_day(b.date).split(' ')[1]),
              Text(
                '${b.date.day}',
                style: const TextStyle(
                  fontSize: 24,
                  color: _rust,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: _Heading(b.clinic.name, b.service)),
        Text(
          b.status == 'Done' ? 'Completed' : b.status,
          style: const TextStyle(color: _rust, fontWeight: FontWeight.w600),
        ),
      ],
    ),
    const Divider(color: _line),
    _detail4(Icons.pets, 'Patient', b.pet.name),
    _detail4(
      Icons.person_outline,
      'Doctor',
      b.doctor.isEmpty ? b.clinic.doctor : b.doctor,
    ),
    _detail4(Icons.access_time, 'Time', b.time),
    _detail4(Icons.payments_outlined, 'Estimated fee', _money(b.fee)),
    _primary('View details', () => f.booking(b)),
  ]),
);
Widget _orderCard5(_OwnerFlows f, _Order o) => _box(
  child: _column([
    Row(
      children: [
        Expanded(child: _Heading('Order PC-${o.id}', o.store)),
        Text(
          o.status,
          style: const TextStyle(color: _rust, fontWeight: FontWeight.w600),
        ),
      ],
    ),
    const Divider(color: _line),
    for (final e in o.items.entries)
      Row(
        children: [
          _photoTile(e.key.photoKey, e.key.icon, 48),
          const SizedBox(width: 8),
          Expanded(child: Text('${e.key.displayName} × ${e.value}')),
        ],
      ),
    _gap(),
    Text(o.delivery),
    _detail4(Icons.payments_outlined, 'Order total', _money(o.total)),
    _primary('Track order', () => f.order(o)),
  ]),
);
Widget _scanPhoto5(BuildContext context, Uint8List bytes) => InkWell(
  onTap: () => showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: MediaQuery.of(ctx).size.height * .65,
            child: InteractiveViewer(
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Text('Image unavailable'),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    ),
  ),
  child: _column([
    ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 200,
        child: Image.memory(
          bytes,
          cacheWidth: 1000,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
        ),
      ),
    ),
    const Center(
      child: Text('Tap to enlarge', style: TextStyle(color: _rust)),
    ),
  ]),
);

class _StoreProfile5 extends StatefulWidget {
  const _StoreProfile5({required this.flows, required this.store});
  final _OwnerFlows flows;
  final String store;
  @override
  State<_StoreProfile5> createState() => _StoreProfile5State();
}

class _StoreProfile5State extends State<_StoreProfile5> {
  String tab = 'Products', query = '', category = 'All';
  @override
  Widget build(BuildContext context) {
    final f = widget.flows, s = widget.store;
    final items = _products
        .where(
          (p) =>
              p.store == s &&
              (category == 'All' || p.category == category) &&
              p.name.toLowerCase().contains(query),
        )
        .toList();
    return f.live(
      (context) => _column([
        _demoNote(),
        _gap(),
        _demoPhoto(
          s == 'Paw Mart' ? 'shop' : 'shop2',
          Icons.storefront_outlined,
          height: 155,
        ),
        _gap(),
        _Heading(s, 'Pet supplies · Sample store'),
        _detail4(
          Icons.local_shipping_outlined,
          'Home delivery',
          'Area dependent',
        ),
        _detail4(Icons.shopping_bag_outlined, 'Pickup', 'Available in demo'),
        _tabs5(
          ['Products', 'About', 'Reviews'],
          tab,
          (v) => setState(() => tab = v),
        ),
        _gap(),
        if (tab == 'Products') ...[
          TextField(
            onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search in store',
            ),
          ),
          _chips(
            ['All', 'Food', 'Toys', 'Care', 'Health'],
            category,
            (v) => setState(() => category = v),
          ),
          _gap(),
          _productGrid(f, items),
          if (items.isEmpty)
            _emptyPanel(
              Icons.search,
              'No products found',
              'Change the category or search.',
            ),
        ],
        if (tab == 'About') ...[
          const _Section('About this store'),
          const Text(
            'Sample marketplace seller. Branch address, policies and operating hours will be supplied by the provider.',
          ),
        ],
        if (tab == 'Reviews')
          _emptyPanel(
            Icons.star_border,
            'No verified reviews',
            'Reviews will appear after completed purchases.',
          ),
        _gap(),
        _primary('View cart (${f.d.count})', f.cart),
      ]),
    );
  }
}

class _MedicationTimes5 extends StatefulWidget {
  const _MedicationTimes5({required this.frequency, required this.times});
  final TextEditingController frequency, times;
  @override
  State<_MedicationTimes5> createState() => _MedicationTimes5State();
}

class _MedicationTimes5State extends State<_MedicationTimes5> {
  List<String> get values => widget.times.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  Future<void> addTime() async {
    final v = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (v != null && mounted) {
      final text =
          '${v.hour.toString().padLeft(2, '0')}:${v.minute.toString().padLeft(2, '0')}';
      setState(
        () =>
            widget.times.text = ({...values, text}.toList()..sort()).join(', '),
      );
    }
  }

  @override
  Widget build(BuildContext context) => _column([
    const Text('Frequency', style: TextStyle(fontWeight: FontWeight.w600)),
    Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final s in [
          'Once daily',
          'Twice daily',
          'Three times daily',
          'Custom',
        ])
          ChoiceChip(
            label: Text(s),
            selected: widget.frequency.text == s,
            onSelected: (_) => setState(() => widget.frequency.text = s),
          ),
      ],
    ),
    _gap(),
    const Text('Dose schedule'),
    Wrap(
      spacing: 6,
      children: [
        for (final t in values)
          InputChip(
            label: Text(t),
            onDeleted: () => setState(
              () => widget.times.text = values.where((s) => s != t).join(', '),
            ),
          ),
      ],
    ),
    OutlinedButton.icon(
      onPressed: addTime,
      icon: const Icon(Icons.access_time),
      label: const Text('Add dose time'),
    ),
  ]);
}

class _Calendar5 extends StatefulWidget {
  const _Calendar5({required this.flows, this.initial});
  final _OwnerFlows flows;
  final OwnerPet? initial;
  @override
  State<_Calendar5> createState() => _Calendar5State();
}

class _Calendar5State extends State<_Calendar5> {
  DateTime selected = DateUtils.dateOnly(DateTime.now());
  late DateTime month = DateTime(selected.year, selected.month);
  late OwnerPet? filter = widget.initial;
  Future<void> add() async {
    final f = widget.flows;
    OwnerPet? p = filter;
    if (f.session.pets.length == 1) {
      p ??= f.session.pets.first;
    }
    p ??= await showModalBottomSheet<OwnerPet>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final x in f.session.pets)
              ListTile(title: Text(x.name), onTap: () => Navigator.pop(ctx, x)),
          ],
        ),
      ),
    );
    if (p == null || !mounted) {
      return;
    }
    final chosen = p;
    final r = await showModalBottomSheet<_Care>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CareForm(
        reminder: true,
        initial: 'General care',
        initialDate: selected,
      ),
    );
    if (r != null && mounted) {
      f.d.change(() => f.d.care(chosen, true).add(r), 'Reminder saved');
      setState(() {
        selected = DateUtils.dateOnly(r.date);
        month = DateTime(selected.year, selected.month);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.flows.live((context) {
    final f = widget.flows;
    final pets = f.session.pets
        .where((p) => filter == null || p == filter)
        .toList();
    final reminders = [
      for (final p in pets)
        for (final r in f.d.care(p, true)) (p, r),
    ];
    final bookings = f.d.bookings
        .where((b) => pets.contains(b.pet) && b.status == 'Approved')
        .toList();
    final medications = [
      for (final p in pets)
        for (final r
            in f.d
                .care(p, false)
                .where((r) => r.type == 'Medications' && !r.done))
          (p, r),
    ];
    bool medOn(_Care r, DateTime date) => _medicationOnA(r, date);
    bool has(DateTime date) =>
        reminders.any((e) => _reminderOn5(e.$2, date)) ||
        bookings.any((b) => DateUtils.isSameDay(b.date, date)) ||
        medications.any((e) => medOn(e.$2, date));
    final count = DateTime(month.year, month.month + 1, 0).day;
    return _column([
      Row(
        children: [
          const Expanded(
            child: _Heading('Care calendar', 'Your pet’s schedule'),
          ),
          IconButton(
            tooltip: 'New reminder',
            onPressed: f.session.pets.isEmpty ? null : add,
            icon: const Icon(Icons.add_circle_outline, color: _rust),
          ),
        ],
      ),
      Wrap(
        spacing: 6,
        children: [
          ChoiceChip(
            label: const Text('All pets'),
            selected: filter == null,
            onSelected: (_) => setState(() => filter = null),
          ),
          for (final p in f.session.pets)
            ChoiceChip(
              label: Text(p.name),
              selected: filter == p,
              onSelected: (_) => setState(() => filter = p),
            ),
        ],
      ),
      _gap(),
      _box(
        child: _column([
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month - 1),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${const ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][month.month - 1]} ${month.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => setState(
                  () => month = DateTime(month.year, month.month + 1),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 7,
            children: [
              for (final s in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Center(
                  child: Text(s, style: const TextStyle(color: _muted)),
                ),
              for (var i = 0; i < month.weekday - 1; i++)
                const SizedBox.shrink(),
              for (var i = 1; i <= count; i++)
                Material(
                  color:
                      DateUtils.isSameDay(
                        selected,
                        DateTime(month.year, month.month, i),
                      )
                      ? _peach
                      : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: () => setState(
                      () => selected = DateTime(month.year, month.month, i),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$i'),
                        if (has(DateTime(month.year, month.month, i)))
                          const Icon(Icons.circle, size: 5, color: _rust),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ]),
      ),
      _gap(),
      _Section(_day(selected)),
      _gap(),
      for (final e in reminders.where((x) => _reminderOn5(x.$2, selected)))
        _box(
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(e.$2.title),
            subtitle: Text(
              '${e.$1.name}${e.$2.reminderTime.isEmpty ? '' : ' · ${e.$2.reminderTime}'}',
            ),
            value: _reminderDoneA(e.$2, selected),
            onChanged: selected.isAfter(DateUtils.dateOnly(DateTime.now()))
                ? null
                : (v) => f.d.change(() {
                    _setReminderDoneA(e.$2, selected, v ?? false);
                  }),
          ),
        ),
      for (final b in bookings.where(
        (x) => DateUtils.isSameDay(x.date, selected),
      ))
        _item(
          b.clinic.name,
          '${b.pet.name} · ${b.time}',
          Icons.event_available_outlined,
          () => f.booking(b),
        ),
      for (final e in medications.where((x) => medOn(x.$2, selected))) ...[
        _box(
          child: _column([
            Text(e.$1.name, style: const TextStyle(color: _muted)),
            _doseList(f.d, e.$2, date: selected),
            TextButton(
              onPressed: () => f.records(e.$1, initial: 'Medications'),
              child: const Text('View medication record'),
            ),
          ]),
        ),
        _gap(),
      ],
      if (!has(selected))
        _emptyPanel(
          Icons.calendar_today_outlined,
          'Nothing planned today',
          'No care tasks for this date.',
        ),
      _gap(),
      if (f.session.pets.isNotEmpty) _primary('Add reminder', add),
      for (final p in pets)
        _item(
          'Manage ${p.name} reminders',
          'Edit or delete reminders',
          Icons.calendar_today_outlined,
          () => f.page(
            'Care reminders',
            _CareScreen(pet: p, data: f.d, reminder: true),
          ),
        ),
    ]);
  });
}

class _Activity5 extends StatefulWidget {
  const _Activity5({required this.flows});
  final _OwnerFlows flows;
  @override
  State<_Activity5> createState() => _Activity5State();
}

class _Activity5State extends State<_Activity5> {
  static const categories = [
    'All',
    'Bookings',
    'Orders',
    'Health',
    'Adoption',
    'Lost & found',
  ];
  String filter = 'All';
  bool unreadOnly = false;

  @override
  Widget build(BuildContext context) => widget.flows.live((context) {
    final f = widget.flows, d = f.d;
    final notices =
        d.notices
            .where(
              (n) =>
                  (filter == 'All' || _notificationCategory5(n) == filter) &&
                  (!unreadOnly || !d.readNotices.contains(n.id)),
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final unread = d.notices.where((n) => !d.readNotices.contains(n.id)).length;
    return _column([
      Row(
        children: [
          Expanded(
            child: Text(
              '$unread unread ${unread == 1 ? 'notification' : 'notifications'}',
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: unread == 0
                ? null
                : () => d.change(
                    () => d.readNotices.addAll(d.notices.map((n) => n.id)),
                  ),
            child: const Text(
              'Mark all as read',
              style: TextStyle(fontSize: 12),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Notification options',
            icon: const Icon(Icons.more_vert, color: _ink),
            onSelected: (value) async {
              if (value == 'clear' &&
                  await f.confirm(
                    context,
                    'Clear updates?',
                    'Remove all local notifications?',
                  ) &&
                  context.mounted) {
                d.change(() {
                  d.notices.clear();
                  d.readNotices.clear();
                });
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'clear',
                enabled: d.notices.isNotEmpty,
                child: const Text('Clear updates'),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: !unreadOnly,
            selectedColor: _peach,
            onSelected: (_) => setState(() => unreadOnly = false),
          ),
          ChoiceChip(
            label: const Text('Unread'),
            selected: unreadOnly,
            selectedColor: _peach,
            onSelected: (_) => setState(() => unreadOnly = true),
          ),
          PopupMenuButton<String>(
            tooltip: 'Filter notifications',
            onSelected: (value) => setState(() => filter = value),
            itemBuilder: (_) => [
              for (final category in categories)
                PopupMenuItem(
                  value: category,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: category == filter
                            ? const Icon(Icons.check, color: _rust, size: 18)
                            : null,
                      ),
                      Text(category == 'All' ? 'All categories' : category),
                    ],
                  ),
                ),
            ],
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: filter == 'All' ? Colors.white : _peach,
                border: Border.all(color: _line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.tune, size: 18, color: _rust),
                  const SizedBox(width: 6),
                  Text(
                    filter == 'All' ? 'Filter' : filter,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      _gap(),
      if (notices.isEmpty)
        _emptyPanel(
          Icons.notifications_none,
          d.notices.isEmpty
              ? 'You’re all caught up!'
              : 'No matching notifications',
          d.notices.isEmpty
              ? 'New notifications will appear here.'
              : 'Try another filter or view all notifications.',
        ),
      if (notices.isEmpty && d.notices.isNotEmpty)
        TextButton(
          onPressed: () => setState(() {
            filter = 'All';
            unreadOnly = false;
          }),
          child: const Text('Reset filters'),
        ),
      if (notices.isNotEmpty) const _Section('Recent'),
      if (notices.isNotEmpty) const SizedBox(height: 10),
      for (final n in notices) ...[
        _notificationCard(n, d, f),
        const SizedBox(height: 10),
      ],
    ]);
  });
}

// Display visit reports under Health without changing their booking-based routing.
String _notificationCategory5(_Notice6 n) =>
    n.text == 'Demo visit report available' ? 'Health' : n.category;

Widget _notificationCard(_Notice6 n, _OwnerDemo d, _OwnerFlows f) {
  final report = n.text == 'Demo visit report available';
  final approved = n.text == 'Demo appointment approved';
  final requested = n.text == 'Demo appointment requested';
  final unread = !d.readNotices.contains(n.id);
  final icon = report
      ? Icons.description_outlined
      : requested
      ? Icons.access_time
      : switch (n.category) {
          'Bookings' => Icons.event_available_outlined,
          'Orders' => Icons.inventory_2_outlined,
          'Adoption' => Icons.favorite_border,
          'Lost & found' => Icons.search,
          _ => Icons.medical_services_outlined,
        };
  final color = report
      ? const Color(0xFF39785A)
      : requested
      ? const Color(0xFF93631B)
      : _rust;
  final tileColor = report
      ? const Color(0xFFE9F3EC)
      : requested
      ? const Color(0xFFFFF2DB)
      : _peach;
  final description = report
      ? 'View your pet’s latest demo medical report.'
      : approved
      ? 'Your demo appointment has been approved.'
      : requested
      ? 'Waiting for the clinic to respond in the demo.'
      : switch (n.category) {
          'Bookings' => 'View appointment details.',
          'Orders' => 'View order details.',
          'Adoption' => 'View adoption details.',
          'Lost & found' => 'View listing details.',
          _ => 'View health and care updates.',
        };
  void open() {
    if (unread) d.change(() => d.readNotices.add(n.id));
    _openNotice6(f, n);
  }

  return _box(
    padding: EdgeInsets.zero,
    child: InkWell(
      key: Key('notification_card_${n.id}'),
      borderRadius: BorderRadius.circular(18),
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tileColor,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 23),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _column([
                Text(
                  n.text,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_notificationCategory5(n)} · ${_day(n.date)}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ]),
            ),
            if (unread)
              Semantics(
                label: 'Unread notification',
                child: Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(left: 6, top: 6),
                  decoration: const BoxDecoration(
                    color: _rust,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            PopupMenuButton<String>(
              tooltip: 'Update options',
              icon: const Icon(Icons.more_vert, color: _muted, size: 20),
              onSelected: (value) => d.change(() {
                if (value == 'remove') {
                  d.notices.remove(n);
                  d.readNotices.remove(n.id);
                } else if (unread) {
                  d.readNotices.add(n.id);
                } else {
                  d.readNotices.remove(n.id);
                }
              }),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'read',
                  child: Text(unread ? 'Mark as read' : 'Mark as unread'),
                ),
                const PopupMenuItem(
                  value: 'remove',
                  child: Text('Remove update'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _profile5(_OwnerHomeScreenState o) {
  final f = o._flows, s = o.session;
  return _column([
    Row(
      children: [
        const Expanded(
          child: _Heading('My profile', 'Manage your PetCare account'),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => _settings5(o),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    ),
    _box(
      color: _peach,
      child: _column([
        InkWell(
          key: const Key('profile_personal_information'),
          onTap: () => _editProfile5(o),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                _ownerAvatar6(s, 58),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Heading(
                        s.name.isEmpty ? 'Pet owner' : s.name,
                        s.location.isEmpty ? 'Pet Owner' : s.location,
                      ),
                      if (s.email.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          s.email,
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: _rust),
              ],
            ),
          ),
        ),
        const Divider(color: _line),
        _item(
          'Switch account',
          'Add or switch account types',
          Icons.swap_horiz,
          () async {
            if (!PetCareAuth.testing && s.id.startsWith('firebase_')) {
              if (o._restoringLocalWorkspace) return;
              await o._workspace.schedule();
              if (!o.mounted) return;
              try {
                await OwnerLocalAccountStore.saveSession(s);
              } catch (_) {
                if (o.mounted) ScaffoldMessenger.of(o.context).showSnackBar(const SnackBar(content: Text('Could not save your profile. Please try again.')));
                return;
              }
              if (o.mounted) o.context.go(AppRoutes.accountType, extra: s);
              return;
            }
            if (!o.mounted) return;
            await Navigator.of(o.context).push<void>(
              MaterialPageRoute<void>(builder: (_) => ClinicWorkspace(accountId: s.id, email: s.email, name: s.name)),
            );
          },
        ),
      ]),
    ),
    _gap(),
    Row(
      children: [
        _quick('My Pets', Icons.pets, () => o._switch(2)),
        _quick('My bookings', Icons.calendar_today_outlined, o._bookings),
        _quick('My orders', Icons.inventory_2_outlined, o._orders),
      ],
    ),
    _gap(),
    const _Section('My activity'),
    _gap(),
    _box(
      child: _column([
        _item(
          'Favorites',
          'Saved clinics and products',
          Icons.favorite_border,
          o._favorites,
        ),
        _item(
          'Adoption requests',
          'Manage adoption requests',
          Icons.favorite_border,
          o._adoption,
        ),
        _item(
          'My listings',
          'Adoption and lost pet reports',
          Icons.list_alt,
          () => f.page('My listings', _myListings4(f)),
        ),
        _item(
          'Notifications',
          'Notifications and updates',
          Icons.notifications_none,
          o._notifications,
        ),
      ]),
    ),
    _gap(),
    const _Section('Account & preferences'),
    _gap(),
    _box(
      child: _column([
        _item(
          'Personal information',
          'Edit your profile',
          Icons.person_outline,
          () => _editProfile5(o),
        ),
        _item(
          'Saved addresses',
          'Manage delivery addresses',
          Icons.location_on_outlined,
          () => f.page('Saved addresses', _addresses4(f)),
        ),
        _item(
          'Settings',
          'Privacy and security',
          Icons.settings_outlined,
          () => _settings5(o),
        ),
      ]),
    ),
  ]);
}

Future<void> _editProfile5(_OwnerHomeScreenState o) async {
  await o._open(
    'Personal information',
    _PersonalInformationForm6(owner: o),
    scrollContent: false,
  );
}

void _settings5(_OwnerHomeScreenState o) => o._open(
  'Account settings',
  _column([
    _item(
      'Photo credits',
      'Photograph sources and licenses',
      Icons.image_outlined,
      () => o._open('Photo credits', _photoCredits()),
    ),
    _item(
      'Local demo workspace',
      'Save or restore local demo data',
      Icons.save_outlined,
      () => o._open('Local workspace', _WorkspacePanel(owner: o)),
    ),
    _item(
      'Privacy and access',
      'Local preview',
      Icons.lock_outline,
      () => o._empty(
        'Privacy and access',
        'Your account identity and name are synced. Pet and clinic workspaces are still local previews and are not encrypted. Do not use real medical information.',
        Icons.lock_outline,
      ),
    ),
    _item('Sign out', 'Sign out of your account', Icons.logout, () async {
      await o._workspace.schedule();
      try {
        await PetCareAuth.signOut();
        if (o.mounted) o.context.go(AppRoutes.signIn);
      } catch (_) {
        if (o.mounted) {
          o._flows.notice(o.context, 'Could not sign out. Please try again.');
        }
      }
    }),
  ]),
);

bool _reminderOn5(_Care r, DateTime day) {
  final start = DateUtils.dateOnly(r.date), target = DateUtils.dateOnly(day);
  if (target.isBefore(start)) {
    return false;
  }
  return switch (r.repeat) {
    'Daily' => true,
    'Weekly' => target.weekday == start.weekday,
    'Monthly' => target.day == start.day,
    'Yearly' => target.month == start.month && target.day == start.day,
    _ => DateUtils.isSameDay(start, target),
  };
}

Widget _lostCard5(_OwnerFlows f, _Listing a) => _box(
  child: _column([
    InkWell(
      onTap: () => f.listing(a),
      child: a.photo != null
          ? _picture(a.photo, Icons.pets)
          : _demoPhoto(
              a.mine
                  ? ''
                  : a.species == 'Cat'
                  ? 'cat'
                  : 'lostdog',
              Icons.pets,
              height: 130,
              alignment: Alignment.topCenter,
            ),
    ),
    _gap(),
    Row(
      children: [
        Expanded(
          child: InkWell(onTap: () => f.listing(a), child: _Section(a.name)),
        ),
        Text(
          a.status == 'Available'
              ? (a.kind == 'Lost' ? 'Missing' : 'Found pet')
              : a.status,
          style: const TextStyle(color: _rust, fontWeight: FontWeight.w700),
        ),
      ],
    ),
    Text('${a.area} · ${a.species}'),
    if (a.observedAt != null) Text(_day(a.observedAt!)),
    _gap(),
    _primary('View report', () => f.listing(a)),
  ]),
);
