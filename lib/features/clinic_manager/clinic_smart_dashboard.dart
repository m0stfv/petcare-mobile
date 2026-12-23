part of 'clinic_operations.dart';

// Smart Operations V2: manager-only presentation of the existing local data.
// No synthetic records or changes to the local persistence format.
class _SmartSlide {
  const _SmartSlide(
    this.label,
    this.title,
    this.description,
    this.action,
    this.icon,
    this.background,
    this.accent,
    this.onTap,
  );
  final String label, title, description, action;
  final IconData icon;
  final Color background, accent;
  final VoidCallback? onTap;
}

class _SmartCarousel extends StatefulWidget {
  const _SmartCarousel({required this.slides});
  final List<_SmartSlide> slides;
  @override
  State<_SmartCarousel> createState() => _SmartCarouselState();
}

class _SmartCarouselState extends State<_SmartCarousel> {
  final _controller = fw.PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(int index) {
    if (!_controller.hasClients || index < 0 || index >= widget.slides.length) {
      return;
    }
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = fw.MediaQuery.textScalerOf(context).scale(14) / 14;
    return Column(
      children: [
        SizedBox(
          height: (230 + (scale - 1).clamp(0.0, 2.0) * 180).toDouble(),
          child: fw.PageView.builder(
            key: const ValueKey('clinic_smart_carousel'),
            controller: _controller,
            itemCount: widget.slides.length,
            onPageChanged: (value) => setState(() => _index = value),
            itemBuilder: (context, index) {
              final slide = widget.slides[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: slide.background,
                  border: Border.all(
                    color: slide.accent.withValues(alpha: .18),
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            slide.label,
                            style: TextStyle(
                              color: slide.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(slide.icon, color: slide.accent, size: 23),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      slide.title,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          slide.description,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                    FilledButton(
                      key: ValueKey('clinic_smart_action_$index'),
                      style: FilledButton.styleFrom(
                        backgroundColor: slide.accent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: slide.onTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text(slide.action)),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous overview card',
              onPressed: _index == 0 ? null : () => _show(_index - 1),
              icon: const Icon(Icons.chevron_left, size: 20),
            ),
            for (var i = 0; i < widget.slides.length; i++)
              Semantics(
                button: true,
                selected: i == _index,
                label: 'Show ${widget.slides[i].label}',
                child: GestureDetector(
                  onTap: () => _show(i),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: 28,
                    height: 44,
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: i == _index ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _index ? _rust : _line,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            IconButton(
              tooltip: 'Next overview card',
              onPressed: _index == widget.slides.length - 1
                  ? null
                  : () => _show(_index + 1),
              icon: const Icon(Icons.chevron_right, size: 20),
            ),
          ],
        ),
      ],
    );
  }
}

extension _SmartManagerDashboard on _ClinicOperationsState {
  int get _pendingBookings =>
      _visits.where((r) => r['status'] == 'Pending').length;
  int _orderCount(String status) => _branch
      .rows(ClinicShop.orders)
      .where((r) => r['status'] == status)
      .length;
  List<ClinicRow> get _clinicalAlerts => _branch
      .rows('inventory')
      .where((r) => _branch.low(r) || _branch.expired(r))
      .toList();
  List<ClinicRow> get _retailAlerts => _branch
      .rows(ClinicShop.products)
      .where(
        (r) => r['status'] == 'Active' && ClinicData.amount(r, 'stock') == 0,
      )
      .toList();
  int get _stockAlerts => _clinicalAlerts.length + _retailAlerts.length;
  int get _attentionCount =>
      _pendingBookings + _orderCount('Pending') + _stockAlerts;
  VoidCallback? _enabled(VoidCallback action) => _busy ? null : action;
  void _pendingPage() => _go('Bookings', filter: 'Pending');
  void _todayPage() =>
      _go('Bookings', day: ClinicData.day(DateTime.now()), filter: 'All');
  void _shopOrders() => _ManagerShop(this)._openShop(orders: true);

  Widget _smartSection(String title, {String? link, VoidCallback? action}) =>
      Padding(
        padding: const EdgeInsets.only(top: 19, bottom: 9),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
            if (link != null && action != null)
              TextButton(
                onPressed: _enabled(action),
                child: Text(
                  link,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _smartIcon(IconData icon, Color accent, Color background) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: accent, size: 21),
  );

  Widget _smartTask(
    String title,
    String subtitle,
    int count,
    IconData icon,
    Color accent,
    Color background,
    VoidCallback action,
  ) => InkWell(
    onTap: _enabled(action),
    borderRadius: BorderRadius.circular(14),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          _smartIcon(icon, accent, background),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              color: count == 0 ? _muted : _ink,
              fontWeight: FontWeight.w800,
              fontSize: 22,
            ),
          ),
          const SizedBox(width: 5),
          const Icon(Icons.chevron_right, color: _muted, size: 17),
        ],
      ),
    ),
  );

  Widget _attentionPanel() => _card([
    _smartTask(
      'Booking requests',
      'Awaiting confirmation',
      _pendingBookings,
      Icons.calendar_today,
      _rust,
      _peach,
      _pendingPage,
    ),
    const Divider(color: _line, height: 1),
    _smartTask(
      'Shop orders',
      'New orders to prepare',
      _orderCount('Pending'),
      Icons.shopping_bag_outlined,
      _green,
      const Color(0xFFE6EDE2),
      _shopOrders,
    ),
    const Divider(color: _line, height: 1),
    _smartTask(
      'Stock alerts',
      'Low, expired or sold-out items',
      _stockAlerts,
      Icons.inventory_2_outlined,
      const Color(0xFF8B6028),
      const Color(0xFFF8ECD5),
      () => _go('Stock alerts'),
    ),
  ]);

  Widget _quickAction(String label, IconData icon, VoidCallback action) =>
      Expanded(
        child: InkWell(
          onTap: _enabled(action),
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              children: [
                _smartIcon(icon, _rust, _peach),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _managementTile(
    String label,
    String subtitle,
    IconData icon,
    VoidCallback action,
  ) => Expanded(
    child: InkWell(
      onTap: _enabled(action),
      borderRadius: BorderRadius.circular(18),
      child: _card([
        Row(
          children: [
            Icon(icon, color: _rust, size: 23),
            const Spacer(),
            const Icon(Icons.chevron_right, color: _muted, size: 16),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11)),
      ]),
    ),
  );

  Widget _flowMetric(
    String label,
    int count,
    Color color,
    VoidCallback action,
  ) => Expanded(
    child: InkWell(
      onTap: _enabled(action),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _managerHome() {
    final now = DateTime.now();
    final today = ClinicData.day(now);
    final visits = _visits
        .where(
          (r) =>
              r['date'] == today &&
              !['Cancelled', 'Rejected', 'No show'].contains(r['status']),
        )
        .toList();
    int count(String status) =>
        visits.where((r) => r['status'] == status).length;
    final confirmed = count('Confirmed'),
        waiting = count('Checked in'),
        care = count('In consultation') + count('Ready for billing'),
        completed = count('Completed'),
        pending = count('Pending');
    final next = _visits
        .where(
          (r) =>
              r['status'] == 'Confirmed' &&
              '${r['date']} ${r['time']}'.compareTo(
                    '$today ${ClinicData.clock(now)}',
                  ) >=
                  0,
        )
        .firstOrNull;
    final orders = _orderCount('Pending');
    final preparing = _orderCount('Confirmed');
    final ready =
        _orderCount('Ready for pickup') + _orderCount('Out for delivery');
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    final name = (widget.application.fields['name'] ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .first;
    final slides = [
      _SmartSlide(
        'Priority inbox',
        '$_attentionCount ${_attentionCount == 1 ? 'item needs' : 'items need'} attention',
        'Review booking requests, new orders and stock alerts.',
        'Review tasks',
        Icons.notifications_outlined,
        const Color(0xFFF5E6DA),
        _rust,
        _enabled(() => _go('Attention')),
      ),
      _SmartSlide(
        'Booking requests',
        '$_pendingBookings new ${_pendingBookings == 1 ? 'appointment' : 'appointments'}',
        'Review pending requests and confirm appointments.',
        'Review bookings',
        Icons.calendar_today,
        const Color(0xFFF5E6DA),
        _rust,
        _enabled(_pendingPage),
      ),
      _SmartSlide(
        'Clinic shop',
        '$orders new ${orders == 1 ? 'order' : 'orders'}',
        'Prepare orders for delivery or pickup.',
        'Manage orders',
        Icons.shopping_bag_outlined,
        const Color(0xFFE6EDE2),
        _green,
        _enabled(_shopOrders),
      ),
      _SmartSlide(
        'Inventory alerts',
        '$_stockAlerts stock ${_stockAlerts == 1 ? 'alert' : 'alerts'}',
        'Review low or expired medical stock and sold-out retail products.',
        'Check inventory',
        Icons.inventory_2_outlined,
        const Color(0xFFF8ECD5),
        const Color(0xFF8B6028),
        _enabled(() => _go('Stock alerts')),
      ),
      _SmartSlide(
        "Today's schedule",
        '${visits.length} ${visits.length == 1 ? 'appointment' : 'appointments'} today',
        'View today’s patients and upcoming visits.',
        'View schedule',
        Icons.schedule,
        const Color(0xFFE8EBF1),
        const Color(0xFF4C617C),
        _enabled(_todayPage),
      ),
    ];
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              DateFormat('EEEE, d MMMM', 'en_US').format(now),
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _tag('DEMO APPROVED'),
        ],
      ),
      const SizedBox(height: 9),
      Row(
        children: [
          Expanded(
            child: Text(
              '$greeting, ${name.isEmpty ? 'there' : name}.',
              style: const TextStyle(
                color: _ink,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Search clinic',
            onPressed: _enabled(() => _go('Search')),
            icon: const Icon(Icons.search, color: _ink),
          ),
        ],
      ),
      const SizedBox(height: 5),
      const Text(
        'Here’s what needs your attention today.',
        style: TextStyle(color: _muted, fontSize: 13),
      ),
      const SizedBox(height: 17),
      _SmartCarousel(slides: slides),
      _smartSection('Quick actions'),
      _card([
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _quickAction('New booking', Icons.calendar_today, _newBooking),
            _quickAction('Patients', Icons.pets, () => _go('Patients')),
            _quickAction('Team', Icons.group_outlined, () => _go('Team')),
            _quickAction(
              'Clinic shop',
              Icons.shopping_bag_outlined,
              () => _ManagerShop(this)._openShop(),
            ),
          ],
        ),
      ]),
      _smartSection(
        'Action center',
        link: 'Review all',
        action: () => _go('Attention'),
      ),
      _attentionPanel(),
      _smartSection(
        "Today's patient flow",
        link: 'Schedule',
        action: _todayPage,
      ),
      _card([
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Appointments today',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                  Text(
                    '${visits.length}',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            _tag('$completed completed', color: _green),
          ],
        ),
        const SizedBox(height: 10),
        if (visits.isEmpty)
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: _line,
              borderRadius: BorderRadius.circular(8),
            ),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  for (final segment in [
                    (confirmed, const Color(0xFFC6A18B)),
                    (waiting, const Color(0xFFD5A759)),
                    (care, const Color(0xFF78936C)),
                    (completed, _green),
                    (pending, _line),
                    (
                      visits.length -
                          confirmed -
                          waiting -
                          care -
                          completed -
                          pending,
                      _muted,
                    ),
                  ])
                    if (segment.$1 > 0)
                      Expanded(
                        flex: segment.$1,
                        child: ColoredBox(color: segment.$2),
                      ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 9),
        Row(
          children: [
            _flowMetric(
              'Confirmed',
              confirmed,
              _rust,
              () => _go('Bookings', day: today, filter: 'Confirmed'),
            ),
            _flowMetric(
              'Waiting',
              waiting,
              const Color(0xFF8B6028),
              () => _go('Bookings', day: today, filter: 'Checked in'),
            ),
            _flowMetric('In care', care, _green, _todayPage),
            _flowMetric(
              'Completed',
              completed,
              _green,
              () => _go('Bookings', day: today, filter: 'Completed'),
            ),
          ],
        ),
        if (pending > 0)
          TextButton(
            onPressed: _enabled(
              () => _go('Bookings', day: today, filter: 'Pending'),
            ),
            child: Text('$pending awaiting confirmation'),
          ),
      ]),
      _smartSection(
        'Next appointment',
        link: 'Full agenda',
        action: () => _go('Bookings'),
      ),
      if (next == null)
        _empty(
          'No upcoming confirmed appointments',
          'Confirmed future visits will appear here.',
          action: _todayPage,
          label: 'Open schedule',
        )
      else
        _card([
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: _peach,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  children: [
                    Text(
                      next['time'] ?? '',
                      style: const TextStyle(
                        color: _rust,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      next['date'] == today ? 'Today' : next['date'] ?? '',
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_name('patients', next['patientId'])} · ${next['serviceName']}',
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _name('team', next['doctorId']),
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          _tag('Confirmed', color: _green),
          TextButton(
            onPressed: _enabled(() => _go('Visit details', id: next['id'])),
            child: const Text('View appointment'),
          ),
        ]),
      _smartSection(
        'Clinic shop',
        link: 'Open shop',
        action: () => _ManagerShop(this)._openShop(),
      ),
      _card([
        const Row(
          children: [
            Icon(Icons.shopping_bag_outlined, color: _green, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Order fulfillment',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            _flowMetric('New', orders, _rust, _shopOrders),
            _flowMetric('Preparing', preparing, _green, _shopOrders),
            _flowMetric('Ready / delivery', ready, _green, _shopOrders),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _button('Manage orders', _shopOrders)),
            const SizedBox(width: 8),
            Expanded(
              child: _button(
                'View shop',
                () => _ManagerShop(this)._openShop(),
                outline: true,
              ),
            ),
          ],
        ),
      ], color: const Color(0xFFF0F4EE)),
      _smartSection(
        'Manage your clinic',
        link: 'All tools',
        action: () => _go('More'),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _managementTile(
            'Services & prices',
            'Manage your services',
            Icons.medical_services_outlined,
            () => _go('Services'),
          ),
          const SizedBox(width: 10),
          _managementTile(
            'Performance',
            'Revenue & activity',
            Icons.bar_chart,
            () => _go('Analytics'),
          ),
        ],
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _managementTile(
            'Inventory',
            'Medical stock',
            Icons.inventory_2_outlined,
            () => _go('Inventory'),
          ),
          const SizedBox(width: 10),
          _managementTile(
            'Clinic profile',
            'Edit public information',
            Icons.info_outline,
            () => _go('Profile'),
          ),
        ],
      ),
      _smartSection('Public listing'),
      _card([
        _tile(
          Icons.medical_services_outlined,
          _branch.profile['branchName'] ?? 'Clinic',
          'Visible in the local Pet Owner directory',
          () => _go('Profile'),
        ),
        const SizedBox(height: 6),
        _tag('Local demo', color: _green),
        TextButton(
          onPressed: _enabled(_previewProfile),
          child: const Text('Preview as Pet Owner'),
        ),
      ]),
      const Text(
        'PetCare · Local clinic workspace. Use fictional patient information only.',
        style: TextStyle(color: _muted, fontSize: 11, height: 1.5),
      ),
    ];
  }

  List<Widget> _attentionPage() => [
    _heading('Priority inbox', '$_attentionCount items need attention'),
    _attentionPanel(),
    if (_attentionCount == 0)
      _empty(
        'All caught up',
        'New requests and stock alerts will appear here.',
      ),
  ];

  List<Widget> _stockAlertsPage() => [
    _heading('Stock alerts', 'Medical stock and sold-out retail products'),
    _section('Medical inventory'),
    if (_clinicalAlerts.isEmpty)
      _empty(
        'No medical stock alerts',
        'Low and expired batches will appear here.',
      ),
    for (final r in _clinicalAlerts)
      _card([
        _tile(
          Icons.inventory_2_outlined,
          r['name'] ?? 'Item',
          '${r['quantity']} units · ${_branch.expired(r) ? 'Expired' : 'Low stock'}',
          () => _editStock(r),
        ),
      ]),
    _section('Retail inventory'),
    if (_retailAlerts.isEmpty)
      _empty(
        'No sold-out products',
        'Active products with zero stock will appear here.',
      ),
    for (final r in _retailAlerts)
      _card([
        _tile(
          Icons.shopping_bag_outlined,
          r['name'] ?? 'Product',
          'Out of stock',
          () => _ManagerShop(this)._openShop(),
        ),
      ]),
    _button('Open medical inventory', () => _go('Inventory'), outline: true),
    _button(
      'Open clinic shop',
      () => _ManagerShop(this)._openShop(),
      outline: true,
    ),
  ];

  List<Widget> _clinicSearchPage() {
    final query = _query.trim().toLowerCase();
    bool matches(ClinicRow r) =>
        query.isNotEmpty &&
        r.values.any((v) => v.toLowerCase().contains(query));
    final patients = _patients.where(matches).toList();
    final visits = _visits
        .where(
          (r) =>
              query.isNotEmpty &&
              (matches(r) ||
                  _name(
                    'patients',
                    r['patientId'],
                  ).toLowerCase().contains(query)),
        )
        .toList();
    final services = _branch.rows('services').where(matches).toList();
    final team = _branch.rows('team').where(matches).toList();
    final products = _branch.rows(ClinicShop.products).where(matches).toList();
    return [
      _heading(
        'Search clinic',
        'Find patients, appointments, services, doctors and products.',
      ),
      _search('Search your workspace'),
      if (query.isEmpty)
        _empty('Start searching', 'Enter a name or keyword.')
      else if (patients.isEmpty &&
          visits.isEmpty &&
          services.isEmpty &&
          team.isEmpty &&
          products.isEmpty)
        _empty('No results', 'Try another keyword.'),
      if (patients.isNotEmpty) _section('Patients'),
      for (final r in patients)
        _card([
          _tile(
            Icons.pets,
            r['name'] ?? 'Patient',
            r['owner'] ?? '',
            () => _go('Patient details', id: r['id']),
          ),
        ]),
      if (visits.isNotEmpty) _section('Appointments'),
      for (final r in visits) _bookingCard(r),
      if (services.isNotEmpty) _section('Services'),
      for (final r in services)
        _card([
          _tile(
            Icons.medical_services_outlined,
            r['name'] ?? 'Service',
            'EGP ${r['price']}',
            () => _go('Services'),
          ),
        ]),
      if (team.isNotEmpty) _section('Team'),
      for (final r in team)
        _card([
          _tile(
            Icons.group_outlined,
            r['name'] ?? 'Doctor',
            r['status'] ?? '',
            () => _go('Team'),
          ),
        ]),
      if (products.isNotEmpty) _section('Products'),
      for (final r in products)
        _card([
          _tile(
            Icons.shopping_bag_outlined,
            r['name'] ?? 'Product',
            'EGP ${r['price']}',
            () => _ManagerShop(this)._openShop(),
          ),
        ]),
    ];
  }
}
