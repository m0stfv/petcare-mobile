part of 'owner_home_screen.dart';

// UI-only additions. Session state is never transmitted or persisted remotely.
class _WeightEntry {
  _WeightEntry(this.date, this.kg, {this.sourceRecordId});
  final DateTime date;
  final double kg;
  final String? sourceRecordId;
}

class _ScanEntry {
  _ScanEntry(this.date, this.photo);
  final DateTime date;
  final Uint8List photo;
}

Widget _sectionLink(String title, VoidCallback action) => Row(
  children: [
    Expanded(child: _Section(title)),
    TextButton(
      onPressed: action,
      child: const Text('See all ›', style: TextStyle(color: _rust)),
    ),
  ],
);
Widget _demoPhoto(
  String key,
  IconData icon, {
  double height = 100,
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
}) => ClipRRect(
  borderRadius: BorderRadius.circular(12),
  child: SizedBox(
    height: height,
    width: double.infinity,
    child: key.isEmpty
        ? ColoredBox(
            color: _soft,
            child: Icon(icon, color: _rust, size: 36),
          )
        : LayoutBuilder(
            builder: (context, constraints) => Image.asset(
              'assets/owner_photos/$key.jpg',
              fit: fit,
              alignment: alignment,
              cacheWidth:
                  (constraints.maxWidth.isFinite
                          ? constraints.maxWidth *
                                MediaQuery.devicePixelRatioOf(context)
                          : 650.0)
                      .round()
                      .clamp(96, 1000)
                      .toInt(),
              errorBuilder: (_, _, _) => ColoredBox(
                color: _soft,
                child: Icon(icon, color: _rust, size: 36),
              ),
            ),
          ),
  ),
);
Widget _photoTile(String key, IconData icon, double size) => SizedBox(
  width: size,
  child: _demoPhoto(key, icon, height: size),
);
Widget _photoCredits() => FutureBuilder<String>(
  future: rootBundle.loadString('assets/owner_photos/PHOTO-CREDITS.txt'),
  builder: (context, snapshot) => _column([
    const _Heading('Illustrative photographs', 'Not actual demo listings'),
    Text(
      snapshot.data ??
          'Photo credits are in assets/owner_photos/PHOTO-CREDITS.txt.',
    ),
    const Text('Missing photos use neutral icons.'),
  ]),
);
Widget _cartAction(_OwnerFlows f) => f.live(
  (context) => Padding(
    padding: const EdgeInsets.only(right: 4),
    child: IconButton(
      tooltip: 'Cart (${f.d.count})',
      onPressed: f.cart,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Padding(
            padding: EdgeInsets.all(5),
            child: Icon(Icons.shopping_cart_outlined, color: _rust),
          ),
          if (f.d.count > 0)
            Positioned(
              top: -3,
              right: -5,
              child: Container(
                key: const Key('owner_cart_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  color: _rust,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white),
                ),
                child: Text(
                  f.d.count > 99 ? '99+' : '${f.d.count}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  ),
);

Widget _productGrid(_OwnerFlows f, List<_Product> items) => _column([
  for (var i = 0; i < items.length; i += 2)
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _productCard(f, items[i])),
          const SizedBox(width: 10),
          Expanded(
            child: i + 1 < items.length
                ? _productCard(f, items[i + 1])
                : const SizedBox.shrink(),
          ),
        ],
      ),
    ),
]);
Widget _productCard(_OwnerFlows f, _Product p) => _box(
  padding: const EdgeInsets.all(9),
  child: _column([
    Stack(
      children: [
        InkWell(
          onTap: () => f.product(p),
          child: _demoPhoto(
            p.photoKey,
            p.icon,
            height: 115,
            fit: BoxFit.contain,
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Save ${p.name}',
              onPressed: () => f.d.change(() {
                if (!f.d.savedProducts.add(p)) {
                  f.d.savedProducts.remove(p);
                }
              }),
              icon: Icon(
                f.d.savedProducts.contains(p)
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: _rust,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    ),
    _gap(),
    Text(p.store, style: const TextStyle(color: _muted, fontSize: 11)),
    InkWell(
      onTap: () => f.product(p),
      child: Text(
        p.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700, color: _ink),
      ),
    ),
    if (p.optionLabel.isNotEmpty)
      Text(p.optionLabel, style: const TextStyle(color: _muted, fontSize: 11)),
    Row(
      children: [
        Expanded(
          child: Text(
            _money(p.price),
            style: const TextStyle(color: _rust, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          tooltip: 'Add ${p.name} to cart',
          onPressed: () {
            if (!f.d.add(p)) {
              f.notice(f.owner.context, 'Demo stock limit reached');
              return;
            }
            final messenger = ScaffoldMessenger.maybeOf(f.owner.context);
            messenger?.clearSnackBars();
            messenger?.showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 2),
                content: Text('${p.name} added'),
                action: SnackBarAction(
                  label: 'Undo',
                  onPressed: () {
                    if ((f.d.cart[p] ?? 0) > 0) {
                      f.d.quantity(p, -1);
                    }
                  },
                ),
              ),
            );
          },
          icon: const Icon(Icons.add_shopping_cart, color: _rust),
        ),
      ],
    ),
  ]),
);

class _StoreLanding extends StatefulWidget {
  const _StoreLanding({required this.flows, required this.pet});
  final _OwnerFlows flows;
  final OwnerPet? pet;
  @override
  State<_StoreLanding> createState() => _StoreLandingState();
}

class _StoreLandingState extends State<_StoreLanding> {
  String mode = 'Products', species = 'All pets';
  @override
  Widget build(BuildContext context) {
    final f = widget.flows;
    return _column([
      Row(
        children: [
          Expanded(
            child: _Heading(
              'Pet shop',
              f.session.location.isEmpty
                  ? 'Everyday essentials'
                  : 'Deliver to ${f.session.location}',
            ),
          ),
          _roundAction(Icons.favorite_border, 'Favorites', f.favorites),
          const SizedBox(width: 5),
          _cartAction(f),
        ],
      ),
      _searchBox('Search food, toys and essentials', f.catalog),
      _gap(),
      _chips(['Products', 'Stores'], mode, (v) => setState(() => mode = v)),
      _gap(),
      if (mode == 'Stores') ...[
        for (final store in ['Paw Mart', 'Pet Zone'])
          _item(
            store,
            'Sample store · Browse products',
            Icons.storefront_outlined,
            () => f.storeProfile(store),
          ),
      ] else ...[
        _box(
          color: _peach,
          child: Row(
            children: [
              Expanded(
                child: _column([
                  const _Section('Everyday essentials'),
                  const Text('Food, toys and care for your companion'),
                  _gap(),
                  _primary('Browse', f.catalog),
                ]),
              ),
              const SizedBox(width: 12),
              _photoTile('shop', Icons.shopping_bag_outlined, 85),
            ],
          ),
        ),
        _gap(),
        const _Section('Shop by pet'),
        _chips(
          ['All pets', 'Dog', 'Cat', 'Bird', 'Other'],
          species,
          (v) => setState(() => species = v),
        ),
        _gap(),
        const _Section('Shop by category'),
        _gap(),
        Row(
          children: [
            for (final c in [
              ('Food', Icons.restaurant_outlined),
              ('Toys', Icons.toys_outlined),
              ('Health', Icons.medical_services_outlined),
              ('Care', Icons.spa_outlined),
            ])
              _quick(c.$1, c.$2, () => f.catalog(c.$1)),
          ],
        ),
        _gap(),
        _sectionLink('Popular products', f.catalog),
        _demoNote(),
        _gap(),
        _productGrid(
          f,
          _products
              .where((p) => species == 'All pets' || p.fits(species))
              .toList(),
        ),
        if (f.d.recent.isNotEmpty) ...[
          const _Section('Recently viewed'),
          _gap(),
          _productGrid(f, f.d.recent.take(2).toList()),
        ],
        if (f.d.orders.any((o) => o.status == 'Delivered')) ...[
          const _Section('Buy again'),
          for (final o in f.d.orders.where((o) => o.status == 'Delivered'))
            _item(o.store, 'Repeat past order', Icons.replay, () {
              f.d.reorder(o);
              f.cart();
            }),
        ],
      ],
      _gap(),
      _primary('View cart (${f.d.count})', f.cart),
    ]);
  }
}

class _ProductDetail extends StatefulWidget {
  const _ProductDetail({required this.flows, required this.product});
  final _OwnerFlows flows;
  final _Product product;
  @override
  State<_ProductDetail> createState() => _ProductDetailState();
}

class _ProductDetailState extends State<_ProductDetail> {
  int qty = 1;
  late _Product selected = _initialProduct();
  _Product _initialProduct() {
    final p = widget.product;
    for (final option in p.catalogProduct.options) {
      if (option.label == p.optionLabel) return p.withOption(option);
    }
    return p;
  }

  Future<void> _chooseOption(BuildContext context) async {
    final p = widget.product.catalogProduct;
    final f = widget.flows;
    final option = await showModalBottomSheet<_ProductOption>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .72,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Section('Choose ${p.optionTitle.toLowerCase()}'),
                  ),
                  IconButton(
                    tooltip: 'Close options',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              for (final v in p.options) ...[
                _box(
                  color: selected.optionLabel == v.label
                      ? _peach
                      : Colors.white,
                  child: InkWell(
                    onTap: () => Navigator.pop(sheetContext, v),
                    child: Row(
                      children: [
                        const Icon(Icons.inventory_2_outlined, color: _rust),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _column([
                            Text(
                              v.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${f.d.remaining(p.withOption(v))} available to add',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 12,
                              ),
                            ),
                          ]),
                        ),
                        Text(
                          _money(v.price),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          selected.optionLabel == v.label
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: _rust,
                        ),
                      ],
                    ),
                  ),
                ),
                _gap(),
              ],
            ],
          ),
        ),
      ),
    );
    if (!mounted || option == null) return;
    setState(() {
      selected = p.withOption(option);
      qty = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.flows, p = widget.product.catalogProduct;
    return f.live((context) {
      final remaining = f.d.remaining(selected);
      final quantity = qty.clamp(1, remaining > 0 ? remaining : 1).toInt();
      return Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                _demoNote(),
                _gap(),
                Stack(
                  children: [
                    _demoPhoto(
                      p.photoKey,
                      p.icon,
                      height: 220,
                      fit: BoxFit.contain,
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _roundAction(
                        f.d.savedProducts.contains(p)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        'Save product',
                        () => f.d.change(() {
                          if (!f.d.savedProducts.add(p)) {
                            f.d.savedProducts.remove(p);
                          }
                        }),
                      ),
                    ),
                  ],
                ),
                _gap(),
                Text(
                  p.category.toUpperCase(),
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  p.name,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _money(selected.price),
                        style: const TextStyle(
                          color: _rust,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      remaining > 0 ? 'In stock' : 'None left to add',
                      style: TextStyle(
                        color: remaining > 0 ? const Color(0xFF397451) : _muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                _gap(),
                if (p.options.isNotEmpty) ...[
                  _box(
                    child: InkWell(
                      onTap: () => _chooseOption(context),
                      child: Row(
                        children: [
                          _iconTile(Icons.inventory_2_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _column([
                              Text(
                                p.optionTitle,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                selected.optionLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                '${p.options.length} options available',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                ),
                              ),
                            ]),
                          ),
                          const Text(
                            'Change',
                            style: TextStyle(
                              color: _rust,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: _rust),
                        ],
                      ),
                    ),
                  ),
                  _gap(),
                ],
                _box(
                  child: Row(
                    children: [
                      Expanded(
                        child: _column([
                          const Text(
                            'Quantity',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '$remaining available to add',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ]),
                      ),
                      IconButton(
                        tooltip: 'Decrease quantity',
                        onPressed: quantity > 1
                            ? () => setState(() => qty = quantity - 1)
                            : null,
                        icon: const Icon(Icons.remove),
                      ),
                      Text(
                        '$quantity',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      IconButton(
                        tooltip: 'Increase quantity',
                        onPressed: quantity < remaining
                            ? () => setState(() => qty = quantity + 1)
                            : null,
                        icon: const Icon(Icons.add, color: _rust),
                      ),
                    ],
                  ),
                ),
                _gap(),
                _item(
                  'Sold by ${p.store}',
                  'Visit store',
                  Icons.storefront_outlined,
                  () => f.storeProfile(p.store),
                ),
                _gap(),
                const _Section('Product information'),
                _gap(),
                _box(
                  child: _column([
                    Text(
                      'Sample ${p.category.toLowerCase()} item. Product specifications and instructions will be supplied by the seller.',
                    ),
                    const Divider(color: _line),
                    _detail4(
                      Icons.local_shipping_outlined,
                      'Home delivery',
                      'Area dependent',
                    ),
                    _detail4(
                      Icons.shopping_bag_outlined,
                      'Store pickup',
                      'Available in demo',
                    ),
                  ]),
                ),
                _gap(),
                const _Section('Related products'),
                _gap(),
                _productGrid(
                  f,
                  _products
                      .where(
                        (x) =>
                            x.name != p.name &&
                            (x.category == p.category || x.store == p.store),
                      )
                      .take(2)
                      .toList(),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _column([
                    const Text(
                      'Total price',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    Text(
                      _money(selected.price * quantity),
                      style: const TextStyle(
                        color: _rust,
                        fontWeight: FontWeight.w700,
                        fontSize: 19,
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    key: const Key('product_add_to_cart'),
                    onPressed: remaining < quantity
                        ? null
                        : () {
                            if (f.d.add(selected, quantity)) {
                              setState(() => qty = 1);
                              ScaffoldMessenger.maybeOf(context)
                                  ?.clearSnackBars();
                              f.notice(context, 'Added to cart');
                            } else {
                              f.notice(context, 'Demo stock limit reached');
                            }
                          },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined, size: 19),
                        SizedBox(width: 8),
                        Flexible(child: Text('Add to cart')),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

Widget _orderTimeline(_Order o) {
  final steps = [
    'Pending',
    'Preparing',
    o.delivery == 'Store pickup' ? 'Ready for pickup' : 'Out for delivery',
    'Delivered',
  ];
  final at = steps.indexOf(o.status);
  return _box(
    child: _column([
      const _Section('Order timeline'),
      for (var i = 0; i < steps.length; i++)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            i <= at ? Icons.check_circle : Icons.circle_outlined,
            color: i <= at ? _rust : _muted,
          ),
          title: Text(steps[i]),
          subtitle: i == at ? const Text('Current status') : null,
        ),
    ]),
  );
}

Widget _dailyCare(_OwnerFlows f, OwnerPet pet) {
  final today = DateTime.now();
  final reminders = f.d
      .care(pet, true)
      .where(
        (r) =>
            _reminderOn5(r, today) ||
            (r.repeat == 'Never' && !r.done && r.date.isBefore(today)),
      )
      .toList();
  final meds = f.d
      .care(pet, false)
      .where((r) => r.type == 'Medications' && _medicationOnA(r, today))
      .toList();
  return _column([
    _sectionLink("Today's care", () => f.records(pet, reminder: true)),
    if (reminders.isEmpty && meds.isEmpty)
      _item(
        'No care tasks today',
        'Add a reminder or medication',
        Icons.event_available_outlined,
        () => f.records(pet, reminder: true),
      ),
    for (final r in reminders)
      _box(
        child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _reminderDoneA(r, today),
          title: Text(r.title),
          subtitle: Text(
            r.reminderTime.isEmpty ? _day(r.date) : r.reminderTime,
          ),
          onChanged: (v) => f.d.change(() {
            _setReminderDoneA(r, today, v ?? false);
          }),
        ),
      ),
    for (final r in meds) _box(child: _doseList(f.d, r)),
  ]);
}

bool _medicationOnA(_Care r, DateTime day) =>
    OwnerPreviewRules.medicationScheduledOn(
      day,
      r.date,
      r.nextDose,
      completed: r.done,
    );

List<String> _doseTimes(_Care r) =>
    r.times
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

// Preserve the existing reminder completion keys for previously saved data.
bool _reminderDoneA(_Care r, DateTime day) =>
    r.repeat == 'Never' ? r.done : r.taken.contains(_day(day));

void _setReminderDoneA(_Care r, DateTime day, bool done) {
  if (r.repeat == 'Never') {
    r.done = done;
  } else if (done) {
    r.taken.add(_day(day));
  } else {
    r.taken.remove(_day(day));
  }
}

Widget _doseList(_OwnerDemo d, _Care r, {DateTime? date}) {
  final today = DateUtils.dateOnly(DateTime.now());
  final day = DateUtils.dateOnly(date ?? today);
  final times = _doseTimes(r);
  final scheduled = _medicationOnA(r, day);
  final future = day.isAfter(today);
  final key = OwnerPreviewRules.careDayKey(day);
  final taken = times.where((time) => r.taken.contains('$key $time')).length;
  return _column([
    Text(r.title, style: const TextStyle(fontWeight: FontWeight.bold)),
    Text('${r.dosage} · ${r.frequency}'),
    const SizedBox(height: 8),
    Text(
      DateUtils.isSameDay(day, today) ? "Today's doses" : _day(day),
      style: const TextStyle(color: _muted),
    ),
    if (!scheduled)
      Text(
        r.done ||
                (r.nextDose != null &&
                    day.isAfter(DateUtils.dateOnly(r.nextDose!)))
            ? 'Treatment ended'
            : 'Treatment has not started',
      )
    else if (times.isEmpty)
      const Text('No dose times recorded')
    else ...[
      Text('$taken of ${times.length} doses taken'),
      const SizedBox(height: 6),
      LinearProgressIndicator(
        value: taken / times.length,
        color: _rust,
        backgroundColor: _peach,
      ),
      for (final time in times)
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(time),
          subtitle: Text(
            r.taken.contains('$key $time')
                ? 'Taken'
                : future
                ? 'Scheduled'
                : 'Not marked as taken',
          ),
          value: r.taken.contains('$key $time'),
          onChanged: future
              ? null
              : (v) => d.change(() {
                  if (v == true) {
                    r.taken.add('$key $time');
                  } else {
                    r.taken.remove('$key $time');
                  }
                }),
        ),
    ],
  ]);
}

class _VisitReportDetailsA extends StatelessWidget {
  const _VisitReportDetailsA({required this.pet, required this.report});
  final OwnerPet pet;
  final _Care report;

  Widget _detail(String label, String value) => _box(
    child: _column([
      Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(value.isEmpty ? 'Not recorded' : value),
    ]),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF8F5),
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      title: const Text('Visit report details'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _box(
            color: _peach,
            child: _column([
              const Row(
                children: [
                  Icon(Icons.lock_outline, color: _rust),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Clinic report (demo) · Read only',
                      style: TextStyle(
                        color: _rust,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              _gap(),
              Text(
                report.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              Text(_day(report.date), style: const TextStyle(color: _muted)),
            ]),
          ),
          _gap(),
          _detail('Patient', '${pet.name} · ${pet.species}'),
          _gap(),
          _detail('Clinic', report.clinic),
          _gap(),
          _detail('Veterinarian', report.vetName),
          _gap(),
          _detail('Visit notes', report.note),
          _gap(),
          _detail('Clinical findings', report.clinicalFindings),
          _gap(),
          _detail('Diagnosis', report.diagnosis),
          _gap(),
          _detail('Treatment & recommendations', report.recommendations),
          _gap(),
          _detail(
            'Recorded weight',
            report.visitWeight == null ? '' : '${report.visitWeight} kg',
          ),
          _gap(),
          _detail(
            'Follow-up date',
            report.nextDose == null ? '' : _day(report.nextDose!),
          ),
          _gap(),
          _detail(
            'Attachments',
            report.document == null
                ? 'No attachments recorded'
                : report.documentName,
          ),
          _gap(),
          const Text(
            'This is a simulated report, not a clinical diagnosis. '
            'Official reports and PDF export require the clinic integration.',
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _CareScreen extends StatefulWidget {
  const _CareScreen({
    required this.pet,
    required this.data,
    required this.reminder,
    this.initial = 'All',
    this.reportBookingId,
  });
  final OwnerPet pet;
  final _OwnerDemo data;
  final bool reminder;
  final String initial;
  final String? reportBookingId;
  @override
  State<_CareScreen> createState() => _CareScreenState();
}

class _CareScreenState extends State<_CareScreen> {
  late String filter = widget.initial;
  late String? reportBookingId = widget.reportBookingId;
  Future<void> add() async {
    if (!widget.reminder && filter == 'Visits') return;
    final result = await showModalBottomSheet<_Care>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => _CareForm(
        reminder: widget.reminder,
        initial: filter == 'All' ? 'Vaccinations' : filter,
        chooseType: filter == 'All' && !widget.reminder,
      ),
    );
    if (result != null &&
        mounted &&
        (widget.reminder || result.type != 'Visits')) {
      widget.data.change(() {
        widget.data.care(widget.pet, widget.reminder).add(result);
        if (!widget.reminder) {
          _syncMedical6(widget.data, widget.pet, result);
        }
      });
    }
  }

  Future<void> edit(_Care r) async {
    if (!widget.reminder && r.isVisitReport) return;
    final result = await showModalBottomSheet<_Care>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) =>
          _CareForm(reminder: widget.reminder, initial: r.type, existing: r),
    );
    if (result != null && mounted) {
      widget.data.change(() {
        final list = widget.data.care(widget.pet, widget.reminder);
        final index = list.indexOf(r);
        if (index >= 0) {
          result.id = r.id;
          result.sourceRecordId = r.sourceRecordId;
          result.done = r.done;
          result.taken.addAll(r.taken);
          list[index] = result;
          if (!widget.reminder) {
            _syncMedical6(widget.data, widget.pet, result);
          }
        }
      });
    }
  }

  Future<void> remove(_Care r) async {
    if (!widget.reminder && r.isVisitReport) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete record?'),
        content: Text(r.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      widget.data.change(() {
        widget.data.care(widget.pet, widget.reminder).remove(r);
        if (!widget.reminder) {
          _removeMedicalLinks6(widget.data, widget.pet, r.id);
        } else if (r.sourceRecordId != null) {
          for (final record
              in widget.data
                  .care(widget.pet, false)
                  .where((x) => x.id == r.sourceRecordId)) {
            record.remindNext = false;
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.data,
    builder: (context, _) {
      final items =
          widget.data
              .care(widget.pet, widget.reminder)
              .where(
                (r) => widget.reminder
                    ? filter == 'All' || r.type == filter
                    : r.matchesMedicalCategory(filter) &&
                          (reportBookingId == null ||
                              r.reportBookingId == reportBookingId),
              )
              .toList()
            ..sort(
              (a, b) => widget.reminder
                  ? a.date.compareTo(b.date)
                  : b.date.compareTo(a.date),
            );
      return _column([
        Text(
          '${widget.pet.name} · ${widget.reminder ? 'Care schedule' : 'Digital health records'}',
          style: const TextStyle(color: _muted),
        ),
        _gap(),
        if (!widget.reminder)
          _medicalTabs5(
            widget.data,
            widget.pet,
            filter,
            (v) => setState(() {
              filter = v;
              reportBookingId = null;
            }),
          ),
        _gap(),
        if (!widget.reminder && filter == 'Visits')
          const Text(
            'Visit reports appear here after your veterinarian submits them. Demo reports are for preview only.',
          ),
        if (widget.reminder || filter != 'Visits')
          _primary(
            widget.reminder
                ? 'Add reminder'
                : filter == 'Documents'
                ? 'Upload document'
                : filter == 'Medications'
                ? 'Add medication'
                : filter == 'Vaccinations'
                ? 'Add vaccination'
                : 'Add record',
            add,
          ),
        _gap(),
        if (filter == 'Medications')
          _box(
            child: Text(
              'Reported conditions / allergies: ${widget.pet.conditions.isEmpty ? 'Not recorded' : widget.pet.conditions.join(', ')}\n${widget.pet.notes}',
            ),
          ),
        if (!widget.reminder && filter == 'All') ...[
          const _Section('Medical timeline'),
          _gap(),
        ],
        if (items.isEmpty)
          _emptyPanel(
            Icons.description_outlined,
            !widget.reminder && filter == 'Visits'
                ? 'No visit reports yet'
                : 'No records yet',
            !widget.reminder && filter == 'Visits'
                ? 'Reports are added automatically after submission by a clinic.'
                : 'Keep your pet’s care information organized here.',
          ),
        for (final r in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _box(
              child: _column([
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (widget.reminder || !r.isVisitReport) ...[
                      IconButton(
                        tooltip: 'Edit ${r.title}',
                        onPressed: () => edit(r),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete ${r.title}',
                        onPressed: () => remove(r),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${_day(r.date)} · ${widget.reminder ? r.type : r.medicalLabel}',
                  style: const TextStyle(color: _muted),
                ),
                if (!widget.reminder)
                  Text(
                    r.isVisitReport
                        ? 'Clinic report (demo) · Read only'
                        : r.type == 'Visits'
                        ? 'Legacy visit record · Source not verified'
                        : 'Added by owner',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                if (r.clinic.isNotEmpty) Text('Clinic: ${r.clinic}'),
                if (r.vetName.isNotEmpty) Text('Veterinarian: ${r.vetName}'),
                if (r.recommendations.isNotEmpty) Text(r.recommendations),
                if (r.visitWeight != null)
                  Text('Recorded weight: ${r.visitWeight} kg'),
                if (widget.reminder && r.reminderTime.isNotEmpty)
                  Text(r.reminderTime),
                if (widget.reminder && r.repeat != 'Never')
                  Text('Repeats: ${r.repeat}'),
                if (r.nextDose != null)
                  Text(
                    '${r.type == 'Medications' ? 'End date' : 'Next dose'}: ${_day(r.nextDose!)}',
                  ),
                if (r.note.isNotEmpty) Text(r.note),
                if (r.document != null)
                  _item(
                    r.documentName,
                    '${(r.document!.length / 1024).ceil()} KB · Local attachment',
                    Icons.attach_file,
                    () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(r.documentName),
                        content: r.documentName.toLowerCase().endsWith('.pdf')
                            ? const Text(
                                'PDF attached locally. PDF rendering is not available in this preview.',
                              )
                            : Image.memory(
                                r.document!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) =>
                                    const Text('Cannot display image'),
                              ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (!widget.reminder && r.isVisitReport)
                  OutlinedButton.icon(
                    onPressed: () {
                      final theme = Theme.of(context);
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => Theme(
                            data: theme,
                            child: _VisitReportDetailsA(
                              pet: widget.pet,
                              report: r,
                            ),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('View report details'),
                  ),
                if (widget.reminder)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      r.repeat == 'Never' ? 'Completed' : 'Completed today',
                    ),
                    value: _reminderDoneA(r, DateTime.now()),
                    onChanged:
                        DateUtils.dateOnly(r.date)
                                .isAfter(DateUtils.dateOnly(DateTime.now())) ||
                            (r.repeat != 'Never' &&
                                !_reminderOn5(r, DateTime.now()))
                        ? null
                        : (v) => widget.data.change(
                            () => _setReminderDoneA(
                              r,
                              DateTime.now(),
                              v ?? false,
                            ),
                          ),
                  ),
                if (!widget.reminder && r.type == 'Medications')
                  _doseList(widget.data, r),
                if (!widget.reminder &&
                    r.type == 'Vaccinations' &&
                    r.nextDose != null)
                  OutlinedButton(
                    onPressed: () => widget.data.change(
                      () {
                        r.remindNext = true;
                        _syncMedical6(widget.data, widget.pet, r);
                      },
                      'Vaccination reminder saved',
                      'care:${r.id}',
                    ),
                    child: const Text('Add reminder'),
                  ),
              ]),
            ),
          ),
      ]);
    },
  );
}

class _CareForm extends StatefulWidget {
  const _CareForm({
    required this.reminder,
    required this.initial,
    this.chooseType = false,
    this.existing,
    this.initialDate,
  });
  final DateTime? initialDate;
  final bool reminder, chooseType;
  final String initial;
  final _Care? existing;
  @override
  State<_CareForm> createState() => _CareFormState();
}

class _CareFormState extends State<_CareForm> {
  final title = TextEditingController(),
      note = TextEditingController(),
      clinic = TextEditingController(),
      dose = TextEditingController(),
      frequency = TextEditingController(),
      times = TextEditingController(),
      vet = TextEditingController(),
      recommendations = TextEditingController(),
      weight = TextEditingController();
  String repeat = 'Never', reminderTime = '', documentType = 'Other document';
  late String type = widget.initial;
  late DateTime date = widget.initialDate ?? DateTime.now();
  DateTime? next;
  Uint8List? document;
  String documentName = '';
  bool busy = false;
  String error = '';
  bool remind = false;
  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    if (r != null) {
      title.text = r.title;
      note.text = r.note;
      clinic.text = r.clinic;
      dose.text = r.dosage;
      frequency.text = r.frequency;
      times.text = r.times;
      date = r.date;
      next = r.nextDose;
      document = r.document;
      documentName = r.documentName;
      remind = r.remindNext;
      repeat = r.repeat;
      reminderTime = r.reminderTime;
      documentType = r.documentType.isEmpty ? 'Other document' : r.documentType;
      vet.text = r.vetName;
      recommendations.text = r.recommendations;
      weight.text = r.visitWeight?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [
      title,
      note,
      clinic,
      dose,
      frequency,
      times,
      vet,
      recommendations,
      weight,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> attach([ImageSource? source]) async {
    if (busy) {
      return;
    }
    setState(() => busy = true);
    try {
      final file = source == null
          ? await openFile(
              acceptedTypeGroups: const [
                XTypeGroup(
                  label: 'PDF and images',
                  extensions: ['pdf', 'jpg', 'jpeg', 'png'],
                  mimeTypes: ['application/pdf', 'image/jpeg', 'image/png'],
                ),
              ],
            )
          : await ImagePicker().pickImage(
              source: source,
              maxWidth: 1800,
              imageQuality: 90,
            );
      if (file == null) {
        return;
      }
      if (await file.length() > 10 * 1024 * 1024) {
        throw StateError('File exceeds 10 MB');
      }
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          document = bytes;
          documentName = file.name;
          error = '';
          if (type == 'Documents' && title.text.isEmpty) {
            title.text = file.name;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Unable to attach file. Choose a PDF, JPG or PNG up to 10 MB.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> pickDate(bool future) async {
    final v = await showDatePicker(
      context: context,
      initialDate: future ? (next ?? date) : date,
      firstDate: DateTime(2000),
      lastDate: future || widget.reminder
          ? DateTime.now().add(const Duration(days: 3650))
          : DateUtils.dateOnly(DateTime.now()),
    );
    if (v != null && mounted) {
      setState(() {
        if (future) {
          next = v;
        } else {
          date = v;
        }
      });
    }
  }

  void save() {
    final kg = double.tryParse(weight.text.trim().replaceAll(',', '.'));
    if ((weight.text.trim().isNotEmpty &&
            (kg == null || !kg.isFinite || kg <= 0)) ||
        title.text.trim().isEmpty ||
        (!widget.reminder &&
            type == 'Visits' &&
            widget.existing?.type != 'Visits') ||
        (type == 'Documents' && !widget.reminder && document == null) ||
        (type == 'Medications' &&
            !widget.reminder &&
            (dose.text.trim().isEmpty || times.text.trim().isEmpty)) ||
        (next != null &&
            next!.isBefore(DateTime(date.year, date.month, date.day)))) {
      setState(
        () => error = 'Complete the required fields and check the dates.',
      );
      return;
    }
    Navigator.pop(
      context,
      _Care(title.text.trim(), type, date, note.text.trim())
        ..clinic = clinic.text.trim()
        ..dosage = dose.text.trim()
        ..frequency = frequency.text.trim()
        ..times = times.text.trim()
        ..nextDose = next
        ..document = document
        ..documentName = documentName
        ..remindNext = remind
        ..reminderTime = reminderTime
        ..repeat = repeat
        ..documentType = documentType
        ..vetName = vet.text.trim()
        ..recommendations = recommendations.text.trim()
        ..visitWeight = kg,
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                _gap(),
                Row(
                  children: [
                    Expanded(
                      child: _Section(
                        widget.reminder
                            ? 'Add reminder'
                            : widget.chooseType
                            ? 'Add medical record'
                            : switch (type) {
                                'Vaccinations' => 'Vaccination details',
                                'Medications' => 'Medication details',
                                'Documents' => 'Medical document',
                                _ => 'Visit details',
                              },
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close form',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (widget.chooseType) ...[
                  _gap(),
                  _chips(
                    ['Vaccinations', 'Documents', 'Medications'],
                    type,
                    (v) => setState(() => type = v),
                  ),
                ],
                _gap(),
                if (widget.reminder) ...[
                  const _Section('Reminder type'),
                  _chips(
                    [
                      'General care',
                      'Medication',
                      'Vaccination',
                      'Vet visit',
                      'Weight',
                      'Grooming',
                    ],
                    type,
                    (v) => setState(() => type = v),
                  ),
                  _gap(),
                ],
                _field(
                  widget.reminder
                      ? 'Title'
                      : switch (type) {
                          'Vaccinations' => 'Vaccine name',
                          'Medications' => 'Medication name',
                          'Documents' => 'Document title',
                          _ => 'Visit title',
                        },
                  title,
                ),
                if (!widget.reminder && type == 'Medications') ...[
                  _field('Prescribed dose', dose),
                  _MedicationTimes5(frequency: frequency, times: times),
                  const Text(
                    'Enter your veterinarian’s prescribed instructions only.',
                  ),
                ],
                if (!widget.reminder && type != 'Documents')
                  _field(
                    type == 'Visits'
                        ? 'Clinic (optional)'
                        : 'Clinic / veterinarian (optional)',
                    clinic,
                  ),
                if (!widget.reminder && type == 'Visits') ...[
                  _field('Veterinarian (optional)', vet),
                  _field(
                    'Treatment & recommendations (optional)',
                    recommendations,
                    lines: 2,
                  ),
                  _field('Recorded weight (kg, optional)', weight),
                ],
                if (!widget.reminder && type == 'Documents') ...[
                  const Text('Document type'),
                  _chips(
                    [
                      'Vaccination certificate',
                      'Prescription',
                      'Lab results',
                      'Medical report',
                      'Other document',
                    ],
                    documentType,
                    (v) => setState(() => documentType = v),
                  ),
                ],
                _field('Notes (optional)', note, lines: 2),
                _dateField4(
                  widget.reminder
                      ? 'Reminder date'
                      : type == 'Medications'
                      ? 'Start date'
                      : type == 'Vaccinations'
                      ? 'Vaccination date'
                      : 'Record date',
                  _day(date),
                  () => pickDate(false),
                ),
                if (widget.reminder) ...[
                  _dateField4(
                    'Time (optional)',
                    reminderTime.isEmpty ? 'Select time' : reminderTime,
                    () async {
                      final v = await showTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 9, minute: 0),
                      );
                      if (v != null && mounted) {
                        setState(
                          () => reminderTime =
                              '${v.hour.toString().padLeft(2, '0')}:${v.minute.toString().padLeft(2, '0')}',
                        );
                      }
                    },
                  ),
                  const Text('Repeat'),
                  _chips(
                    ['Never', 'Daily', 'Weekly', 'Monthly', 'Yearly'],
                    repeat,
                    (v) => setState(() => repeat = v),
                  ),
                ],
                if (!widget.reminder &&
                    (type == 'Vaccinations' || type == 'Medications'))
                  _dateField4(
                    type == 'Vaccinations'
                        ? 'Next dose (optional)'
                        : 'End date (optional)',
                    next == null ? 'Select date' : _day(next!),
                    () => pickDate(true),
                    clear: next == null
                        ? null
                        : () => setState(() => next = null),
                  ),
                if (!widget.reminder) ...[
                  _gap(),
                  _item(
                    type == 'Vaccinations'
                        ? 'Attach certificate'
                        : 'Attach document',
                    'PDF or image · Up to 10 MB',
                    Icons.attach_file,
                    () async {
                      if (busy) {
                        return;
                      }
                      final choice = await showModalBottomSheet<int>(
                        context: context,
                        builder: (ctx) => SafeArea(
                          child: _column([
                            ListTile(
                              leading: const Icon(Icons.camera_alt_outlined),
                              title: const Text('Camera'),
                              onTap: () => Navigator.pop(ctx, 1),
                            ),
                            ListTile(
                              leading: const Icon(Icons.photo_library_outlined),
                              title: const Text('Gallery'),
                              onTap: () => Navigator.pop(ctx, 2),
                            ),
                            ListTile(
                              leading: const Icon(Icons.folder_open),
                              title: const Text('Browse files'),
                              onTap: () => Navigator.pop(ctx, 3),
                            ),
                          ]),
                        ),
                      );
                      if (choice != null && mounted) {
                        await attach(
                          choice == 1
                              ? ImageSource.camera
                              : choice == 2
                              ? ImageSource.gallery
                              : null,
                        );
                      }
                    },
                  ),
                  if (type == 'Vaccinations' && next != null)
                    CheckboxListTile(
                      title: const Text('Remind me on next dose date'),
                      value: remind,
                      onChanged: (v) => setState(() => remind = v ?? false),
                    ),
                  if (document != null)
                    ListTile(
                      title: Text(documentName),
                      subtitle: Text('${(document!.length / 1024).ceil()} KB'),
                      trailing: IconButton(
                        onPressed: () => setState(() {
                          document = null;
                          documentName = '';
                        }),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                ],
                if (busy) const LinearProgressIndicator(),
                if (error.isNotEmpty)
                  Text(error, style: const TextStyle(color: _rust)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: FilledButton(
              onPressed: busy ? null : save,
              child: const SizedBox(
                width: double.infinity,
                child: Text('Save', textAlign: TextAlign.center),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _WeightScreen extends StatefulWidget {
  const _WeightScreen({required this.pet, required this.data});
  final OwnerPet pet;
  final _OwnerDemo data;
  @override
  State<_WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<_WeightScreen> {
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.data,
    builder: (context, _) {
      final entries = widget.data.weights[widget.pet] ?? [];
      return _column([
        _Heading(widget.pet.name, 'Weight in kilograms'),
        _field('Weight (kg)', input),
        _primary('Log weight', () {
          final kg = double.tryParse(input.text.trim().replaceAll(',', '.'));
          if (kg == null || !kg.isFinite || kg <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Enter a valid positive weight.')),
            );
            return;
          }
          widget.data.change(() {
            widget.data.weights
                .putIfAbsent(widget.pet, () => [])
                .add(_WeightEntry(DateTime.now(), kg));
            widget.pet.weight = '$kg kg';
          });
          input.clear();
        }),
        _gap(),
        if (entries.isNotEmpty) ...[
          _box(
            child: SizedBox(
              height: 160,
              child: CustomPaint(
                painter: _WeightChart(entries),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          for (final e in entries.reversed)
            _item(
              '${e.kg} kg',
              _day(e.date),
              Icons.monitor_weight_outlined,
              () {},
            ),
        ] else
          _emptyPanel(
            Icons.monitor_weight_outlined,
            'No weight entries',
            'Record the first measurement.',
          ),
      ]);
    },
  );
}

class _WeightChart extends CustomPainter {
  _WeightChart(List<_WeightEntry> entries)
    : values = entries.map((e) => e.kg).toList();
  final List<double> values;
  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce((a, b) => a < b ? a : b),
        hi = values.reduce((a, b) => a > b ? a : b);
    final spread = hi == lo ? 1.0 : hi - lo;
    final p = Paint()
      ..color = _rust
      ..strokeWidth = 3;
    Offset pt(int i) => Offset(
      12 +
          (size.width - 24) *
              (values.length == 1 ? 0.5 : i / (values.length - 1)),
      size.height - 12 - (size.height - 24) * (values[i] - lo) / spread,
    );
    for (var i = 0; i < values.length; i++) {
      if (i > 0) {
        canvas.drawLine(pt(i - 1), pt(i), p);
      }
      canvas.drawCircle(pt(i), 4, p);
    }
  }

  @override
  bool shouldRepaint(covariant _WeightChart oldDelegate) => true;
}

Widget _scanHistory(_OwnerDemo d, OwnerPet pet) => AnimatedBuilder(
  animation: d,
  builder: (context, _) {
    final list = d.scans[pet] ?? [];
    return _column([
      const Text('Saved photos only · No analysis stored'),
      if (list.isEmpty)
        _emptyPanel(
          Icons.history,
          'No saved scans',
          'Save a photo from AI Scan to this pet.',
        ),
      for (final entry in list.reversed)
        _item(
          _day(entry.date),
          'Saved photo',
          Icons.image_outlined,
          () => showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Saved photo'),
              content: Image.memory(entry.photo, fit: BoxFit.contain),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
    ]);
  },
);

class _SharePassport extends StatefulWidget {
  const _SharePassport({required this.pet, required this.data});
  final OwnerPet pet;
  final _OwnerDemo data;
  @override
  State<_SharePassport> createState() => _SharePassportState();
}

class _SharePassportState extends State<_SharePassport> {
  final selected = <String>{'Basic information'};
  @override
  Widget build(BuildContext context) => _column([
    const _Heading(
      'Share health passport',
      'Select what a veterinarian may receive',
    ),
    for (final name in [
      'Basic information',
      'Vaccinations',
      'Visit Reports',
      'Medications',
      'Documents',
      'Weight history',
      'AI scan previews',
    ])
      CheckboxListTile(
        title: Text(name),
        value: selected.contains(name),
        onChanged: (v) => setState(() {
          if (v == true) {
            selected.add(name);
          } else {
            selected.remove(name);
          }
        }),
      ),
    _primary(
      'Preview selected records',
      () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(widget.pet.name),
          content: SingleChildScrollView(
            child: Text(
              [
                if (selected.contains('Basic information'))
                  '${widget.pet.name} · ${widget.pet.species} · ${widget.pet.breed} · ${widget.pet.age}',
                for (final r
                    in widget.data
                        .care(widget.pet, false)
                        .where(
                          (r) => selected.contains(
                            r.isVisitReport
                                ? 'Visit Reports'
                                : r.medicalCategory,
                          ),
                        ))
                  '${r.medicalLabel}: ${r.title} · ${_day(r.date)}',
                if (selected.contains('Weight history'))
                  for (final e in widget.data.weights[widget.pet] ?? [])
                    '${_day(e.date)} · ${e.kg} kg',
                if (selected.contains('AI scan previews'))
                  '${widget.data.scans[widget.pet]?.length ?? 0} saved scan photos',
                'Preview only. Nothing is shared or uploaded.',
              ].join('\n'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    ),
  ]);
}

Widget _listingGrid(_OwnerFlows f, List<_Listing> items) => _column([
  for (var i = 0; i < items.length; i += 2)
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var j = i; j < i + 2; j++)
            Expanded(
              child: j < items.length
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _listingCard(f, items[j]),
                    )
                  : const SizedBox.shrink(),
            ),
        ],
      ),
    ),
]);
Widget _listingCard(_OwnerFlows f, _Listing a) => _box(
  padding: const EdgeInsets.all(8),
  child: _column([
    InkWell(
      onTap: () => f.listing(a),
      child: a.photo == null
          ? _demoPhoto(
              a.mine
                  ? ''
                  : a.species == 'Cat'
                  ? 'cat'
                  : 'dog',
              Icons.pets,
              height: 135,
              alignment: Alignment.topCenter,
            )
          : _picture(a.photo, Icons.pets),
    ),
    Row(
      children: [
        Expanded(
          child: Text(
            a.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
        ),
        IconButton(
          tooltip: 'Save ${a.name}',
          onPressed: () => f.d.change(() {
            if (!f.d.savedListings.add(a)) {
              f.d.savedListings.remove(a);
            }
          }),
          icon: Icon(
            f.d.savedListings.contains(a)
                ? Icons.favorite
                : Icons.favorite_border,
            color: _rust,
          ),
        ),
      ],
    ),
    Text(
      '${a.species} · ${a.age.isEmpty ? 'Age not set' : a.age}',
      style: const TextStyle(color: _muted),
    ),
    Text(a.area),
    Text(a.status, style: const TextStyle(color: _muted)),
    Text(
      a.delivery ? 'Owner delivery available' : 'Self pickup',
      style: const TextStyle(color: _rust, fontSize: 12),
    ),
    TextButton(
      onPressed: () => f.listing(a),
      child: const Text('View details'),
    ),
  ]),
);

class _ListingForm extends StatefulWidget {
  const _ListingForm({
    required this.flows,
    required this.adoption,
    this.initialKind = 'Lost',
  });
  final _OwnerFlows flows;
  final bool adoption;
  final String initialKind;
  @override
  State<_ListingForm> createState() => _ListingFormState();
}

class _ListingFormState extends State<_ListingForm> {
  final name = TextEditingController(),
      area = TextEditingController(),
      details = TextEditingController(),
      breed = TextEditingController(),
      age = TextEditingController(),
      health = TextEditingController(),
      vaccines = TextEditingController(),
      personality = TextEditingController(),
      reason = TextEditingController(),
      fee = TextEditingController(text: '0'),
      deliveryArea = TextEditingController();
  String species = 'Dog',
      gender = 'Unknown',
      neutered = 'Not sure',
      foundSituation = 'Unknown';
  late String kind = widget.initialKind;
  DateTime? observedAt;
  final markings = TextEditingController();
  bool pickup = true, delivery = false, share = false, childFriendly = false;
  final photos = <Uint8List>[];
  OwnerPet? sourcePet;
  String error = '';
  @override
  void dispose() {
    for (final c in [
      name,
      area,
      details,
      breed,
      age,
      health,
      vaccines,
      personality,
      reason,
      fee,
      deliveryArea,
      markings,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> addPhoto() async {
    try {
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (f == null) {
        return;
      }
      final bytes = await f.readAsBytes();
      if (mounted && bytes.length <= 10 * 1024 * 1024) {
        setState(() => photos.add(bytes));
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not select photo.');
      }
    }
  }

  void save() {
    final n = int.tryParse(fee.text);
    if (widget.adoption &&
        sourcePet != null &&
        (!widget.flows.session.pets.contains(sourcePet) ||
            widget.flows.d.adoption.any(
              (a) =>
                  a.sourcePet == sourcePet &&
                  !['Adopted', 'Rejected', 'Closed'].contains(a.status),
            ))) {
      setState(
        () => error = 'This pet already has an active adoption listing or is no longer active.',
      );
      return;
    }
    if ([name, area, details].any((c) => c.text.trim().isEmpty) ||
        widget.adoption &&
            (photos.isEmpty ||
                !pickup && !delivery ||
                delivery &&
                    (n == null || n < 0 || deliveryArea.text.trim().isEmpty))) {
      setState(
        () => error = 'Complete required details. Adoption needs a photo and at least one valid handover option.',
      );
      return;
    }
    final a =
        _Listing(
            name.text.trim(),
            species,
            area.text.trim(),
            details.text.trim(),
            widget.adoption ? 'Adoption' : kind,
            mine: true,
            photo: photos.isEmpty ? null : photos.first,
          )
          ..breed = breed.text.trim()
          ..age = age.text.trim()
          ..gender = gender
          ..health = health.text.trim()
          ..vaccinations = vaccines.text.trim()
          ..personality = personality.text.trim()
          ..reason = reason.text.trim()
          ..neutered = neutered
          ..pickup = pickup
          ..delivery = delivery
          ..deliveryFee = (delivery ? (n ?? 0) : 0)
          ..deliveryArea = deliveryArea.text.trim()
          ..shareHealth = share
          ..childFriendly = childFriendly
          ..sourcePet = sourcePet
          ..observedAt = observedAt
          ..markings = markings.text.trim()
          ..foundSituation = foundSituation;
    a.additionalPhotos.addAll(photos.skip(1));
    widget.flows.d.change(
      () {
        (widget.adoption ? widget.flows.d.adoption : widget.flows.d.lost)
            .insert(0, a);
        if (widget.adoption) {
          a.status = 'Pending review';
        }
      },
      'Demo listing saved',
      a.noticeTarget,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => _column([
    _demoNote(),
    _gap(),
    if ((widget.adoption || kind == 'Lost') &&
        widget.flows.session.pets.isNotEmpty) ...[
      const _Section('Use an existing pet (optional)'),
      Wrap(
        spacing: 6,
        children: [
          for (final p in widget.flows.session.pets)
            ChoiceChip(
              label: Text(p.name),
              selected: sourcePet == p,
              onSelected: (v) => setState(() {
                sourcePet = v ? p : null;
                if (v) {
                  name.text = p.name;
                  species = p.species;
                  breed.text = p.breed;
                  age.text = p.age;
                  gender = ['Male', 'Female'].contains(p.gender)
                      ? p.gender
                      : 'Unknown';
                  neutered = p.neutered;
                  health.text = p.conditions.join(', ');
                  if (p.photo != null && photos.isEmpty) {
                    photos.add(p.photo!);
                  }
                }
              }),
            ),
        ],
      ),
      _gap(),
    ],
    if (!widget.adoption)
      _chips(['Lost', 'Found'], kind, (v) => setState(() => kind = v)),
    _chips(
      ['Dog', 'Cat', 'Bird', 'Other'],
      species,
      (v) => setState(() => species = v),
    ),
    _gap(),
    _field('Pet name / description', name),
    _field(widget.adoption ? 'Location' : 'Last seen / found location', area),
    if (widget.adoption) ...[
      _field('Breed', breed),
      _field('Age', age),
      const Text('Gender'),
      _chips(
        ['Male', 'Female', 'Unknown'],
        gender,
        (v) => setState(() => gender = v),
      ),
      const Text('Neutered / spayed'),
      _chips(
        ['Yes', 'No', 'Not sure'],
        neutered,
        (v) => setState(() => neutered = v),
      ),
      _gap(),
      const _Section('Health information'),
      _field('Known conditions (optional)', health),
      _field('Vaccinations', vaccines),
      _gap(),
      const _Section('Personality & compatibility'),
      _field('Personality and compatibility', personality),
      CheckboxListTile(
        title: const Text('Reported comfortable around children'),
        subtitle: const Text('Owner-reported only, not a safety guarantee.'),
        value: childFriendly,
        onChanged: (v) => setState(() => childFriendly = v ?? false),
      ),
      _field('Reason for adoption', reason),
    ],
    if (!widget.adoption) ...[
      _field('Color and distinctive markings', markings),
      _dateField4(
        kind == 'Lost' ? 'Last seen date' : 'Found date',
        observedAt == null ? 'Select date' : _day(observedAt!),
        () async {
          final v = await showDatePicker(
            context: context,
            initialDate: observedAt ?? DateTime.now(),
            firstDate: DateTime(2000),
            lastDate: DateTime.now(),
          );
          if (v != null && mounted) {
            setState(() => observedAt = v);
          }
        },
      ),
      if (kind == 'Found') ...[
        const Text('Current situation'),
        _chips(
          ['Unknown', 'Safely with me', 'Still outside', 'At a clinic'],
          foundSituation,
          (v) => setState(() => foundSituation = v),
        ),
      ],
    ],
    _field('Details', details, lines: 3),
    _gap(),
    const _Section('Pet photos'),
    for (var i = 0; i < photos.length; i++)
      ListTile(
        leading: _pictureThumbnail(photos[i]),
        title: Text('Photo ${i + 1}'),
        trailing: IconButton(
          onPressed: () => setState(() => photos.removeAt(i)),
          icon: const Icon(Icons.close),
        ),
      ),
    if (photos.length < 5)
      OutlinedButton(onPressed: addPhoto, child: const Text('Add photo')),
    if (widget.adoption) ...[
      const _Section('Handover options'),
      CheckboxListTile(
        title: const Text('Self pickup'),
        value: pickup,
        onChanged: (v) => setState(() => pickup = v ?? false),
      ),
      CheckboxListTile(
        title: const Text('Owner delivery'),
        subtitle: const Text('You are responsible for safe pet transport.'),
        value: delivery,
        onChanged: (v) => setState(() => delivery = v ?? false),
      ),
      if (delivery) ...[
        _field('Delivery areas', deliveryArea),
        _field('Delivery fee (EGP; 0 = free)', fee),
      ],
      CheckboxListTile(
        title: const Text('Allow health information transfer'),
        subtitle: const Text(
          'Only the health details entered in this listing; no private attachments are sent.',
        ),
        value: share,
        onChanged: (v) => setState(() => share = v ?? false),
      ),
      const Text('Adoption itself is free. Do not charge for the animal.'),
    ],
    if (error.isNotEmpty) Text(error, style: const TextStyle(color: _rust)),
    _primary('Publish demo listing', save),
  ]);
}

Widget _pictureThumbnail(Uint8List bytes) => SizedBox(
  width: 45,
  height: 45,
  child: Image.memory(
    bytes,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
  ),
);

class _ListingDetail extends StatelessWidget {
  const _ListingDetail({required this.flows, required this.listing});
  final _OwnerFlows flows;
  final _Listing listing;
  @override
  Widget build(BuildContext context) => flows.live((context) {
    final a = listing, d = flows.d;
    final adopt = a.kind == 'Adoption';
    return _column([
      _demoNote(),
      _gap(),
      a.photo != null
          ? _picture(a.photo, Icons.pets)
          : _demoPhoto(
              a.mine
                  ? ''
                  : a.species == 'Cat'
                  ? 'cat'
                  : a.kind == 'Lost'
                  ? 'lostdog'
                  : 'dog',
              Icons.pets,
              height: 190,
              alignment: Alignment.topCenter,
            ),
      for (final p in a.additionalPhotos)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _picture(p, Icons.pets),
        ),
      _gap(),
      _Heading(a.name, '${a.species} · ${a.area}'),
      if (!a.mine && a.photo == null)
        const Text(
          'Illustrative photo · Sample listing',
          style: TextStyle(color: _muted),
        ),
      _gap(),
      const _Section('About this pet'),
      Text(a.details),
      _gap(),
      _status5(
        a.kind == 'Lost' && a.status == 'Available'
            ? 'Missing'
            : a.kind == 'Found' && a.status == 'Available'
            ? 'Found'
            : a.status,
        a.area,
      ),
      if (!adopt) ...[
        if (a.observedAt != null)
          _detail4(
            Icons.calendar_today_outlined,
            a.kind == 'Lost' ? 'Last seen' : 'Found date',
            _day(a.observedAt!),
          ),
        if (a.markings.isNotEmpty)
          _detail4(Icons.pets, 'Distinctive markings', a.markings),
        if (a.kind == 'Found' && a.foundSituation.isNotEmpty)
          Text(a.foundSituation),
      ],
      if (adopt) ...[
        _box(
          child: _column([
            _detail4(
              Icons.pets,
              'Breed',
              a.breed.isEmpty ? 'Not recorded' : a.breed,
            ),
            _detail4(
              Icons.calendar_today_outlined,
              'Age',
              a.age.isEmpty ? 'Not recorded' : a.age,
            ),
            _detail4(
              Icons.info_outline,
              'Gender',
              a.gender.isEmpty ? 'Not recorded' : a.gender,
            ),
            _detail4(
              Icons.medical_services_outlined,
              'Neutered / spayed',
              a.neutered,
            ),
            if (a.health.isNotEmpty) Text('Health: ${a.health}'),
            if (a.vaccinations.isNotEmpty)
              Text('Vaccinations: ${a.vaccinations}'),
            if (a.personality.isNotEmpty) Text('Personality: ${a.personality}'),
            if (a.reason.isNotEmpty) Text('Reason: ${a.reason}'),
          ]),
        ),
        _gap(),
        const _Section('Handover'),
        if (a.pickup) _box(child: const Text('Self pickup · Free')),
        if (a.delivery)
          _box(
            child: Text(
              'Owner delivery · ${_money(a.deliveryFee)} · ${a.deliveryArea}',
            ),
          ),
        const Text('Adoption fee: EGP 0'),
        _gap(),
        if (a.status != 'Available' &&
            a.status != 'Pending review' &&
            a.requestNote.isNotEmpty) ...[
          _box(
            child: _column([
              Text('Request: ${a.requestNote}'),
              Text('Handover: ${a.method}'),
              if (a.handoverDate.isNotEmpty)
                Text('Scheduled: ${a.handoverDate}'),
              if (a.method == 'Owner delivery' && a.status != 'Requested')
                Text('Private delivery address: ${a.address}'),
            ]),
          ),
          _gap(),
          _adoptionTimeline(a),
        ],
        if (!a.mine && a.status == 'Available')
          _primary(
            'Request adoption',
            () => flows.page(
              'Adoption request',
              _AdoptRequest(flows: flows, listing: a),
            ),
          ),
        if (a.mine && a.status == 'Pending review')
          _primary(
            'Simulate listing approval (demo)',
            () => d.change(
              () => a.status = 'Available',
              'Demo listing approved',
              a.noticeTarget,
            ),
          ),
        if (a.mine && a.status == 'Available')
          OutlinedButton(
            onPressed: () => d.change(
              () {
                a.requestNote = 'Sample adopter request';
                a.status = 'Requested';
                a.method = a.pickup ? 'Self pickup' : 'Owner delivery';
              },
              'Demo request received',
              a.noticeTarget,
            ),
            child: const Text('Simulate incoming request (demo)'),
          ),
        if (a.status == 'Requested') ...[
          _primary(
            a.mine ? 'Approve request' : 'Simulate owner approval (demo)',
            () => d.change(
              () => a.status = 'Approved',
              'Demo adoption approved',
              a.noticeTarget,
            ),
          ),
          OutlinedButton(
            onPressed: () => d.change(
              () => a.status = 'Rejected',
              'Demo adoption declined',
              a.noticeTarget,
            ),
            child: const Text('Decline request (demo)'),
          ),
        ],
        if (a.status == 'Approved')
          _primary('Schedule handover', () async {
            final v = await flows.form(context, 'Schedule handover', [
              'Date and time',
            ]);
            if (v != null && v[0].isNotEmpty) {
              d.change(() {
                a.handoverDate = v[0];
                a.status = 'Scheduled';
              });
            }
          }),
        if (a.status == 'Scheduled')
          _primary(
            a.method == 'Owner delivery'
                ? 'Start owner delivery (demo)'
                : 'Mark ready for pickup (demo)',
            () => d.change(
              () => a.status = a.method == 'Owner delivery'
                  ? 'Out for delivery'
                  : 'Ready for pickup',
            ),
          ),
        if (a.status == 'Out for delivery' ||
            a.status == 'Ready for pickup') ...[
          _box(
            child: _column([
              const Text('Both parties must confirm handover.'),
              CheckboxListTile(
                title: const Text('Current owner confirmed (demo)'),
                value: a.ownerConfirmed,
                onChanged: (v) => d.change(() => a.ownerConfirmed = v ?? false),
              ),
              CheckboxListTile(
                title: const Text('Adopter confirmed (demo)'),
                value: a.adopterConfirmed,
                onChanged: (v) =>
                    d.change(() => a.adopterConfirmed = v ?? false),
              ),
            ]),
          ),
          _primary('Confirm pet received (demo)', () async {
            if (!a.ownerConfirmed || !a.adopterConfirmed) {
              flows.notice(context, 'Both confirmations are required.');
              return;
            }
            if (!await flows.confirm(
              context,
              'Confirm handover?',
              'Only confirm after the pet has been safely received.',
            )) {
              return;
            }
            if (!context.mounted ||
                a.transferred ||
                !a.ownerConfirmed ||
                !a.adopterConfirmed ||
                !['Out for delivery', 'Ready for pickup'].contains(a.status)) {
              return;
            }
            if (a.mine &&
                a.sourcePet != null &&
                d.bookings.any(
                  (b) =>
                      b.pet == a.sourcePet &&
                      ['Pending', 'Approved'].contains(b.status),
                )) {
              flows.notice(
                context,
                'Complete or cancel active appointments before handover.',
              );
              return;
            }
            d.change(
              () {
                a.status = 'Adopted';
                if (!a.mine && !a.transferred) {
                  final p = OwnerPet(
                    name: a.name,
                    species: a.species,
                    breed: a.breed,
                    age: a.age,
                    gender: a.gender,
                    neutered: a.neutered,
                    conditions: [],
                    notes: a.shareHealth ? a.health : '',
                    photo: a.photo,
                  );
                  flows.session.pets.add(p);
                  if (a.shareHealth && a.vaccinations.isNotEmpty) {
                    d
                        .care(p, false)
                        .add(
                          _Care(
                            'Previous owner vaccination information',
                            'Documents',
                            DateTime.now(),
                            '${a.vaccinations} · Imported summary, vaccination date not verified',
                          ),
                        );
                  }
                  a.transferred = true;
                } else if (a.mine && a.sourcePet != null) {
                  final p = a.sourcePet!;
                  final selected = flows.owner.pet;
                  flows.session.pets.remove(p);
                  // Preserve historical records without restoring former ownership.
                  final index = flows.session.pets.indexOf(selected ?? p);
                  flows.owner._selectedPet = index < 0 ? 0 : index;
                  a.transferred = true;
                } else {
                  a.transferred = true;
                }
              },
              'Demo adoption completed',
              a.noticeTarget,
            );
          }),
        ],
        if (a.status == 'Approved' ||
            a.status == 'Scheduled' ||
            a.status == 'Out for delivery' ||
            a.status == 'Ready for pickup')
          OutlinedButton(
            onPressed: () async {
              final v = await flows.form(context, 'Coordinate handover', [
                'Message',
              ]);
              if (v != null && v[0].isNotEmpty) {
                d.change(() => a.activity.add('You: ${v[0]}'));
              }
            },
            child: const Text('Send handover message'),
          ),
        if (a.status == 'Adopted')
          const Text(
            'Demo handover completed. Ownership changes are local only.',
          ),
      ] else ...[
        if (!a.mine && a.status != 'Resolved')
          _primary('Send sighting', () async {
            final v = await flows.form(context, 'Report a sighting', [
              'Location',
              'Date / time',
              'Details',
            ]);
            if (v != null && v.every((s) => s.isNotEmpty)) {
              d.change(
                () => a.activity.add('Sighting: ${v.join(' · ')}'),
                'Demo sighting saved',
                a.noticeTarget,
              );
            }
          }),
        if (!a.mine && a.kind == 'Found' && a.status != 'Resolved')
          OutlinedButton(
            onPressed: () async {
              final v = await flows.form(context, 'Claim this pet', [
                'Proof of ownership (description)',
                'Contact through app',
              ]);
              if (v != null && v.every((s) => s.trim().isNotEmpty)) {
                d.change(
                  () => a.activity.add(
                    'Demo ownership claim submitted for review',
                  ),
                  'Demo claim submitted',
                  a.noticeTarget,
                );
              }
            },
            child: const Text('This may be my pet'),
          ),
        if (a.mine && a.status != 'Resolved')
          _primary('Mark reunited', () async {
            if (await flows.confirm(
              context,
              'Close report?',
              'Confirm this pet has been reunited.',
            )) {
              d.change(() => a.status = 'Resolved');
            }
          }),
      ],
      for (final event in a.activity) _box(child: Text(event)),
      _gap(),
      OutlinedButton(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Listing summary'),
            content: SelectableText(
              '${a.name} · ${a.species}\n${a.area}\n${a.details}\n${a.status}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
        child: const Text('Share listing preview'),
      ),
      OutlinedButton(
        onPressed: () async {
          final v = await flows.form(context, 'Report listing', ['Reason']);
          if (v != null && v[0].isNotEmpty) {
            d.change(
              () => a.activity.add('Report: ${v[0]}'),
              'Demo report saved',
              a.noticeTarget,
            );
          }
        },
        child: const Text('Report listing'),
      ),
    ]);
  });
}

Widget _adoptionTimeline(_Listing a) {
  final steps = [
    'Requested',
    'Approved',
    'Scheduled',
    a.method == 'Owner delivery' ? 'Out for delivery' : 'Ready for pickup',
    'Adopted',
  ];
  final at = steps.indexOf(a.status);
  return _box(
    child: _column([
      const _Section('Handover timeline'),
      for (var i = 0; i < steps.length; i++)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            i <= at ? Icons.check_circle : Icons.circle_outlined,
            color: i <= at ? _rust : _muted,
          ),
          title: Text(steps[i]),
        ),
    ]),
  );
}

class _AdoptRequest extends StatefulWidget {
  const _AdoptRequest({required this.flows, required this.listing});
  final _OwnerFlows flows;
  final _Listing listing;
  @override
  State<_AdoptRequest> createState() => _AdoptRequestState();
}

class _AdoptRequestState extends State<_AdoptRequest> {
  late String method = widget.listing.pickup ? 'Self pickup' : 'Owner delivery';
  final notes = TextEditingController(),
      address = TextEditingController(),
      phone = TextEditingController();
  String home = 'Apartment', experience = 'First-time owner', otherPets = 'No';
  bool agreement = false;
  String error = '';
  @override
  void dispose() {
    notes.dispose();
    address.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.listing;
    return _column([
      _demoNote(),
      _Heading(a.name, 'Free adoption'),
      const _Section('Tell us about yourself'),
      const Text('Type of home'),
      _chips(
        ['Apartment', 'House', 'Other'],
        home,
        (v) => setState(() => home = v),
      ),
      const Text('Pet care experience'),
      _chips(
        ['First-time owner', 'Experienced'],
        experience,
        (v) => setState(() => experience = v),
      ),
      const Text('Other pets at home?'),
      _chips(['Yes', 'No'], otherPets, (v) => setState(() => otherPets = v)),
      _field('Tell the owner about your home', notes, lines: 3),
      const _Section('Handover method'),
      _chips(
        [if (a.pickup) 'Self pickup', if (a.delivery) 'Owner delivery'],
        method,
        (v) => setState(() => method = v),
      ),
      _gap(),
      if (method == 'Owner delivery') ...[
        Text('Available area: ${a.deliveryArea}'),
        _field('Private delivery address', address),
        if (widget.flows.d.addresses.isNotEmpty)
          Wrap(
            spacing: 6,
            children: [
              for (final x in widget.flows.d.addresses)
                ActionChip(
                  label: Text(x, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onPressed: () => setState(() => address.text = x),
                ),
            ],
          ),
        _field('Phone number', phone),
        const Text('Address is only for coordinating delivery after approval.'),
      ],
      _gap(),
      _box(
        child: Text(
          'Adoption fee: EGP 0\nDelivery fee: ${_money(method == 'Owner delivery' ? a.deliveryFee : 0)}',
        ),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'I understand the responsibilities of caring for a pet.',
        ),
        value: agreement,
        onChanged: (v) => setState(() => agreement = v ?? false),
      ),
      if (error.isNotEmpty) Text(error, style: const TextStyle(color: _rust)),
      _primary('Send adoption request', () {
        if (!agreement ||
            notes.text.trim().isEmpty ||
            method == 'Owner delivery' &&
                (address.text.trim().isEmpty || phone.text.trim().isEmpty)) {
          setState(() => error = 'Complete the required information.');
          return;
        }
        if (a.status != 'Available' || a.mine) {
          return;
        }
        widget.flows.d.change(
          () {
            a.status = 'Requested';
            a.requestNote =
                '$home · $experience · Other pets: $otherPets\n${notes.text.trim()}';
            a.method = method;
            a.address = method == 'Owner delivery' ? address.text.trim() : '';
            a.phone = method == 'Owner delivery' ? phone.text.trim() : '';
          },
          'Demo adoption request sent',
          a.noticeTarget,
        );
        Navigator.pop(context);
      }),
    ]);
  }
}
