part of 'clinic_operations.dart';

// ignore_for_file: invalid_use_of_protected_member

extension _ClinicV3 on _ClinicOperationsState {
  Widget _v3Header(String title, String subtitle, String action, IconData icon, VoidCallback tap) => Row(children: [Expanded(child: _heading(title, subtitle)), IconButton(tooltip: action, onPressed: _busy ? null : tap, icon: Icon(icon, color: _rust))]);
  Widget _v3Chips(List<String> values, String selected, ValueChanged<String> change) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final value in values) Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(value), selected: value == selected, onSelected: (_) => change(value)))]));
  Widget _v3DoctorFilter() => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [ChoiceChip(label: const Text('All doctors'), selected: _v3Doctor.isEmpty, onSelected: (_) => setState(() => _v3Doctor = '')), for (final r in _branch.rows('team')) Padding(padding: const EdgeInsets.only(left: 6), child: ChoiceChip(label: Text(r['name'] ?? 'Doctor'), selected: _v3Doctor == r['id'], onSelected: (_) => setState(() => _v3Doctor = r['id']!)))]));
  String _v3Species(ClinicRow r) {
    final species = (r['species'] ?? '').trim().toLowerCase();
    return ['dog', 'dogs', 'canine'].contains(species) ? 'Dogs' : ['cat', 'cats', 'feline'].contains(species) ? 'Cats' : 'Others';
  }
  Widget _v3DayCircle(DateTime day, bool selected, int count, VoidCallback tap) => InkWell(
    onTap: tap,
    borderRadius: BorderRadius.circular(20),
    child: Column(children: [
      AnimatedContainer(duration: const Duration(milliseconds: 220), width: 34, height: 34,
        decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? _rust : _peach),
        alignment: Alignment.center,
        child: Text('${day.day}', style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : _rust))),
      const SizedBox(height: 4),
      Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: count > 0 ? _rust : Colors.transparent)),
    ]),
  );
  Widget _v3Dates(DateTime anchor, ValueChanged<DateTime> change) {
    final start = DateTime(anchor.year, anchor.month, anchor.day - anchor.weekday + 1);
    return Column(children: [
      Row(children: [
        IconButton(tooltip: 'Previous week', onPressed: () => setState(() => _bookingWeek = anchor.subtract(const Duration(days: 7))), icon: const Icon(Icons.chevron_left)),
        Expanded(child: Text(DateFormat('MMMM yyyy').format(anchor), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
        IconButton(tooltip: 'Next week', onPressed: () => setState(() => _bookingWeek = anchor.add(const Duration(days: 7))), icon: const Icon(Icons.chevron_right)),
      ]),
      Row(children: [for (var i = 0; i < 7; i++) Expanded(child: Column(children: [
        Text(DateFormat('E').format(start.add(Duration(days: i))), style: const TextStyle(fontSize: 10, color: _muted)),
        const SizedBox(height: 5),
        _v3DayCircle(start.add(Duration(days: i)), _bookingDay == ClinicData.day(start.add(Duration(days: i))), _visits.where((r) => r['date'] == ClinicData.day(start.add(Duration(days: i))) && (_v3Doctor.isEmpty || r['doctorId'] == _v3Doctor) && !ClinicData.terminal.contains(r['status'])).length, () => change(start.add(Duration(days: i)))),
      ]))]),
    ]);
  }
  String _v3PatientVisits(ClinicRow r) {
    final visits = _visits.where((v) => v['patientId'] == r['id']).toList()..sort((a,b) => '${a['date']} ${a['time']}'.compareTo('${b['date']} ${b['time']}'));
    final past = visits.where((v) => v['status'] == 'Completed');
    final next = visits.where((v) => !ClinicData.terminal.contains(v['status']) && (v['date'] ?? '').compareTo(ClinicData.day(DateTime.now())) >= 0);
    return 'Last: ${past.isEmpty ? '—' : past.last['date']} · Next: ${next.isEmpty ? '—' : next.first['date']}';
  }
  List<Widget> _v3Live() {
    final today = ClinicData.day(DateTime.now());
    final visits = _visits.where((r) => r['date'] == today || ['Checked in', 'In consultation', 'Ready for billing'].contains(r['status'])).toList();
    final active = visits.where((r) => !ClinicData.terminal.contains(r['status'])).toList();
    return [
      _v3Header('Clinic flow', DateFormat('EEEE, d MMM').format(DateTime.now()), 'Register walk-in', Icons.person_add, () => _newBooking(walkIn: true)),
      Row(children: [_metric('Waiting', '${visits.where((r) => r['status'] == 'Checked in').length}', Icons.access_time, () => _go('Bookings', filter: 'Checked in')), const SizedBox(width: 8), _metric('In consultation', '${visits.where((r) => r['status'] == 'In consultation').length}', Icons.medical_services_outlined, () => _go('Bookings', filter: 'In consultation'))]),
      Row(children: [_metric('Billing', '${visits.where((r) => r['status'] == 'Ready for billing').length}', Icons.receipt_long, () => _go('Bookings', filter: 'Ready for billing')), const SizedBox(width: 8), _metric('Completed', '${visits.where((r) => r['status'] == 'Completed').length}', Icons.check_circle_outline, () => _go('History'))]),
      _section('Active queue · ${active.length}'),
      if (active.isEmpty) _empty('No active visits', 'Patients appear here after booking or walk-in registration.', action: () => _newBooking(walkIn: true), label: 'Register walk-in'),
      for (final status in ['Checked in', 'In consultation', 'Ready for billing', 'Confirmed', 'Pending'])
        if (active.any((r) => r['status'] == status)) ...[
          _section(status),
          for (final r in active.where((r) => r['status'] == status)) ...[
            _bookingCard(r),
            if (status == 'Checked in' && DateTime.tryParse(r['statusAt:Checked in'] ?? '') != null) Text('Waiting ${DateTime.now().difference(DateTime.parse(r['statusAt:Checked in']!)).inMinutes.clamp(0, 999999)} min'),
          ],
        ],
    ];
  }
  Widget _v3Journey(ClinicRow r) => _card([
    _section('Patient journey'),
    for (final status in ['Pending', 'Confirmed', 'Checked in', 'In consultation', 'Ready for billing', 'Completed'])
      _tile(Icons.history, status, r['statusAt:$status']?.replaceFirst('T', ' ').split('.').first ?? (r['status'] == status ? 'Current stage' : 'No recorded timestamp')),
    if (ClinicData.terminal.contains(r['status']) && r['status'] != 'Completed') _tag(r['status']!),
  ]);
  List<Widget> _v3CalendarPage() {
    final anchor = DateTime(_v3Date.year, _v3Date.month, _v3Date.day);
    final first = DateTime(anchor.year, anchor.month);
    final start = _v3Calendar == 'Month' ? first.subtract(Duration(days: first.weekday - 1)) : _v3Calendar == 'Week' ? anchor.subtract(Duration(days: anchor.weekday - 1)) : anchor;
    final count = _v3Calendar == 'Month' ? ((first.weekday - 1 + DateTime(anchor.year, anchor.month + 1, 0).day + 6) ~/ 7) * 7 : _v3Calendar == 'Week' ? 7 : 1;
    List<ClinicRow> onDay(DateTime d) => _visits.where((r) => r['date'] == ClinicData.day(d) && (_v3Doctor.isEmpty || r['doctorId'] == _v3Doctor)).toList()..sort((a,b) => (a['time'] ?? '').compareTo(b['time'] ?? ''));
    void move(int delta) => setState(() => _v3Date = _v3Calendar == 'Month' ? DateTime(anchor.year, anchor.month + delta) : anchor.add(Duration(days: delta * count)));
    final rows = onDay(anchor);
    return [
      _v3Chips(['Day', 'Week', 'Month'], _v3Calendar, (v) => setState(() => _v3Calendar = v)),
      _v3DoctorFilter(),
      Row(children: [IconButton(onPressed: () => move(-1), icon: const Icon(Icons.chevron_left)), Expanded(child: Text(DateFormat('MMMM yyyy').format(anchor), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))), IconButton(onPressed: () => move(1), icon: const Icon(Icons.chevron_right)), TextButton(onPressed: () => setState(() => _v3Date = DateTime.now()), child: const Text('Today'))]),
      if (_v3Calendar != 'Day') _card([
        Row(children: [for (final day in ['M','T','W','T','F','S','S']) Expanded(child: Text(day, textAlign: TextAlign.center, style: const TextStyle(color: _muted)))]),
        for (var w = 0; w < count ~/ 7; w++) Row(children: [for (var i = 0; i < 7; i++) Expanded(child: _v3CalendarCell(start.add(Duration(days: w * 7 + i)), anchor, onDay(start.add(Duration(days: w * 7 + i))).length))]),
      ]),
      _section(DateFormat('EEEE, d MMM').format(anchor)),
      if (rows.isEmpty) _empty('No appointments', 'No bookings match this date and doctor.'),
      if (_v3Calendar == 'Day') ...[
        for (var hour = 0; hour < 24; hour++)
          if ((hour >= 8 && hour <= 20) || rows.any((r) => int.tryParse((r['time'] ?? '').split(':').first) == hour)) ...[
            Text('${hour.toString().padLeft(2,'0')}:00', style: const TextStyle(color: _muted)),
            for (final r in rows.where((r) => int.tryParse((r['time'] ?? '').split(':').first) == hour)) _bookingCard(r),
            const Divider(color: _line),
          ],
        for (final r in rows.where((r) => int.tryParse((r['time'] ?? '').split(':').first) == null)) _bookingCard(r),
      ] else for (final r in rows) _bookingCard(r),
      _button('View appointments', () => _go('Bookings', day: ClinicData.day(anchor), filter: 'All'), outline: true),
    ];
  }
  Widget _v3CalendarCell(DateTime day, DateTime anchor, int count) {
    final selected = ClinicData.day(day) == ClinicData.day(anchor);
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: _v3DayCircle(day, selected, count, () => setState(() => _v3Date = day)));
  }
  List<Widget> _v3Customers() {
    final groups = <String, List<ClinicRow>>{};
    for (final r in _patients) {
      final phone = (r['phone'] ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
      final key = '${r['owner']?.trim().toLowerCase()}|$phone';
      groups.putIfAbsent(key, () => []).add(r);
    }
    return [_heading('Customer directory', 'Owners and their linked patients'), _search('Search owner, phone or pet'),
      for (final group in groups.values.where((g) => g.any(_matches))) _card([
        _section(group.first['owner'] ?? 'Owner'), Text(group.first['phone'] ?? ''),
        for (final r in group) _tile(Icons.pets, r['name'] ?? 'Patient', '${_visits.where((v) => v['patientId'] == r['id']).length} visits', () => _go('Patient details', id: r['id'])),
      ]),
      if (!groups.values.any((g) => g.any(_matches))) _empty('No customers', 'Matching patient owners appear here.'),
    ];
  }
  List<Widget> _v3Reports() => [_heading('Medical reports', 'Finalized reports from veterinarians'), _search('Search report or diagnosis'),
    for (final r in _branch.rows('reports').where((r) => r['status'] == 'Final' && (_matches(r) || _name('patients', r['patientId']).toLowerCase().contains(_query.toLowerCase())))) ...[
      _section(_name('patients', r['patientId'])), _reportCard(r),
      _button('Open visit', () => _go('Visit details', id: r['bookingId']), outline: true),
    ],
    if (!_branch.rows('reports').any((r) => r['status'] == 'Final')) _empty('No final reports', 'Reports appear after veterinarian finalization.'),
  ];
  bool _v3Expiring(ClinicRow r) {
    final expiry = DateTime.tryParse(r['expiry'] ?? '');
    return expiry != null && !_branch.expired(r) && !expiry.isAfter(DateTime.now().add(const Duration(days: 30)));
  }
  bool _v3StockMatches(ClinicRow r) => _matches(r) && (switch (_v3Stock) {
    'Low stock' => _branch.low(r), 'Expired' => _branch.expired(r), 'Expiring soon' => _v3Expiring(r), 'Out of stock' => ClinicData.amount(r, 'quantity') == 0, _ => true,
  });
  bool _v3InPeriod(String? value) {
    if (_v3Period == 'All') return true;
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = _v3Period == 'Today' ? today : _v3Period == 'Last 7 days' ? today.subtract(const Duration(days: 6)) : DateTime(now.year, now.month);
    return !date.isBefore(start) && date.isBefore(today.add(const Duration(days: 1)));
  }
  List<Widget> _v3Permissions() => [_heading('Staff permissions', 'Existing local role rules'), _card([
    _section('Manager'), const Text('Bookings, check-in, billing, team, stock, shop and final report viewing.'),
    _section('Veterinarian'), const Text('Assigned visits, consultation and authored medical reports.'),
    _button('Manage team', () => _go('Team')), _button('Activity log', () => _go('Activity'), outline: true),
    const Text('Local prototype only. Server authorization is not implemented.'),
  ])];
  List<Widget> _v3More() => [
    _heading('Workspace', 'Manage your clinic and account'),
    _section('Clinical operations'), _card([
      _tile(Icons.monitor_heart_outlined, 'Live clinic', 'Queue and visit progress', () => _go('Live clinic')),
      _tile(Icons.calendar_today, 'Calendar', 'Doctor appointments by date', () => _go('Calendar')),
      _tile(Icons.group_outlined, 'Customers', 'Owners and linked patients', () => _go('Customers')),
      _tile(Icons.description_outlined, 'Medical reports', 'Finalized visit records', () => _go('Medical reports')),
      _tile(Icons.history, 'Visit history', 'Closed appointments', () => _go('History')),
    ]),
    _section('Business management'), _card([
      _tile(Icons.shopping_bag_outlined, 'Clinic shop', 'Products and orders', () => _ManagerShop(this)._openShop()),
      _tile(Icons.inventory_2_outlined, 'Inventory', 'Stock and expiry alerts', () => _go('Inventory')),
      _tile(Icons.receipt_long, 'Billing & revenue', 'Invoices and payments', () => _go('Billing')),
      _tile(Icons.bar_chart, 'Analytics', 'Clinic performance', () => _go('Analytics')),
    ]),
    _section('Staff management'), _card([
      _tile(Icons.group_outlined, 'Veterinary team', 'Doctors and invitations', () => _go('Team')),
      _tile(Icons.event_busy, 'Leave', 'Review leave requests', () => _go('Leave')),
      _tile(Icons.lock_outline, 'Staff permissions', 'Local role access', () => _go('Staff permissions')),
      _tile(Icons.history, 'Activity log', 'Recorded clinic actions', () => _go('Activity')),
    ]),
    _section('Clinic settings'), _card([
      _tile(Icons.medical_services_outlined, 'Clinic profile', 'Public details and photos', () => _go('Profile')),
      _tile(Icons.list_alt, 'Services & prices', 'Service catalog', () => _go('Services')),
      _tile(Icons.access_time, 'Working hours', 'Clinic schedule', () => _go('Working hours')),
      _tile(Icons.star_border, 'Reviews', 'Client feedback', () => _go('Reviews')),
    ]),
    _section('Account'), _button('Switch account', widget.onExit, outline: true),
  ];
}
