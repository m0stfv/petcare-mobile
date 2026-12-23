import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart' as fw show PopScope, PageView, PageController, MediaQuery;
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/widgets/petcare_glass_dock.dart';
import 'clinic_application.dart';
import 'clinic_data.dart';
import '../owner/owner_session.dart';

part 'clinic_owner_portal.dart';
part 'clinic_shop.dart';
part 'clinic_public_profile.dart';
part 'clinic_smart_dashboard.dart';
part 'clinic_v3.dart';

const _rust = Color(0xFFBE462D);
const _ink = Color(0xFF30241F);
const _muted = Color(0xFF78655D);
const _bg = Color(0xFFFAF8F5);
const _peach = Color(0xFFFCECE4);
const _line = Color(0xFFECDDD5);
const _green = Color(0xFF387353);

class ClinicOperations extends StatefulWidget {
  const ClinicOperations({
    super.key,
    required this.application,
    required this.identity,
    required this.onExit,
  });
  final ClinicApplication application;
  final String identity;
  final VoidCallback onExit;
  @override
  State<ClinicOperations> createState() => _ClinicOperationsState();
}

class _ClinicOperationsState extends State<ClinicOperations> {
  ClinicData? _data;
  String? _branchId;
  String _page = 'Home', _query = '', _filter = 'Active', _error = '';
  String? _detailId, _bookingDay;
  String _v3Doctor = '', _v3Period = 'All', _v3Stock = 'All';
  DateTime _v3Date = DateTime.now();
  String _v3Calendar = 'Week';
  String _patientSpecies = 'All';
  DateTime _bookingWeek = DateTime.now();
  bool _busy = false;
  bool get _manager => widget.application.role == ClinicRole.manager;
  String get _email =>
      ClinicData.emailKey(widget.application.fields['email'] ?? '');
  ClinicBranch get _branch => _data!.branches[_branchId]!;
  ClinicRow? get _member => _branch
      .rows('team')
      .where((r) => r['email'] == _email && r['status'] == 'Active')
      .firstOrNull;
  String get _doctorId => _manager ? '' : _member?['id'] ?? '';
  bool get _hasBranch =>
      _branchId != null &&
      _data?.branches.containsKey(_branchId) == true &&
      (_manager || _member != null);
  List<ClinicRow> get _visits =>
      _branch
          .rows('bookings')
          .where((r) => _manager || r['doctorId'] == _doctorId)
          .toList()
        ..sort(
          (a, b) => '${a['date']} ${a['time']}'.compareTo(
            '${b['date']} ${b['time']}',
          ),
        );
  List<ClinicRow> get _patients => _branch
      .rows('patients')
      .where((r) => _manager || _visits.any((v) => v['patientId'] == r['id']))
      .toList();
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final data = await ClinicData.load();
      if (_manager) {
        data.ensureBranch(widget.identity, widget.application);
        await data.save();
      }
      if (!mounted) return;
      setState(() {
        _data = data;
        _branchId = _manager ? widget.identity : null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not load clinic data. Your saved records have not been reset.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _commit(void Function(ClinicData data) action) async {
    if (_busy || _data == null) {
      throw StateError('Please wait for the workspace.');
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final next = await ClinicData.load();
      final oldLogs = next.branches[_branchId]?.rows('activity').length ?? 0;
      action(next);
      final logs = next.branches[_branchId]?.rows('activity');
      if (logs != null) {
        for (final row in logs.skip(oldLogs)) {
          row['actor'] = widget.application.displayName;
          row['role'] = _manager ? 'Manager' : 'Veterinarian';
        }
      }
      await next.save();
      if (mounted) setState(() => _data = next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _act(void Function(ClinicData data) action) async {
    try {
      await _commit(action);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  static String _message(Object e) => e is FormatException
      ? e.message
      : e is StateError
      ? e.message
      : 'Could not save. Please try again.';
  void _go(String page, {String? id, String? day, String filter = 'Active'}) => setState(() {
    _page = page;
    _detailId = id;
    _query = '';
    _filter = filter;
    _bookingDay = day;
    _bookingWeek = DateTime.tryParse(day ?? '') ?? DateTime.now();
    _error = '';
  });
  void _back() {
    if (_busy) return;
    if (_page != 'Home') {
      _go('Home');
    } else if (!_manager && _branchId != null) {
      setState(() => _branchId = null);
    } else {
      widget.onExit();
    }
  }

  String _name(String table, String? id) => id == null
      ? 'Not assigned'
      : _branch.find(table, id)['name'] ?? 'Unknown';
  String _money(int n) => 'EGP $n';
  int _sum(Iterable<ClinicRow> rows, String key) =>
      rows.fold(0, (n, r) => n + ClinicData.amount(r, key));
  bool _matches(ClinicRow r) =>
      _query.isEmpty ||
      r.values.any((v) => v.toLowerCase().contains(_query.toLowerCase()));
  Future<void> _form(
    String title,
    List<_Field> fields,
    Future<void> Function(ClinicRow) save, {
    ClinicRow? initial,
    bool attachment = false,
    String? secondaryLabel,
    Future<void> Function(ClinicRow)? secondary,
    List<String> Function(ClinicRow)? slotOptions,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ClinicForm(
          title: title,
          fields: fields,
          initial: initial ?? {},
          save: save,
          attachment: attachment,
          secondaryLabel: secondaryLabel,
          secondary: secondary,
          slotOptions: slotOptions,
        ),
      ),
    );
  }

  Widget _button(String text, VoidCallback action, {bool outline = false}) =>
      outline
      ? OutlinedButton(onPressed: _busy ? null : action, child: Text(text))
      : FilledButton(onPressed: _busy ? null : action, child: Text(text));
  Widget _heading(String title, [String? subtitle]) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: _muted, height: 1.4)),
        ],
      ],
    ),
  );
  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 10),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
    ),
  );
  Widget _card(List<Widget> children, {Color color = Colors.white}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
  Widget _tile(
    IconData icon,
    String title,
    String subtitle, [
    VoidCallback? tap,
  ]) => InkWell(
    onTap: _busy ? null : tap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: _peach,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: _rust, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (tap != null) const Icon(Icons.chevron_right, color: _rust),
        ],
      ),
    ),
  );
  Widget _empty(
    String title,
    String text, {
    VoidCallback? action,
    String label = 'Get started',
  }) => _card([
    const Icon(Icons.inbox_outlined, size: 36, color: _rust),
    const SizedBox(height: 10),
    Text(
      title,
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 5),
    Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: _muted),
    ),
    if (action != null) ...[const SizedBox(height: 12), _button(label, action)],
  ]);
  Widget _search(String hint) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: ValueKey('search_$_page'),
      onChanged: (value) => setState(() => _query = value),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: hint,
      ),
    ),
  );
  Widget _tag(String text, {Color color = _rust}) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _peach,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    ),
  );
  Widget _metric(String label, String value, IconData icon, VoidCallback tap) =>
      Expanded(
        child: InkWell(
          onTap: tap,
          child: _card([
            Icon(icon, color: _rust),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
          ]),
        ),
      );
  Widget _nav() {
    final labels = _manager
        ? ['Home', 'Bookings', 'Patients', 'Team', 'More']
        : ['Home', 'Schedule', 'Patients', 'History', 'More'];
    final icons = _manager
        ? [
            Icons.home_outlined,
            Icons.calendar_today,
            Icons.pets,
            Icons.group_outlined,
            Icons.menu,
          ]
        : [
            Icons.home_outlined,
            Icons.calendar_today,
            Icons.pets,
            Icons.history,
            Icons.menu,
          ];
    final direct = labels.indexOf(_page);
    final selected = direct >= 0 ? direct : switch (_page) {
      'Calendar' || 'Visit details' || 'History' => 1,
      'Patient details' || 'Patient links' => 2,
      'Leave' => 3,
      'Attention' || 'Stock alerts' || 'Search' => 0,
      _ => 4,
    };
    return PetCareGlassDock(
      selected: selected,
      onSelect: _busy ? null : (i) => _go(labels[i]),
      icons: icons,
      labels: labels,
      keyPrefix: 'clinic',
      tabKeys: [for (final label in labels) ValueKey('clinic_nav_$label')],
    );
  }

  @override
  Widget build(BuildContext context) => fw.PopScope(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _busy ? null : _back,
          icon: const Icon(Icons.arrow_back),
        ),
        title: _manager && _hasBranch && _page == 'Home'
            ? Row(children: [
                SizedBox(width: 38, height: 38, child: _clinicImage(ClinicPublicDetails.photo(_branch, 'logo'), height: 38, icon: Icons.pets)),
                const SizedBox(width: 9),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(_branch.profile['branchName'] ?? 'Clinic', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, color: _ink, fontWeight: FontWeight.w800)),
                  const Text('Clinic dashboard', style: TextStyle(fontSize: 11, color: _muted)),
                ])),
              ])
            : Text(
          _page == 'Home'
              ? (_manager ? 'Clinic dashboard' : 'Veterinarian dashboard')
              : _page,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (_manager && _hasBranch && _page == 'Home')
            IconButton(tooltip: 'Clinic profile', onPressed: _busy ? null : () => _go('Profile'), icon: const Icon(Icons.person_outline)),
          if (_hasBranch)
            IconButton(
              tooltip: 'Activity',
              onPressed: _busy ? null : () => _go('Activity'),
              icon: const Icon(Icons.notifications_outlined),
            ),
        ],
      ),
      body: _hasBranch ? PetCareDockLayout(
        resetToken: _page,
        navigation: _nav(),
        content: _clinicBody(),
      ) : _clinicBody(),
    ),
  );

  Widget _clinicBody() => SafeArea(
        bottom: !_hasBranch,
        child: ListView(
          key: ValueKey('clinic_$_page-$_branchId-$_detailId'),
          padding: EdgeInsets.fromLTRB(16, 12, 16, _hasBranch ? 122 + fw.MediaQuery.paddingOf(context).bottom : 24),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error.isNotEmpty)
              _card([
                Text(_error, style: const TextStyle(color: Color(0xFFBA1A1A))),
              ]),
            if (_data == null) ...[
              if (!_busy) _button('Retry', _load),
            ] else if (!_hasBranch)
              ..._memberships()
            else
              ..._content(),
          ],
        ),
      );
  List<Widget> _content() => switch (_page) {
    'Live clinic' => _manager ? _v3Live() : _home(),
    'Calendar' => _manager ? _v3CalendarPage() : _home(),
    'Customers' => _manager ? _v3Customers() : _home(),
    'Medical reports' => _manager ? _v3Reports() : _home(),
    'Staff permissions' => _manager ? _v3Permissions() : _home(),
    'Home' => _manager ? _SmartManagerDashboard(this)._managerHome() : _home(),
    'Attention' => _manager ? _SmartManagerDashboard(this)._attentionPage() : _home(),
    'Stock alerts' => _manager ? _SmartManagerDashboard(this)._stockAlertsPage() : _home(),
    'Search' => _manager ? _SmartManagerDashboard(this)._clinicSearchPage() : _home(),
    'Bookings' || 'Schedule' || 'History' => _bookings(),
    'Patients' => _patientList(),
    'Patient details' => _patientDetails(),
    'Patient links' => _patientLinks(),
    'Team' => _team(),
    'Services' => _services(),
    'Inventory' => _inventory(),
    'Billing' => _billing(),
    'Profile' => _profile(),
    'Working hours' => _hours(),
    'Leave' => _leave(),
    'Activity' => _activity(),
    'Analytics' => _analytics(),
    'Reviews' => _reviews(),
    'Visit details' => _visit(),
    'More' => _more(),
    _ => _home(),
  };
  List<Widget> _home() {
    final today = ClinicData.day(DateTime.now());
    final visits = _visits.where((r) => r['date'] == today).toList();
    final pending = _visits.where((r) => r['status'] == 'Pending').length;
    final waiting = visits.where((r) => r['status'] == 'Checked in').length;
    final completed = visits.where((r) => r['status'] == 'Completed').length;
    final revenue = _sum(
      _branch.rows('payments').where((r) => r['date'] == today),
      'amount',
    );
    final upcoming = _visits
        .where(
          (r) =>
              !ClinicData.terminal.contains(r['status']) &&
              r['date']!.compareTo(today) >= 0,
        )
        .take(4);
    return [
      _tag('DEMO APPROVED'),
      const SizedBox(height: 12),
      _heading(
        'Hello, ${widget.application.fields['name'] ?? 'there'}',
        '${_branch.profile['branchName']}  ·  $today',
      ),
      _card([
        const Text(
          "Today's overview",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${visits.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'Appointments',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _manager ? _money(revenue) : '$completed',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _manager ? 'Collected today' : 'Completed',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(
          value: visits.isEmpty ? 0 : completed / visits.length,
          backgroundColor: const Color(0xFFC97966),
          color: Colors.white,
        ),
        const SizedBox(height: 6),
        Text(
          '$completed of ${visits.length} completed',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ], color: _rust),
      Row(
        children: [
          _metric(
            'Pending requests',
            '$pending',
            Icons.calendar_today,
            () => _go(_manager ? 'Bookings' : 'Schedule'),
          ),
          const SizedBox(width: 10),
          _metric(
            'Waiting patients',
            '$waiting',
            Icons.pets,
            () => _go(_manager ? 'Bookings' : 'Schedule'),
          ),
        ],
      ),
      if (_manager)
        Row(
          children: [
            _metric(
              'Active doctors',
              '${_branch.rows('team').where((r) => r['status'] == 'Active').length}',
              Icons.group_outlined,
              () => _go('Team'),
            ),
            const SizedBox(width: 10),
            _metric(
              'Stock alerts',
              '${_branch.rows('inventory').where((r) => _branch.low(r) || _branch.expired(r)).length}',
              Icons.inventory_2_outlined,
              () => _go('Inventory'),
            ),
          ],
        ),
      if (_manager)
        _card([
          _clinicImage(
            ClinicPublicDetails.photo(_branch, 'cover'),
            height: 120,
            icon: Icons.medical_services_outlined,
          ),
          _tile(
            Icons.info_outline,
            'Clinic profile',
            'Manage photos and public information',
            () => _go('Profile'),
          ),
          const Divider(color: _line),
          _tile(
            Icons.shopping_bag_outlined,
            'Clinic shop',
            '${_branch.rows(ClinicShop.orders).where((r) => r['status'] == 'Pending').length} pending orders',
            () => _ManagerShop(this)._openShop(),
          ),
        ]),
      _section('Quick actions'),
      _card([
        if (_manager) ...[
          _tile(
            Icons.calendar_today,
            'New booking',
            'Create an appointment',
            _newBooking,
          ),
          const Divider(color: _line),
          _tile(
            Icons.pets,
            'Walk-in visit',
            'Register an arrival without an online booking',
            () => _newBooking(walkIn: true),
          ),
          const Divider(color: _line),
          _tile(
            Icons.person_add_outlined,
            'Add patient',
            'Register a local patient',
            () => _editPatient(),
          ),
          const Divider(color: _line),
          _tile(
            Icons.group_outlined,
            'Invite veterinarian',
            'Manage your team',
            () => _invite(),
          ),
        ] else ...[
          _tile(
            Icons.calendar_today,
            'My schedule',
            'Review assigned appointments',
            () => _go('Schedule'),
          ),
          const Divider(color: _line),
          _tile(
            Icons.event_busy,
            'Request leave',
            'Request time off',
            () => _editLeave(),
          ),
        ],
      ]),
      _section('Upcoming visits'),
      if (upcoming.isEmpty)
        _empty(
          'No upcoming visits',
          'Appointments will appear here when scheduled.',
        )
      else
        for (final r in upcoming) _bookingCard(r),
      const Text(
        'Local preview · Use fictional patient information only.',
        style: TextStyle(color: _muted, fontSize: 12),
      ),
    ];
  }

  List<Widget> _memberships() {
    if (_manager) {
      return [
        _empty(
          'Workspace unavailable',
          'Return to role selection and try again.',
          action: widget.onExit,
          label: 'Switch account',
        ),
      ];
    }
    final data = _data!;
    return [
      _heading(
        'Your clinic memberships',
        'Accept an invitation or request to join an approved local branch.',
      ),
      _tag('DEMO APPROVED'),
      const SizedBox(height: 12),
      if (data.branches.isEmpty)
        _empty(
          'No local branches',
          'Register a clinic manager workspace on this device first.',
        ),
      for (final entry in data.branches.entries) ...[
        _card([
          _tile(
            Icons.business,
            entry.value.profile['branchName'] ?? 'Clinic',
            entry.value.profile['address'] ?? '',
          ),
          for (final r
              in entry.value
                  .rows('team')
                  .where(
                    (r) => r['email'] == _email && r['status'] != 'Ended',
                  )) ...[
            _tag(r['status']!),
            if (r['status'] == 'Active')
              _button(
                'Open clinic',
                () => setState(() {
                  _branchId = entry.key;
                  _page = 'Home';
                  _error = '';
                }),
              ),
            if (r['status'] == 'Invited')
              _button(
                'Accept invitation',
                () => _act(
                  (d) => d.branches[entry.key]!.membership(
                    r['id']!,
                    'Active',
                    manager: false,
                    email: _email,
                  ),
                ),
              ),
            if (r['status'] != 'Active')
              _button(
                r['status'] == 'Invited'
                    ? 'Decline invitation'
                    : 'Withdraw request',
                () => _act(
                  (d) => d.branches[entry.key]!.membership(
                    r['id']!,
                    'Ended',
                    manager: false,
                    email: _email,
                  ),
                ),
                outline: true,
              ),
          ],
          if (entry.value
              .rows('team')
              .any((r) => r['email'] == _email && r['status'] == 'Ended'))
            _button(
              'Past authored reports',
              () => _pastReports(entry.value),
              outline: true,
            ),
          if (!entry.value
              .rows('team')
              .any((r) => r['email'] == _email && r['status'] != 'Ended'))
            _button(
              'Request to join',
              () => _act(
                (d) => d.branches[entry.key]!.invite({
                  'name': widget.application.displayName,
                  'email': _email,
                  'specialty': widget.application.fields['specialty'] ?? '',
                }, request: true),
              ),
            ),
        ]),
      ],
      _button('Switch account', widget.onExit, outline: true),
    ];
  }

  void _pastReports(ClinicBranch branch) {
    final ids = branch
        .rows('team')
        .where((r) => r['email'] == _email && r['status'] == 'Ended')
        .map((r) => r['id'])
        .toSet();
    final reports = branch
        .rows('reports')
        .where((r) => ids.contains(r['doctorId']) && r['status'] == 'Final')
        .toList();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(title: const Text('Past authored reports')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (reports.isEmpty)
                  _empty(
                    'No past reports',
                    'Final reports you authored will appear here.',
                  ),
                for (final r in reports) ...[
                  _heading(
                    branch.find('patients', r['patientId']!)['name'] ??
                        'Patient',
                  ),
                  _reportCard(r),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bookingCard(ClinicRow r) => _card([
    _tile(
      Icons.pets,
      _manager ? (_branch.find('patients', r['patientId']!)['owner'] ?? 'Owner') : _name('patients', r['patientId']),
      '${_manager ? '${_name('patients', r['patientId'])} · ' : ''}${r['serviceName']} · ${_name('team', r['doctorId'])}\n${r['date']} · ${r['time']} (${r['duration']} min)',
      () => _go('Visit details', id: r['id']),
    ),
    _tag(r['status']!, color: r['status'] == 'Completed' ? _green : _rust),
  ]);
  List<Widget> _bookings() {
    final history = _page == 'History';
    final rows = _visits
        .where(
          (r) =>
              (_bookingDay == null || r['date'] == _bookingDay) &&
              (!_manager || _v3Doctor.isEmpty || r['doctorId'] == _v3Doctor) &&
              (history
                  ? ClinicData.terminal.contains(r['status'])
                  : _filter == 'All' ||
                        (_filter == 'Active'
                            ? !ClinicData.terminal.contains(r['status'])
                            : r['status'] == _filter)) &&
              (_matches(r) ||
                  (_manager && _branch.find('patients', r['patientId']!).values.any((v) => v.toLowerCase().contains(_query.toLowerCase()))) ||
                  _name(
                    'patients',
                    r['patientId'],
                  ).toLowerCase().contains(_query.toLowerCase())),
        )
        .toList();
    return [
      if (_manager && !history) ...[
        _v3Header('Appointments', 'Manage bookings and visits', 'New booking', Icons.add, _newBooking),
        _search('Search owner, phone or pet'),
        Row(children: [Expanded(child: _v3DoctorFilter()), IconButton(tooltip: 'Open calendar', onPressed: () => _go('Calendar'), icon: const Icon(Icons.calendar_today)), IconButton(tooltip: 'Visit history', onPressed: () => _go('History'), icon: const Icon(Icons.history))]),
        _v3Dates(_bookingWeek, (d) => setState(() => _bookingDay = ClinicData.day(d))),
      ] else ...[
        _heading(history ? 'Visit history' : 'My schedule'),
        _search('Search owner, phone or pet'),
      ],
      if (_bookingDay != null) Row(children: [Expanded(child: Text(DateFormat('EEE, d MMM').format(DateTime.parse(_bookingDay!)))), TextButton(onPressed: () => setState(() => _bookingDay = null), child: const Text('All dates'))]),
      if (!history) _v3Chips(['Active', 'Pending', 'Confirmed', 'Checked in', 'In consultation', 'Ready for billing', 'Completed', 'All'], _filter, (v) => setState(() => _filter = v)),
      Text('${rows.length} appointments', style: const TextStyle(color: _muted)),
      const SizedBox(height: 12),
      if (rows.isEmpty)
        _empty(
          'No appointments found',
          'Try another filter or create a new appointment.',
        )
      else
        for (final r in rows) _bookingCard(r),
    ];
  }

  Map<String, String> _options(
    String table, {
    bool Function(ClinicRow)? where,
  }) => {
    for (final r in _branch.rows(table).where(where ?? (_) => true))
      r['id']!:
          '${r['name']}${table == 'inventory'
              ? ' · ${r['batch']} (${r['quantity']} units)'
              : table == 'patients'
              ? ' · ${r['owner']}'
              : table == 'team'
              ? ' · ${r['email']}'
              : ''}',
  };
  void _newBooking({
    ClinicRow? previous,
    String? followup,
    bool walkIn = false,
    String? patientId,
  }) {
    final patients = _options('patients'),
        doctors = _options('team', where: (r) => r['status'] == 'Active'),
        services = _options('services', where: (r) => r['status'] == 'Active');
    if (patients.isEmpty || doctors.isEmpty || services.isEmpty) {
      setState(
        () => _error = 'Add at least one patient, active veterinarian and active service before booking.',
      );
      return;
    }
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _form(
      'New booking',
      [
        _Field('patientId', 'Patient', options: patients),
        _Field('doctorId', 'Veterinarian', options: doctors),
        _Field('serviceId', 'Service', options: services),
        if (walkIn)
          const _Field('date', 'Date (YYYY-MM-DD)')
        else
          _Field(
            'date',
            'Appointment date',
            options: _appointmentDays(followup),
          ),
        const _Field('time', 'Time (HH:MM)'),
        const _Field(
          'source',
          'Booking type',
          options: {
            'Manual': 'Manual booking',
            'Walk-in': 'Walk-in',
            'Demo request': 'Demo request',
          },
        ),
        const _Field('note', 'Reason / notes', lines: 3),
      ],
      (v) => _commit((d) => d.createBooking(_branchId!, v)),
      slotOptions: walkIn
          ? null
          : (v) => _data!.availableSlots(
              _branchId!,
              doctorId: v['doctorId'] ?? '',
              serviceId: v['serviceId'] ?? '',
              dateValue: v['date'] ?? '',
              patientId: v['patientId'] ?? '',
            ),
      initial: {
        'date': followup ?? ClinicData.day(walkIn ? DateTime.now() : tomorrow),
        'time': walkIn ? ClinicData.clock(DateTime.now()) : '',
        'source': walkIn ? 'Walk-in' : 'Manual',
        if (patientId != null) 'patientId': patientId,
        if (previous != null) ...{
          'patientId': previous['patientId']!,
          'doctorId': previous['doctorId']!,
          'serviceId': previous['serviceId']!,
        },
      },
    );
  }

  void _reschedule(ClinicRow r) => _form(
    'Reschedule',
    [
      _Field(
        'doctorId',
        'Veterinarian',
        options: _options('team', where: (v) => v['status'] == 'Active'),
      ),
      const _Field('date', 'Date (YYYY-MM-DD)'),
      const _Field('time', 'Time (HH:MM)'),
      const _Field('rescheduleReason', 'Reason', lines: 2),
    ],
    (v) => _commit((d) {
      ClinicData.requiredText(v, 'rescheduleReason', 'reschedule reason');
      d.reschedule(_branchId!, r['id']!, v);
    }),
    initial: r,
  );
  void _transition(ClinicRow r, String status) {
    if (['Cancelled', 'Rejected', 'No show'].contains(status)) {
      _form(
        status,
        [const _Field('reason', 'Reason', lines: 3)],
        (v) => _commit(
          (d) => d.transition(
            _branchId!,
            r['id']!,
            status,
            manager: _manager,
            doctorId: _doctorId,
            reason: v['reason'] ?? '',
          ),
        ),
      );
    } else {
      _act(
        (d) => d.transition(
          _branchId!,
          r['id']!,
          status,
          manager: _manager,
          doctorId: _doctorId,
        ),
      );
    }
  }

  List<Widget> _visit() {
    final r = _branch.find('bookings', _detailId!);
    if (!_manager && r['doctorId'] != _doctorId) {
      return [_empty('Unavailable', 'This visit is not assigned to you.')];
    }
    final patient = _branch.find('patients', r['patientId']!);
    final report = _branch
        .rows('reports')
        .where((v) => v['bookingId'] == r['id'])
        .firstOrNull;
    final status = r['status'];
    final actions = switch (status) {
      'Pending' => ['Confirmed', 'Rejected', 'Cancelled'],
      'Confirmed' => ['Checked in', 'Cancelled', 'No show'],
      'Checked in' => [if (!_manager) 'In consultation', 'Cancelled'],
      'Ready for billing' => [if (_manager) 'Completed'],
      _ => <String>[],
    };
    return [
      _heading(
        patient['name']!,
        '${patient['species']} · ${patient['breed'] ?? ''}',
      ),
      _card([
        _tag(status!),
        _tile(Icons.person_outline, patient['owner']!, patient['phone']!),
        _tile(
          Icons.calendar_today,
          r['serviceName']!,
          '${r['date']} · ${r['time']}',
        ),
        _tile(
          Icons.medical_services_outlined,
          _name('team', r['doctorId']),
          'Assigned veterinarian',
        ),
        if ((r['note'] ?? '').isNotEmpty) Text('Reason: ${r['note']}'),
        if ((r['reason'] ?? '').isNotEmpty)
          Text('Status reason: ${r['reason']}'),
        if ((patient['allergies'] ?? '').isNotEmpty)
          Text(
            'Allergy alert: ${patient['allergies']}',
            style: const TextStyle(
              color: Color(0xFFBA1A1A),
              fontWeight: FontWeight.w700,
            ),
          ),
      ]),
      if (_manager) _v3Journey(r),
      if (actions.isNotEmpty)
        _card([
          _section('Visit actions'),
          for (final a in actions)
            _button(
              switch (a) {
                'Confirmed' => 'Confirm booking',
                'Checked in' => 'Check in patient',
                'In consultation' => 'Start consultation',
                'Completed' => 'Complete visit',
                _ => a,
              },
              () => _transition(r, a),
              outline: ['Cancelled', 'Rejected', 'No show'].contains(a),
            ),
          if (_manager && ['Pending', 'Confirmed'].contains(status))
            _button('Reschedule', () => _reschedule(r), outline: true),
        ]),
      if (!_manager && status == 'In consultation')
        _button(
          report == null ? 'Write medical report' : 'Continue medical report',
          () => _editReport(r, report),
        ),
      if (report != null && (report['status'] == 'Final' || !_manager))
        _reportCard(report),
      if (_manager && ['Ready for billing', 'Completed'].contains(status))
        _invoice(r),
      if (_manager && status == 'Completed')
        _button(
          'Book follow-up',
          () => _newBooking(
            previous: r,
            followup: (report?['followup'] ?? '').isEmpty
                ? null
                : report!['followup'],
          ),
          outline: true,
        ),
      _button(
        'Back to appointments',
        () => _go(_manager ? 'Bookings' : 'Schedule'),
        outline: true,
      ),
    ];
  }

  Widget _reportCard(ClinicRow r) => _card([
    _section('Medical report · ${r['status']}'),
    for (final entry in const {
      'findings': 'Clinical findings',
      'diagnosis': 'Assessment',
      'weight': 'Weight (kg)',
      'temperature': 'Temperature (°C)',
      'treatment': 'Treatment',
      'prescription': 'Prescription',
      'vaccination': 'Vaccination',
      'lab': 'Lab results',
      'instructions': 'Home instructions',
      'followup': 'Follow-up date',
      'attachmentName': 'Attachment',
    }.entries)
      if ((r[entry.key] ?? '').isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text('${entry.value}: ${r[entry.key]}'),
        ),
    if ((r['attachmentName'] ?? '').isNotEmpty)
      const Text(
        'Attachment copied to private local storage.',
        style: TextStyle(color: _muted, fontSize: 12),
      ),
  ]);
  void _editReport(ClinicRow visit, ClinicRow? report) {
    final fields = [
      const _Field('findings', 'Clinical findings', lines: 3),
      const _Field('diagnosis', 'Assessment / diagnosis', lines: 3),
      const _Field('weight', 'Weight (kg)'),
      const _Field('temperature', 'Temperature (°C)'),
      const _Field('treatment', 'Treatment / procedures', lines: 3),
      const _Field(
        'prescription',
        'Prescription: drug, dose, route, frequency, duration',
        lines: 4,
      ),
      const _Field(
        'vaccination',
        'Vaccination: product, dose, next due date',
        lines: 3,
      ),
      const _Field('lab', 'Lab / imaging results', lines: 3),
      const _Field('instructions', 'Home instructions', lines: 3),
      const _Field('followup', 'Follow-up date (YYYY-MM-DD)'),
      _Field(
        'stockId',
        'Inventory batch actually used',
        options: {
          '': 'None',
          ..._options(
            'inventory',
            where: (r) =>
                !_branch.expired(r) && ClinicData.amount(r, 'quantity') > 0,
          ),
        },
      ),
      const _Field('used', 'Units used (0 for external prescriptions)'),
    ];
    _form(
      'Visit report',
      fields,
      (v) => _commit(
        (d) => d.report(_branchId!, visit['id']!, _doctorId, v, finish: true),
      ),
      initial: {'used': '0', 'stockId': '', ...?report},
      attachment: true,
      secondaryLabel: 'Save draft',
      secondary: (v) => _commit(
        (d) => d.report(_branchId!, visit['id']!, _doctorId, v, finish: false),
      ),
    );
  }

  List<Widget> _patientList() {
    final rows = _patients.where((r) => _matches(r) && (_patientSpecies == 'All' || _v3Species(r) == _patientSpecies)).toList()
      ..sort((a,b) => (a['name'] ?? '').toLowerCase().compareTo((b['name'] ?? '').toLowerCase()));
    final pending = _branch.rows('links').where((r) => r['status'] == 'Pending').length;
    return [
      if (_manager) ...[
        _v3Header('Patient directory', 'Care records and visits', 'Add patient', Icons.add, () => _editPatient()),
        Row(children: [
          _metric('Total patients', '${_patients.length}', Icons.pets, () => setState(() { _patientSpecies = 'All'; _query = ''; })),
          const SizedBox(width: 8),
          _metric('Link requests', '$pending', Icons.link, () => _go('Patient links')),
        ]),
        _tile(Icons.link, 'Patient link requests', 'Verify and connect owner accounts', () => _go('Patient links')),
      ] else _heading('Patients'),
      _search('Search pet, owner or phone'),
      _v3Chips(['All', 'Dogs', 'Cats', 'Others'], _patientSpecies, (v) => setState(() => _patientSpecies = v)),
      _section('Patient directory · ${rows.length}'),
      if (rows.isEmpty) _empty('No patients found', _patients.isEmpty ? 'Register a patient or connect an owner account.' : 'Try another search or species filter.', action: _manager && _patients.isEmpty ? () => _editPatient() : null, label: 'Add patient'),
      for (final r in rows) _card([
        _tile(Icons.pets, r['name'] ?? 'Patient', [r['species'], r['breed'], r['gender'], r['age']].where((v) => v != null && v.isNotEmpty).join(' · '), () => _go('Patient details', id: r['id'])),
        _tile(Icons.person_outline, r['owner'] ?? 'Owner', r['phone'] ?? ''),
        const Divider(color: _line),
        Text(_v3PatientVisits(r), style: const TextStyle(color: _muted, fontSize: 12)),
      ]),
    ];
  }
  void _editPatient([ClinicRow? r]) => _form(
    r == null ? 'Add patient' : 'Edit patient',
    [
      const _Field('name', 'Pet name'),
      _Field(
        'species',
        'Species',
        options: {
          for (final s in (_branch.profile['species'] ?? '').split(', ')) s: s,
        },
      ),
      const _Field('breed', 'Breed'),
      const _Field('age', 'Age'),
      const _Field(
        'gender',
        'Sex',
        options: {'Male': 'Male', 'Female': 'Female', 'Unknown': 'Unknown'},
      ),
      const _Field('owner', 'Owner name'),
      const _Field('phone', 'Owner phone'),
      const _Field('allergies', 'Known allergies', lines: 2),
      const _Field('notes', 'Owner-supplied medical notes', lines: 3),
    ],
    (v) => _commit((d) => d.branches[_branchId]!.savePatient(v, id: r?['id'])),
    initial: r ?? {'gender': 'Unknown'},
  );
  List<Widget> _patientLinks() {
    final rows = _branch.rows('links');
    return [
      _heading(
        'Patient link requests',
        'Verify the owner in person before linking a walk-in record. Historical reports are not automatically shared.',
      ),
      if (rows.isEmpty)
        _empty('No requests', 'Requests from local pet owners appear here.'),
      for (final r in rows)
        _card([
          _tile(
            Icons.person_outline,
            r['owner']!,
            '${r['petName']} · ${r['species']} · ${r['phone']}',
          ),
          _tag(r['status']!),
          if (r['status'] == 'Pending') ...[
            _button('Verify and link', () => _verifyLink(r)),
            _button(
              'Reject',
              () => _act((d) {
                final b = d.branches[_branchId]!;
                b.find('links', r['id']!)['status'] = 'Rejected';
                b.log('Patient link rejected');
              }),
              outline: true,
            ),
          ],
        ]),
    ];
  }

  void _verifyLink(ClinicRow request) {
    final options = _options(
      'patients',
      where: (r) =>
          (r['ownerId'] ?? '').isEmpty &&
          r['phone'] == request['phone'] &&
          r['species'] == request['species'] &&
          r['name']!.toLowerCase() == request['petName']!.toLowerCase(),
    );
    if (options.isEmpty) {
      setState(
        () =>
            _error = 'No matching unlinked patient. Check the request details.',
      );
      return;
    }
    _form(
      'Verify patient link',
      [
        _Field('patientId', 'Matching patient', options: options),
        const _Field(
          'confirm',
          'Type VERIFIED after checking identity and consent',
        ),
      ],
      (v) => _commit((d) {
        if (v['confirm'] != 'VERIFIED') {
          throw const FormatException('Verify identity and type VERIFIED.');
        }
        final b = d.branches[_branchId]!;
        final r = b.find('links', request['id']!);
        final patient = b.find(
          'patients',
          ClinicData.requiredText(v, 'patientId', 'patient'),
        );
        if (r['status'] != 'Pending' ||
            (patient['ownerId'] ?? '').isNotEmpty ||
            patient['phone'] != r['phone'] ||
            patient['species'] != r['species'] ||
            patient['name']!.toLowerCase() != r['petName']!.toLowerCase()) {
          throw StateError('Patient link is no longer available.');
        }
        if (b
            .rows('patients')
            .any(
              (p) =>
                  p['ownerId'] == r['ownerId'] &&
                  p['petLinkId'] == r['petLinkId'],
            )) {
          throw StateError('This pet already has a linked record.');
        }
        patient['ownerId'] = r['ownerId']!;
        patient['petLinkId'] = r['petLinkId']!;
        r['status'] = 'Approved';
        b.log('Walk-in patient linked to local owner');
      }),
    );
  }

  List<Widget> _patientDetails() {
    final r = _branch.find('patients', _detailId!);
    if (!_patients.any((p) => p['id'] == r['id'])) {
      return [_empty('Unavailable', 'No assigned case.')];
    }
    final visits = _visits.where((v) => v['patientId'] == r['id']).toList();
    final reports = _branch.rows('reports').where((v) => v['patientId'] == r['id'] && v['status'] == 'Final' && visits.any((visit) => visit['id'] == v['bookingId'])).toList();
    return [
      _card([
        Center(child: CircleAvatar(radius: 38, backgroundColor: _peach, child: const Icon(Icons.pets, color: _rust, size: 34))),
        const SizedBox(height: 10),
        Center(child: Text(r['name'] ?? 'Patient', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _ink))),
        Center(child: Text('${r['species']} · ${r['breed'] ?? ''}', style: const TextStyle(color: _muted))),
        const Divider(color: _line),
        Text('Age: ${r['age'] ?? 'Unknown'} · ${r['gender'] ?? 'Unknown'}'),
        Text('Weight: ${reports.isEmpty ? 'Not recorded' : (reports.last['weight']?.isNotEmpty == true ? '${reports.last['weight']} kg' : 'Not recorded')}'),
        Text('Allergies: ${(r['allergies'] ?? '').isEmpty ? 'Not recorded' : r['allergies']}'),
      ]),
      _card([_tile(Icons.person_outline, r['owner'] ?? 'Owner', r['phone'] ?? ''), if ((r['notes'] ?? '').isNotEmpty) Text(r['notes']!)]),
      if (_manager) ...[
        _button('New booking', () => _newBooking(patientId: r['id'])),
        _button('Edit patient', () => _editPatient(r), outline: true),
      ],
      _section('Upcoming appointments'),
      if (!visits.any((v) => !ClinicData.terminal.contains(v['status']) && (v['date'] ?? '').compareTo(ClinicData.day(DateTime.now())) >= 0)) const Text('No upcoming appointments', style: TextStyle(color: _muted)),
      for (final v in visits.where((v) => !ClinicData.terminal.contains(v['status']) && (v['date'] ?? '').compareTo(ClinicData.day(DateTime.now())) >= 0)) _bookingCard(v),
      _section('Medical reports'),
      if (reports.isEmpty) _empty('No final reports', 'Finalized clinical records appear here.'),
      for (final report in reports.reversed) _reportCard(report),
      _section('Visit timeline'),
      if (visits.isEmpty) _empty('No visits', 'Create a booking to start the timeline.'),
      for (final v in visits.reversed) _bookingCard(v),
    ];
  }

  List<Widget> _team() => [
    _v3Header('Veterinary team', 'Manage your doctors', 'Invite veterinarian', Icons.person_add, _invite),
    Row(children: [_metric('Active', '${_branch.rows('team').where((r) => r['status'] == 'Active').length}', Icons.medical_services_outlined, () => _go('Team')), const SizedBox(width: 8), _metric('Requests', '${_branch.rows('team').where((r) => r['status'] == 'Requested').length}', Icons.group_outlined, () => _go('Team'))]),
    const SizedBox(height: 10),
    if (_branch.rows('team').isEmpty)
      _empty(
        'No team members',
        'Invite a veterinarian by their professional profile email.',
      ),
    for (final r in _branch.rows('team').where((r) => r['status'] != 'Ended'))
      _card([
        _tile(
          Icons.medical_services_outlined,
          r['name']!,
          '${r['specialty'] ?? ''}\n${r['email']}\n${_visits.where((v) => v['doctorId'] == r['id'] && v['date'] == ClinicData.day(DateTime.now())).length} appointments today',
        ),
        _tag(r['status']!),
        if (r['status'] == 'Requested')
          _button(
            'Approve request',
            () => _act(
              (d) => d.branches[_branchId]!.membership(
                r['id']!,
                'Active',
                manager: true,
                email: _email,
              ),
            ),
          ),
        if (r['status'] == 'Active') ...[
          _button('Working hours', () => _editHours(r), outline: true),
          _button('Service prices', () => _doctorPrices(r), outline: true),
        ],
        _button(
          r['status'] == 'Active'
              ? 'End membership'
              : r['status'] == 'Requested'
              ? 'Reject request'
              : 'Cancel invitation',
          () => _confirmEnd(r),
          outline: true,
        ),
      ]),
    _section('Leave requests'),
    _card([
      _tile(
        Icons.event_busy,
        'Manage leave',
        'Review requests and approved leave',
        () => _go('Leave'),
      ),
    ]),
  ];
  void _doctorPrices(ClinicRow doctor) {
    final options = _options('services');
    if (options.isEmpty) {
      setState(() => _error = 'Add a service first.');
      return;
    }
    _form(
      'Doctor-specific price',
      [
        _Field('serviceId', 'Service', options: options),
        const _Field('price', 'Price (EGP, blank resets to base price)'),
      ],
      (v) => _commit(
        (d) => d.branches[_branchId]!.setDoctorPrice(
          doctor['id']!,
          ClinicData.requiredText(v, 'serviceId', 'service'),
          v['price'] ?? '',
        ),
      ),
    );
  }

  void _invite() => _form(
    'Invite veterinarian',
    [
      const _Field('name', 'Doctor name'),
      const _Field('email', 'Professional email'),
      const _Field('specialty', 'Specialty'),
    ],
    (v) => _commit((d) => d.branches[_branchId]!.invite(v)),
    initial: {'email': ''},
  );
  void _confirmEnd(ClinicRow r) => _form(
    'End or cancel membership',
    [const _Field('confirmation', 'Type END to confirm')],
    (v) => _commit((d) {
      if (v['confirmation'] != 'END') {
        throw const FormatException('Type END to confirm.');
      }
      d.branches[_branchId]!.membership(
        r['id']!,
        'Ended',
        manager: true,
        email: _email,
      );
    }),
  );
  List<Widget> _services() => [
    _heading(
      'Services & prices',
      'Set service duration and base price in EGP.',
    ),
    _button('Add service', () => _editService()),
    const SizedBox(height: 10),
    if (_branch.rows('services').isEmpty)
      _empty(
        'No services',
        'Add a consultation, vaccination or another service.',
      ),
    for (final r in _branch.rows('services'))
      _card([
        _tile(
          Icons.medical_services_outlined,
          r['name']!,
          '${_money(ClinicData.amount(r, 'price'))} · ${r['duration']} min',
          () => _editService(r),
        ),
        _tag(r['status']!),
        _button(
          r['status'] == 'Active' ? 'Deactivate' : 'Activate',
          () => _act((d) {
            final b = d.branches[_branchId]!;
            final row = b.find('services', r['id']!);
            row['status'] = row['status'] == 'Active' ? 'Inactive' : 'Active';
            b.log('Service availability changed');
          }),
          outline: true,
        ),
      ]),
  ];
  void _editService([ClinicRow? r]) => _form(
    r == null ? 'Add service' : 'Edit service',
    [
      const _Field('name', 'Service name'),
      const _Field(
        'category',
        'Service category',
        options: {
          'Consultation': 'Consultation',
          'Vaccination': 'Vaccination',
          'Diagnostics': 'Diagnostics',
          'Laboratory': 'Laboratory',
          'Surgery': 'Surgery',
          'Dental care': 'Dental care',
          'Other': 'Other',
        },
      ),
      const _Field('price', 'Price (whole EGP)'),
      const _Field('duration', 'Duration (minutes)'),
      const _Field('description', 'Description', lines: 3),
    ],
    (v) => _commit((d) => d.branches[_branchId]!.saveService(v, id: r?['id'])),
    initial: {
      'price': '0',
      'duration': '30',
      'category': 'Consultation',
      ...?r,
    },
  );
  List<Widget> _inventory() => [
    _heading('Inventory', 'Track batches, quantities and expiry dates.'),
    _button('Add inventory batch', () => _editStock()),
    const SizedBox(height: 10),
    _search('Search inventory'),
    _v3Chips(['All', 'Low stock', 'Expiring soon', 'Expired', 'Out of stock'], _v3Stock, (v) => setState(() => _v3Stock = v)),
    if (!_branch.rows('inventory').any(_v3StockMatches))
      _empty('No stock found', 'Add medicines, vaccines or supplies.'),
    for (final r in _branch.rows('inventory').where(_v3StockMatches))
      _card([
        _tile(
          Icons.inventory_2_outlined,
          r['name']!,
          '${r['category']} · Batch ${r['batch']}\n${r['quantity']} units · Expiry ${r['expiry']?.isNotEmpty == true ? r['expiry'] : 'Not set'}',
          () => _editStock(r),
        ),
        _tag(
          _branch.expired(r)
              ? 'Expired'
              : _branch.low(r)
              ? 'Low stock'
              : _v3Expiring(r) ? 'Expiring soon' : 'In stock',
          color: _branch.expired(r) || _branch.low(r) ? _rust : _green,
        ),
      ]),
  ];
  void _editStock([ClinicRow? r]) => _form(
    r == null ? 'Add stock batch' : 'Edit stock batch',
    [
      const _Field('name', 'Item name'),
      const _Field(
        'category',
        'Category',
        options: {
          'Medicine': 'Medicine',
          'Vaccine': 'Vaccine',
          'Supply': 'Supply',
        },
      ),
      const _Field('batch', 'Batch number'),
      const _Field('quantity', 'Quantity (units)'),
      const _Field('minimum', 'Low stock threshold'),
      const _Field('price', 'Charge per used unit (EGP)'),
      const _Field('expiry', 'Expiry date (YYYY-MM-DD, optional)'),
    ],
    (v) => _commit((d) => d.branches[_branchId]!.saveStock(v, id: r?['id'])),
    initial:
        r ??
        {'category': 'Medicine', 'quantity': '0', 'minimum': '5', 'price': '0'},
  );
  Widget _invoice(ClinicRow r) {
    final total = ClinicData.amount(r, 'fee'),
        paid = ClinicData.amount(r, 'paid');
    return _card([
      _section('Invoice'),
      Text('Total: ${_money(total)}'),
      Text('Paid: ${_money(paid)}'),
      Text(
        'Outstanding: ${_money(total - paid)}',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      _tag(
        total == paid
            ? 'Paid'
            : paid > 0
            ? 'Partially paid'
            : 'Unpaid',
      ),
      if (total > paid)
        _button(
          'Record payment',
          () => _form(
            'Record payment',
            [
              const _Field('amount', 'Amount (EGP)'),
              const _Field(
                'method',
                'Method',
                options: {'Cash': 'Cash', 'Card at clinic': 'Card at clinic'},
              ),
            ],
            (v) => _commit(
              (d) => d.payment(
                _branchId!,
                r['id']!,
                ClinicData.number(v['amount'], 'Amount', min: 1),
                v['method'] ?? '',
              ),
            ),
            initial: {'amount': '${total - paid}', 'method': 'Cash'},
          ),
        ),
    ]);
  }

  List<Widget> _billing() {
    final rows = _visits.where(
      (r) => ['Ready for billing', 'Completed'].contains(r['status']) && _v3InPeriod(r['date']),
    );
    final total = _sum(rows, 'fee'), paid = _sum(rows, 'paid');
    final commission = rows
        .where((r) => r['status'] == 'Completed')
        .fold<double>(
          0,
          (n, r) =>
              n +
              ClinicData.amount(r, 'paid') *
                  ClinicData.amount(r, 'commission') /
                  100,
        );
    return [
      _heading(
        'Billing & revenue',
        'Local invoices and recorded clinic payments.',
      ),
      _v3Chips(['All', 'Today', 'Last 7 days', 'This month'], _v3Period, (v) => setState(() => _v3Period = v)),
      _card([Text('Completed shop orders: ${_money(_sum(_branch.rows(ClinicShop.orders).where((r) => r['status'] == 'Completed' && _v3InPeriod(r['date'])), 'total'))}'), const Text('Shop totals use order dates; medical totals use visit dates.')]),
      _card([
        Text(
          'Collected: ${_money(paid)}',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _rust,
          ),
        ),
        Text('Outstanding: ${_money(total - paid)}'),
        Text(
          'Demo commission on completed paid visits: EGP ${commission.toStringAsFixed(2)}',
        ),
      ]),
      if (rows.isEmpty)
        _empty('No invoices', 'Finalized reports create an invoice.')
      else
        for (final r in rows) ...[_bookingCard(r), _invoice(r)],
    ];
  }

  List<Widget> _profile() => [
    _heading(_manager ? 'Branch profile' : 'Professional profile'),
    if (_manager) ...[
      _card([
        _clinicImage(
          ClinicPublicDetails.photo(_branch, 'cover'),
          icon: Icons.medical_services_outlined,
        ),
        const SizedBox(height: 12),
        _tile(
          Icons.info_outline,
          _branch.profile['branchName'] ?? 'Clinic',
          '${_branch.profile['governorate']} · ${_branch.profile['address']}',
        ),
        _button('Edit branch profile', _editProfile),
        _button('Preview as Pet Owner', _previewProfile, outline: true),
      ]),
      _card([
        _section('Public information'),
        for (final entry in ClinicPublicDetails.fields.entries)
          if ((_branch.profile[entry.key] ?? '').isNotEmpty)
            _tile(Icons.info_outline, entry.value, _branch.profile[entry.key]!),
        _tile(Icons.pets, 'Accepted animals', _branch.profile['species'] ?? ''),
        _tile(
          Icons.calendar_today,
          'Working hours',
          '${_branch.profile['open']} – ${_branch.profile['close']}',
          () => _go('Working hours'),
        ),
      ]),
    ] else
      _card([
        for (final entry in widget.application.fields.entries)
          _tile(Icons.info_outline, entry.key, entry.value),
        if (_member != null)
          _button('Edit public doctor details', _editDoctorDetails),
      ]),
    _button('Switch account', widget.onExit, outline: true),
  ];
  Future<void> _editProfile() async {
    if (!_manager || _busy) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ClinicProfileEditor(
          branch: _branch,
          save: (values, images) => _commit(
            (d) => ClinicPublicDetails.save(
              d.branches[_branchId]!,
              values,
              images,
            ),
          ),
        ),
      ),
    );
  }

  void _previewProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (previewContext) => Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            title: const Text('Public clinic preview'),
            leading: IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(previewContext).pop(),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [ClinicPublicProfile(branch: _branch, preview: true)],
            ),
          ),
        ),
      ),
    );
  }

  void _editDoctorDetails() {
    final member = _member;
    if (_manager || member == null) return;
    _form(
      'Public doctor details',
      const [
        _Field('specialty', 'Specialty'),
        _Field('experience', 'Years of experience'),
        _Field('bio', 'Professional biography', lines: 3),
      ],
      (v) => _commit((d) {
        final b = d.branches[_branchId]!;
        final row = b.find('team', member['id']!);
        if (row['status'] != 'Active' || row['email'] != _email) {
          throw StateError('Membership unavailable.');
        }
        ClinicData.requiredText(v, 'specialty', 'specialty');
        if ((v['experience'] ?? '').isNotEmpty) {
          ClinicData.number(v['experience'], 'Experience', max: 80);
        }
        row.addAll(v);
        b.log('Doctor public details updated');
      }),
      initial: {
        ...member,
        'specialty':
            member['specialty'] ?? widget.application.fields['specialty'] ?? '',
      },
    );
  }

  List<Widget> _hours() => [
    _heading('Working hours', 'Weekly branch schedule (24-hour time).'),
    _card([
      _tile(
        Icons.calendar_today,
        _branch.profile['days']!,
        '${_branch.profile['open']} – ${_branch.profile['close']}',
      ),
      if (_manager) _button('Edit working hours', () => _editHours()),
    ]),
    if (!_manager && _member != null)
      _card([
        _tile(
          Icons.calendar_today,
          'My schedule',
          '${_member!['days']} · ${_member!['open']} – ${_member!['close']}',
        ),
      ]),
  ];
  void _editHours([ClinicRow? r]) => _form(
    'Working hours',
    [
      const _Field('days', 'Days (Mon,Tue,Wed,Thu,Fri,Sat,Sun)'),
      const _Field('open', 'Opening time (HH:MM)'),
      const _Field('close', 'Closing time (HH:MM)'),
    ],
    (v) => _commit((d) {
      v['days'] = v['days']!.split(',').map((s) => s.trim()).join(',');
      ClinicBranch.validateHours(v);
      final b = d.branches[_branchId]!;
      final target = r == null ? b.profile : b.find('team', r['id']!);
      target.addAll(v);
      for (final booking
          in b
              .rows('bookings')
              .where(
                (b) =>
                    ['Pending', 'Confirmed'].contains(b['status']) &&
                    (r == null || b['doctorId'] == r['id']),
              )) {
        d.validateSlot(
          _branchId!,
          booking,
          ignoreId: booking['id'],
          allowPast: true,
        );
      }
      b.log('Working hours updated');
    }),
    initial: r ?? _branch.profile,
  );
  List<Widget> _leave() => [
    _heading('Leave requests', 'Manage planned time off.'),
    if (!_manager) _button('Request leave', () => _editLeave()),
    if (!_branch.rows('leave').any((r) => _manager || r['email'] == _email))
      _empty('No leave requests', 'Requests will appear here.'),
    for (final r
        in _branch.rows('leave').where((r) => _manager || r['email'] == _email))
      _card([
        _tile(
          Icons.event_busy,
          r['name']!,
          '${r['from']} to ${r['to']}\n${r['reason']}',
        ),
        _tag(r['status']!),
        if (_manager && r['status'] == 'Pending') ...[
          _button(
            'Approve leave',
            () => _act((d) {
              final b = d.branches[_branchId]!;
              final leave = b.find('leave', r['id']!);
              leave['status'] = 'Approved';
              for (final entry in d.branches.entries) {
                for (final visit
                    in entry.value
                        .rows('bookings')
                        .where(
                          (v) =>
                              !ClinicData.terminal.contains(v['status']) &&
                              v['date']!.compareTo(leave['from']!) >= 0 &&
                              v['date']!.compareTo(leave['to']!) <= 0,
                        )) {
                  if (entry.value.find('team', visit['doctorId']!)['email'] ==
                      leave['email']) {
                    throw StateError(
                      'Resolve overlapping appointments before approving leave.',
                    );
                  }
                }
              }
              b.log('Leave approved');
            }),
          ),
          _button(
            'Reject leave',
            () => _act((d) {
              final b = d.branches[_branchId]!;
              b.find('leave', r['id']!)['status'] = 'Rejected';
              b.log('Leave rejected');
            }),
            outline: true,
          ),
        ],
      ]),
  ];
  void _editLeave() => _form(
    'Request leave',
    [
      const _Field('from', 'From (YYYY-MM-DD)'),
      const _Field('to', 'To (YYYY-MM-DD)'),
      const _Field('reason', 'Reason', lines: 3),
    ],
    (v) => _commit((d) {
      final from = ClinicData.date(v['from'] ?? ''),
          to = ClinicData.date(v['to'] ?? '');
      if (to.isBefore(from) ||
          from.isBefore(ClinicData.date(ClinicData.day(DateTime.now())))) {
        throw const FormatException('Choose a valid future date range.');
      }
      ClinicData.requiredText(v, 'reason', 'reason');
      final b = d.branches[_branchId]!;
      b.add('leave', {
        ...v,
        'email': _email,
        'name': widget.application.displayName,
        'status': 'Pending',
      });
      b.log('Leave requested');
    }),
    initial: {
      'from': ClinicData.day(DateTime.now().add(const Duration(days: 1))),
      'to': ClinicData.day(DateTime.now().add(const Duration(days: 1))),
    },
  );
  List<Widget> _activity() => [
    _heading('Activity', 'Local operational updates.'),
    if (!_manager) ...[
      for (final r in _visits.reversed.take(30))
        _card([
          _tile(
            Icons.calendar_today,
            r['status']!,
            '${r['serviceName']} · ${r['date']}',
            () => _go('Visit details', id: r['id']),
          ),
        ]),
      if (_visits.isEmpty)
        _empty('No updates', 'Assigned visits will appear here.'),
    ] else ...[
      if (_branch.rows('activity').isEmpty)
        _empty('No activity', 'Changes will appear here.'),
      for (final r in _branch.rows('activity').reversed.take(100))
        _card([
          _tile(
            Icons.history,
            r['message']!,
            '${r['date']!.replaceFirst('T', ' ').split('.').first} · ${r['actor'] ?? 'Unknown actor'} · ${r['role'] ?? 'Local update'}',
          ),
        ]),
    ],
  ];
  List<Widget> _analytics() {
    final rows = _visits.where((r) => r['status'] == 'Completed').toList();
    return [
      _heading('Performance', 'All completed visits · local data'),
      _card([
        Text(
          '${rows.length} completed visits',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        Text('Collected on completed visits: ${_money(_sum(rows, 'paid'))}'),
      ]),
      _section('By service'),
      for (final service in _branch.rows('services'))
        _card([
          _tile(
            Icons.medical_services_outlined,
            service['name']!,
            '${rows.where((r) => r['serviceId'] == service['id']).length} visits · ${_money(_sum(rows.where((r) => r['serviceId'] == service['id']), 'paid'))}',
          ),
        ]),
      _section('By veterinarian'),
      for (final doctor in _branch.rows('team'))
        _card([
          _tile(
            Icons.person_outline,
            doctor['name']!,
            '${rows.where((r) => r['doctorId'] == doctor['id']).length} visits · ${_money(_sum(rows.where((r) => r['doctorId'] == doctor['id']), 'paid'))}',
          ),
        ]),
    ];
  }

  List<Widget> _reviews() {
    final reviews = _branch
        .rows('reviews')
        .where((r) => _manager || r['doctorId'] == _doctorId);
    return [
      _heading('Reviews', 'Feedback from completed local bookings.'),
      if (reviews.isEmpty)
        _empty(
          'No reviews yet',
          'Pet owners can review a completed local appointment.',
        ),
      for (final r in reviews)
        _card([
          _tile(
            Icons.star_border,
            'Clinic ${r['clinicRating']}/5 · Doctor ${r['doctorRating']}/5',
            _name('team', r['doctorId']),
          ),
          Text(r['comment'] ?? ''),
          if ((r['reply'] ?? '').isNotEmpty)
            Text('Clinic reply: ${r['reply']}'),
          if (_manager)
            _button(
              'Reply',
              () => _form(
                'Reply to review',
                [const _Field('reply', 'Clinic reply', lines: 3)],
                (v) => _commit((d) {
                  final b = d.branches[_branchId]!;
                  b.find('reviews', r['id']!)['reply'] =
                      ClinicData.requiredText(v, 'reply', 'reply');
                  b.log('Review reply saved');
                }),
                initial: r,
              ),
              outline: true,
            ),
        ]),
    ];
  }

  List<Widget> _more() => _manager ? _v3More() : [
    _heading('Workspace', 'Manage your clinic and account.'),
    _card([
      if (_manager) ...[
        _tile(
          Icons.medical_services_outlined,
          'Clinic profile',
          'Photos, public information and preview',
          () => _go('Profile'),
        ),
        const Divider(color: _line),
        _tile(
          Icons.shopping_bag_outlined,
          'Clinic shop',
          'Products, orders and retail stock',
          () => _ManagerShop(this)._openShop(),
        ),
        const Divider(color: _line),
        _tile(
          Icons.medical_services_outlined,
          'Services & prices',
          'Manage your service catalog',
          () => _go('Services'),
        ),
        const Divider(color: _line),
        _tile(
          Icons.inventory_2_outlined,
          'Inventory',
          'Stock and expiry alerts',
          () => _go('Inventory'),
        ),
        const Divider(color: _line),
        _tile(
          Icons.receipt_long,
          'Billing & revenue',
          'Invoices and recorded payments',
          () => _go('Billing'),
        ),
        const Divider(color: _line),
        _tile(
          Icons.bar_chart,
          'Analytics',
          'Service and doctor performance',
          () => _go('Analytics'),
        ),
        const Divider(color: _line),
        _tile(
          Icons.star_border,
          'Reviews',
          'Clinic and doctor feedback',
          () => _go('Reviews'),
        ),
        const Divider(color: _line),
      ],
      _tile(
        Icons.calendar_today,
        'Working hours',
        'Branch and doctor schedule',
        () => _go('Working hours'),
      ),
      const Divider(color: _line),
      _tile(Icons.event_busy, 'Leave', 'Leave requests', () => _go('Leave')),
      const Divider(color: _line),
      _tile(
        Icons.history,
        'Visit history',
        'Completed and closed appointments',
        () => _go('History'),
      ),
      const Divider(color: _line),
      if (!_manager) ...[
        _tile(
          Icons.star_border,
          'My reviews',
          'Feedback on your visits',
          () => _go('Reviews'),
        ),
        const Divider(color: _line),
      ],
      if (!_manager)
        _tile(
          Icons.person_outline,
          'Profile',
          'Workspace information',
          () => _go('Profile'),
        ),
    ]),
    if (!_manager)
      _button(
        'Change clinic',
        () => setState(() {
          _branchId = null;
          _page = 'Home';
        }),
        outline: true,
      ),
    _button('Switch account', widget.onExit, outline: true),
    const Text(
      'Offline demo. No real verification, payment processing or cross-device sharing.',
      style: TextStyle(color: _muted, fontSize: 12),
    ),
  ];
}

Map<String, String> _appointmentDays([String? extra]) {
  final now = DateTime.now();
  return {
    for (var i = 0; i < 14; i++)
      ClinicData.day(now.add(Duration(days: i))): ClinicData.day(
        now.add(Duration(days: i)),
      ),
    if (extra != null && extra.isNotEmpty) extra: extra,
  };
}

class _Field {
  const _Field(this.key, this.label, {this.lines = 1, this.options = const {}});
  final String key, label;
  final int lines;
  final Map<String, String> options;
}

class _ClinicForm extends StatefulWidget {
  const _ClinicForm({
    required this.title,
    required this.fields,
    required this.initial,
    required this.save,
    this.attachment = false,
    this.secondaryLabel,
    this.secondary,
    this.slotOptions,
  });
  final String title;
  final List<_Field> fields;
  final ClinicRow initial;
  final Future<void> Function(ClinicRow) save;
  final bool attachment;
  final String? secondaryLabel;
  final Future<void> Function(ClinicRow)? secondary;
  final List<String> Function(ClinicRow)? slotOptions;
  @override
  State<_ClinicForm> createState() => _ClinicFormState();
}

class _ClinicFormState extends State<_ClinicForm> {
  final _controllers = <String, TextEditingController>{};
  final _values = <String, String>{};
  bool _busy = false;
  String _error = '';
  String? _newFile;
  bool _saved = false;
  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      final value = widget.initial[f.key] ?? '';
      if (f.options.isEmpty &&
          !(f.key == 'time' && widget.slotOptions != null)) {
        _controllers[f.key] = TextEditingController(text: value);
      } else {
        _values[f.key] = value;
      }
    }
    if (widget.attachment) {
      _values['attachmentName'] = widget.initial['attachmentName'] ?? '';
      _values['attachmentPath'] = widget.initial['attachmentPath'] ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    if (!_saved && _newFile != null) {
      try {
        File(_newFile!).deleteSync();
      } catch (_) {
        /* Best effort cleanup. */
      }
    }
    super.dispose();
  }

  Future<void> _attach() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Medical documents',
            extensions: ['pdf', 'jpg', 'jpeg', 'png'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final ext = file.name.split('.').last.toLowerCase();
      if (!['pdf', 'jpg', 'jpeg', 'png'].contains(ext)) {
        throw const FormatException('Select a PDF, JPG or PNG.');
      }
      final length = await file.length();
      if (length <= 0 || length > 10 * 1024 * 1024) {
        throw const FormatException('Select a non-empty file up to 10 MB.');
      }
      final dir = await getApplicationSupportDirectory();
      final target = File(
        '${dir.path}/clinic-report-${ClinicData.newId()}.$ext',
      );
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
        throw const FormatException('Invalid attachment size.');
      }
      await target.writeAsBytes(bytes, flush: true);
      if (!mounted) {
        await target.delete();
        return;
      }
      if (_newFile != null) {
        try {
          await File(_newFile!).delete();
        } catch (_) {
          /* Best effort cleanup. */
        }
      }
      setState(() {
        _newFile = target.path;
        _values['attachmentName'] = file.name;
        _values['attachmentPath'] = target.path;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  ClinicRow get _current => {
    ..._values,
    for (final e in _controllers.entries) e.key: e.value.text.trim(),
  };
  void _selectOption(String key, String value) => setState(() {
    _values[key] = value;
    if (widget.slotOptions != null &&
        ['doctorId', 'serviceId', 'date', 'patientId', 'pet'].contains(key)) {
      _values['time'] = '';
    }
  });
  Widget _slotPicker() {
    final slots = widget.slotOptions!(_current);
    return slots.isEmpty
        ? const Text(
            'No available times. Select a service, doctor and date, or try another day.',
            style: TextStyle(color: _muted),
          )
        : Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final time in slots)
                ChoiceChip(
                  label: Text(time),
                  selected: _values['time'] == time,
                  onSelected: _busy ? null : (_) => _selectOption('time', time),
                ),
            ],
          );
  }

  Future<void> _save(Future<void> Function(ClinicRow) action) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      if (widget.slotOptions != null &&
          !widget.slotOptions!(_current).contains(_values['time'])) {
        throw StateError('Choose an available appointment time.');
      }
      await action(_current);
      _saved = true;
      if (mounted) {
        setState(() => _busy = false);
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => fw.PopScope(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: Text(widget.title),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            for (final f in widget.fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (f.key == 'time' && widget.slotOptions != null)
                      _slotPicker()
                    else if (f.options.isEmpty)
                      TextField(
                        key: ValueKey('clinic_op_${f.key}'),
                        controller: _controllers[f.key],
                        enabled: !_busy,
                        maxLines: f.lines,
                        decoration: InputDecoration(hintText: f.label),
                      )
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final entry in f.options.entries)
                            ChoiceChip(
                              label: Text(entry.value),
                              selected: _values[f.key] == entry.key,
                              onSelected: _busy
                                  ? null
                                  : (_) => _selectOption(f.key, entry.key),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            if (widget.attachment) ...[
              OutlinedButton(
                onPressed: _busy ? null : _attach,
                child: Text(
                  (_values['attachmentName'] ?? '').isEmpty
                      ? 'Attach medical document'
                      : 'Replace attachment',
                ),
              ),
              Text(
                _values['attachmentName'] ?? '',
                style: const TextStyle(color: _muted),
              ),
            ],
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _error,
                  style: const TextStyle(color: Color(0xFFBA1A1A)),
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: _busy ? null : () => _save(widget.save),
              child: Text(
                widget.secondary == null ? 'Save' : 'Finalize report',
              ),
            ),
            if (widget.secondary != null)
              OutlinedButton(
                onPressed: _busy ? null : () => _save(widget.secondary!),
                child: Text(widget.secondaryLabel ?? 'Save draft'),
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    ),
  );
}
