part of 'owner_home_screen.dart';

// Local preview only. None of these sample listings are real businesses.
// A seller-defined purchasable option. The label may describe a combination
// (e.g. size + color). Demo prices and stock are not live inventory.
class _ProductOption {
  const _ProductOption(this.label, this.price, this.stock);
  final String label;
  final int price, stock;
}

class _Product {
  const _Product(
    this.name,
    this.category,
    this.store,
    this.price,
    this.icon, {
    this.variant = '',
    this.optionTitle = 'Options',
    this.options = const [],
  });
  final String name, category, store, variant;
  final String optionTitle;
  final List<_ProductOption> options;
  _Product get catalogProduct => _products.firstWhere(
    (p) => p.name == name && p.store == store,
    orElse: () => this,
  );
  _ProductOption? get defaultOption {
    final base = catalogProduct;
    for (final option in base.options) {
      if (option.price == base.price) return option;
    }
    return base.options.isEmpty ? null : base.options.first;
  }

  String get optionLabel =>
      variant.isEmpty ? (defaultOption?.label ?? '') : variant;
  String get displayName => optionLabel.isEmpty ? name : '$name · $optionLabel';
  bool sameStock(_Product other) =>
      name == other.name &&
      store == other.store &&
      optionLabel == other.optionLabel;
  _Product withOption(_ProductOption option) {
    final base = catalogProduct;
    // Preserve the existing default catalog key for legacy carts and orders.
    if (option.label == base.defaultOption?.label &&
        option.price == base.price) {
      return base;
    }
    return _Product(
      name,
      category,
      store,
      option.price,
      icon,
      variant: option.label,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _Product &&
      other.name == name &&
      other.store == store &&
      other.variant == variant;
  @override
  int get hashCode => Object.hash(name, store, variant);
  final int price;
  final IconData icon;
  String get photoKey => switch (name) {
    'Premium adult dog food' => 'dogfood',
    'Rope chew toy' => 'rope',
    'Cat dry food' => 'catfood',
    'Grooming brush' => 'brush',
    _ => '',
  };
  bool fits(String species) => name.contains('dog') || name.contains('Rope')
      ? species == 'Dog'
      : name.contains('Cat')
      ? species == 'Cat'
      : true;
}

const _products = [
  _Product(
    'Premium adult dog food',
    'Food',
    'Paw Mart',
    950,
    Icons.restaurant_outlined,
    optionTitle: 'Pack size',
    options: [
      _ProductOption('1 kg', 280, 12),
      _ProductOption('4 kg', 950, 12),
      _ProductOption('10 kg', 1950, 12),
    ],
  ),
  _Product(
    'Rope chew toy',
    'Toys',
    'Paw Mart',
    180,
    Icons.toys_outlined,
    optionTitle: 'Size',
    options: [
      _ProductOption('Medium', 180, 8),
      _ProductOption('Large', 240, 8),
    ],
  ),
  _Product(
    'Cat dry food',
    'Food',
    'Pet Zone',
    420,
    Icons.restaurant_outlined,
    optionTitle: 'Pack size',
    options: [_ProductOption('1 kg', 420, 12), _ProductOption('2 kg', 780, 12)],
  ),
  _Product(
    'Grooming brush',
    'Care',
    'Pet Zone',
    140,
    Icons.spa_outlined,
    optionTitle: 'Size',
    options: [
      _ProductOption('Standard', 140, 8),
      _ProductOption('Large', 190, 8),
    ],
  ),
  _Product(
    'Pet first aid kit',
    'Health',
    'Pet Zone',
    250,
    Icons.medical_services_outlined,
  ),
];

class _Clinic {
  const _Clinic(
    this.name,
    this.area,
    this.doctor,
    this.rating,
    this.distance,
    this.open, {
    this.services = _services4,
  });
  final List<String> services;
  final String name, area, doctor, rating;
  final double distance;
  final bool open;
}

const _clinicsData = [
  _Clinic(
    'Happy Paws Veterinary',
    'Nasr City',
    'Dr. Sara Ahmed',
    '4.8',
    1.2,
    true,
    services: _extendedServices4,
  ),
  _Clinic('Vet Care Center', 'Heliopolis', 'Dr. Omar Hassan', '4.6', 4.5, true),
  _Clinic('Pet Wellness Clinic', 'Maadi', 'Dr. Nour Ali', '4.5', 9.0, false),
];

class _Care {
  _Care(this.title, this.type, this.date, this.note);
  final String title, type, note;
  String id = _newLocalId();
  String? sourceRecordId;
  // A booking link identifies a clinic-origin report in this offline demo.
  // It is not a real verification or authorization mechanism.
  String? reportBookingId;
  bool get isVisitReport => type == 'Visits' && reportBookingId != null;
  String get medicalCategory =>
      type == 'Visits' && !isVisitReport ? 'Documents' : type;
  String get medicalLabel => isVisitReport ? 'Visit report' : medicalCategory;
  bool matchesMedicalCategory(String category) =>
      category == 'All' ||
      medicalCategory == category ||
      (category == 'Documents' && document != null && !isVisitReport);
  final DateTime date;
  bool done = false;
  bool remindNext = false;
  DateTime? nextDose;
  double? visitWeight;
  String dosage = '',
      frequency = '',
      clinic = '',
      times = '',
      documentName = '',
      reminderTime = '',
      repeat = 'Never',
      documentType = '',
      vetName = '',
      recommendations = '',
      clinicalFindings = '',
      diagnosis = '';
  Uint8List? document;
  final Set<String> taken = {};
}

class _Booking {
  _Booking(
    this.clinic,
    this.pet,
    this.service,
    this.date,
    this.time,
    this.note,
  );
  final _Clinic clinic;
  final OwnerPet pet;
  final String service, note;
  String doctor = '';
  int get fee => _fee4(service);
  DateTime date;
  String time;
  String id = _newLocalId();
  String status = 'Pending';
  final List<String> messages = [];
  String review = '';
}

class _Order {
  _Order(this.id, this.items, this.delivery, this.payment, this.total);
  final int id, total;
  final Map<_Product, int> items;
  final String delivery, payment;
  String address = '';
  String status = 'Pending';
  String get store => items.keys.first.store;
}

class _Listing {
  _Listing(
    this.name,
    this.species,
    this.area,
    this.details,
    this.kind, {
    this.mine = false,
    this.photo,
  });
  String id = OwnerLocalAccountStore.newLocalId();
  String get noticeTarget => '${kind == 'Adoption' ? 'adoption' : 'lost'}:$id';
  final String name, species, area, details, kind;
  final bool mine;
  final Uint8List? photo;
  String status = 'Available';
  DateTime? observedAt;
  String markings = '', foundSituation = '';
  final List<String> activity = [];
  String requestNote = '';
  String breed = '',
      age = '',
      gender = '',
      health = '',
      vaccinations = '',
      personality = '',
      reason = '',
      neutered = 'Not sure';
  bool pickup = true,
      delivery = false,
      shareHealth = false,
      childFriendly = false;
  int deliveryFee = 0;
  String deliveryArea = '',
      method = 'Self pickup',
      address = '',
      phone = '',
      handoverDate = '';
  bool transferred = false;
  bool ownerConfirmed = false, adopterConfirmed = false;
  OwnerPet? sourcePet;
  final List<Uint8List> additionalPhotos = [];
}

class _OwnerDemo extends ChangeNotifier {
  final Map<OwnerPet, List<_Care>> records = {};
  final Map<OwnerPet, List<_WeightEntry>> weights = {};
  final Map<OwnerPet, List<_ScanEntry>> scans = {};
  final Set<_Listing> savedListings = {};
  final List<_Product> recent = [];
  final Map<OwnerPet, List<_Care>> reminders = {};
  final List<_Booking> bookings = [];
  final Map<_Product, int> cart = {};
  final List<_Order> orders = [];
  final Set<_Clinic> savedClinics = {};
  final Set<_Product> savedProducts = {};
  final List<_Notice6> notices = [];
  final Set<String> readNotices = {};
  final List<String> addresses = [];
  final List<String> searches = [];
  final List<_Listing> adoption = [
    _Listing('Milo', 'Cat', 'Cairo', 'Friendly indoor cat', 'Adoption')
      ..breed = 'Not confirmed'
      ..age = '1 year'
      ..gender = 'Female'
      ..delivery = true
      ..deliveryArea = 'Cairo'
      ..deliveryFee = 100
      ..shareHealth = true
      ..health = 'Sample health information supplied by owner'
      ..vaccinations = 'Owner reports vaccination; details not verified',
    _Listing('Max', 'Dog', 'Giza', 'Needs a loving home', 'Adoption')
      ..breed = 'Mixed breed'
      ..age = '2 years'
      ..gender = 'Male',
  ];
  final List<_Listing> lost = [
    _Listing(
      'Rocky',
      'Dog',
      'Nasr City',
      'Brown dog wearing a blue collar',
      'Lost',
    ),
    _Listing(
      'Grey cat',
      'Cat',
      'Heliopolis',
      'Found near a residential building',
      'Found',
    ),
  ];
  List<_Care> care(OwnerPet pet, bool reminder) =>
      (reminder ? reminders : records).putIfAbsent(pet, () => []);
  void change(VoidCallback action, [String? notice, String? target]) {
    action();
    if (notice != null) {
      notices.insert(0, _Notice6(notice, target: target));
    }
    notifyListeners();
  }

  int available(_Product p) {
    final sold = orders
        .where((o) => o.status != 'Cancelled')
        .fold<int>(
          0,
          (sum, o) =>
              sum +
              o.items.entries
                  .where((e) => p.sameStock(e.key))
                  .fold<int>(0, (n, e) => n + e.value),
        );
    return (_demoStock(p) - sold).clamp(0, 999).toInt();
  }

  int inCart(_Product p) => cart.entries
      .where((e) => p.sameStock(e.key))
      .fold<int>(0, (n, e) => n + e.value);
  int remaining(_Product p) => (available(p) - inCart(p)).clamp(0, 999).toInt();
  bool get cartStockValid => cart.keys.every((p) => inCart(p) <= available(p));
  bool add(_Product p, [int count = 1]) {
    if (count <= 0 || count > remaining(p)) return false;
    change(() => cart[p] = (cart[p] ?? 0) + count);
    return true;
  }

  void quantity(_Product p, int delta) => change(() {
    final n = (cart[p] ?? 0) + delta;
    if (n <= 0) {
      cart.remove(p);
    } else if (delta <= 0 || delta <= remaining(p)) {
      cart[p] = n;
    }
  });

  int get total =>
      cart.entries.fold<int>(0, (sum, e) => sum + e.key.price * e.value);
  int get count => cart.values.fold<int>(0, (sum, n) => sum + n);
  void reorder(_Order order) => change(() {
    for (final e in order.items.entries) {
      final n = e.value.clamp(0, remaining(e.key)).toInt();
      if (n > 0) cart[e.key] = (cart[e.key] ?? 0) + n;
    }
  });
}

String _day(DateTime date) =>
    '${date.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][date.month - 1]} ${date.year}';
String _money(int n) => 'EGP $n';
Widget _gap() => const SizedBox(height: 12);
Widget _demoNote() => const Text(
  'Demo data · For interface testing only',
  style: TextStyle(color: _muted, fontSize: 12),
);
Widget _field(String label, TextEditingController c, {int lines = 1}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        maxLines: lines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: _soft,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _line),
          ),
        ),
      ),
    );
Widget _chips(
  List<String> options,
  String selected,
  ValueChanged<String> change,
) => Wrap(
  spacing: 7,
  runSpacing: 4,
  children: [
    for (final v in options)
      ChoiceChip(
        label: Text(v),
        selected: v == selected,
        selectedColor: _peach,
        onSelected: (_) => change(v),
      ),
  ],
);
Widget _column(List<Widget> children) =>
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
Widget _picture(Uint8List? image, IconData icon) => ClipRRect(
  borderRadius: BorderRadius.circular(14),
  child: SizedBox(
    height: 140,
    child: image == null
        ? ColoredBox(
            color: _peach,
            child: Icon(icon, color: _rust, size: 60),
          )
        : Image.memory(
            image,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(icon, color: _rust),
          ),
  ),
);

class _OwnerFlows {
  _OwnerFlows(this.owner);
  final _OwnerHomeScreenState owner;
  _OwnerDemo get d => owner._demo;
  OwnerSession get session => owner.session;
  Future<void> page(
    String title,
    Widget child, {
    int? navigationTab,
    bool scrollContent = true,
    bool persistentNavigation = false,
    List<Widget>? actions,
  }) => owner._open(
    title,
    child,
    navigationTab: navigationTab,
    scrollContent: scrollContent,
    persistentNavigation: persistentNavigation,
    actions: actions,
  );
  Widget live(Widget Function(BuildContext) build) =>
      AnimatedBuilder(animation: d, builder: (context, _) => build(context));
  void notice(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<bool> confirm(BuildContext context, String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ) ??
      false;
  // Compact form sheets keep one-purpose edits out of the navigation stack.
  Future<List<String>?> form(
    BuildContext context,
    String title,
    List<String> labels, {
    List<String>? values,
  }) => showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (_) => _OwnerForm(title: title, labels: labels, values: values),
  );
  Future<void> editPet(OwnerPet p) => page(
    'Edit pet profile',
    Builder(
      builder: (context) => _column([
        _picture(p.photo, Icons.pets),
        _gap(),
        OutlinedButton.icon(
          onPressed: () => _changePetPhoto4(this, p, context),
          icon: const Icon(Icons.add_a_photo_outlined),
          label: const Text('Change photo'),
        ),
        _gap(),
        Text(
          '${p.species} · ${p.gender}',
          style: const TextStyle(color: _muted),
        ),
        _gap(),
        _primary('Edit details', () async {
          final v = await form(
            context,
            'Edit pet profile',
            [
              'Pet name',
              'Breed',
              'Age',
              'Weight (optional)',
              'Notes (optional)',
            ],
            values: [p.name, p.breed, p.age, p.weight, p.notes],
          );
          if (v != null && v[0].isNotEmpty) {
            d.change(() {
              p.name = v[0];
              p.breed = v[1];
              p.age = v[2];
              p.weight = v[3];
              p.notes = v[4];
            });
            if (context.mounted) Navigator.pop(context);
          }
        }),
        OutlinedButton(
          onPressed: () async {
            if (d.bookings.any(
                  (b) =>
                      b.pet == p &&
                      (b.status == 'Pending' || b.status == 'Approved'),
                ) ||
                d.adoption.any(
                  (a) =>
                      a.sourcePet == p &&
                      !['Adopted', 'Rejected', 'Closed'].contains(a.status),
                ) ||
                d.lost.any((a) => a.sourcePet == p && a.status != 'Resolved')) {
              notice(
                context,
                'Complete active bookings and listings before archiving.',
              );
              return;
            }
            if (await confirm(
              context,
              'Archive ${p.name}?',
              'Hide this pet from active care. Medical records and history are kept and can be restored.',
            )) {
              if (!context.mounted) return;
              final selected = owner.pet;
              d.change(() {
                session.archivePet(p);
                final index = session.pets.indexOf(selected ?? p);
                owner._selectedPet = index < 0 ? 0 : index;
              });
              Navigator.pop(context);
            }
          },
          child: const Text('Archive pet'),
        ),
      ]),
    ),
  );
  Future<void> records(
    OwnerPet p, {
    bool reminder = false,
    String initial = 'All',
    String? reportBookingId,
  }) => page(
    reminder ? 'Pet calendar' : 'Medical records',
    reminder
        ? _Calendar5(flows: this, initial: p)
        : _CareScreen(
            pet: p,
            data: d,
            reminder: false,
            initial: initial,
            reportBookingId: reportBookingId,
          ),
  );
  Future<void> visitReport(OwnerPet pet, _Care report) async {
    final theme = _ownerTheme4(owner.context);
    await Navigator.of(owner.context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Theme(
          data: theme,
          child: _VisitReportDetailsA(pet: pet, report: report),
        ),
      ),
    );
  }

  Future<void> calendar() => page('Pet calendar', _Calendar5(flows: this));
  Future<void> clinics() =>
      page('Find a veterinarian', _ClinicList(flows: this), navigationTab: 1);
  Future<void> clinic(_Clinic c) => page(
    'Clinic details',
    _ClinicDetails4(flows: this, clinic: c),
    navigationTab: 1,
    scrollContent: false,
  );
  Future<void> book(
    _Clinic c, {
    _Booking? previous,
    String? doctor,
    String? service,
    bool reschedule = false,
  }) => page(
    'Book appointment',
    _BookingForm(
      flows: this,
      clinic: c,
      previous: previous,
      initialDoctor: doctor,
      initialService: service,
      reschedule: reschedule,
    ),
  );
  Future<void> localClinicPortal({bool bookings = false}) async {
    Future<void> persist() async {
      if (owner._workspace.blocked) {
        throw StateError('Local workspace is protected.');
      }
      await OwnerLocalAccountStore.saveSession(session);
      await owner._workspace.schedule(force: true);
      if (owner._workspace.error.isNotEmpty) {
        throw StateError(owner._workspace.error);
      }
    }

    await Navigator.of(owner.context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ClinicOwnerPortal(
          session: session,
          showBookings: bookings,
          persistPet: persist,
          importReport: (pet, report, booking, clinic, doctor) async {
            if (owner._workspace.blocked) {
              throw StateError('Local workspace is protected.');
            }
            final id = 'local-clinic:${booking['id']}';
            final records = d.care(pet, false);
            if (!records.any((r) => r.reportBookingId == id)) {
              final record =
                  _Care(
                      booking['serviceName'] ?? 'Clinic visit',
                      'Visits',
                      ClinicData.date(booking['date']!),
                      booking['note'] ?? '',
                    )
                    ..reportBookingId = id
                    ..clinic = clinic
                    ..vetName = doctor
                    ..clinicalFindings = report['findings'] ?? ''
                    ..diagnosis = report['diagnosis'] ?? ''
                    ..recommendations = [
                      for (final key in [
                        'treatment',
                        'prescription',
                        'vaccination',
                        'lab',
                        'instructions',
                      ])
                        if ((report[key] ?? '').isNotEmpty)
                          '$key: ${report[key]}',
                    ].join('\n')
                    ..visitWeight = double.tryParse(report['weight'] ?? '')
                    ..nextDose = (report['followup'] ?? '').isEmpty
                        ? null
                        : ClinicData.date(report['followup']!);
              final path = report['attachmentPath'] ?? '';
              if (path.isNotEmpty) {
                final file = File(path);
                if (await file.exists() &&
                    await file.length() <= 10 * 1024 * 1024) {
                  record.document = await file.readAsBytes();
                  record.documentName =
                      report['attachmentName'] ?? 'Medical attachment';
                }
              }
              d.change(
                () => records.add(record),
                'Local clinic report saved',
                id,
              );
            }
            await persist();
          },
        ),
      ),
    );
  }

  Future<void> bookings() =>
      page('My bookings', _ActivityList(flows: this, orders: false));
  Future<void> booking(_Booking b) => page(
    'Appointment details',
    live(
      (context) => _column([
        _status5(
          b.status == 'Pending'
              ? 'Awaiting approval'
              : b.status == 'Approved'
              ? 'Appointment confirmed'
              : b.status == 'Done'
              ? 'Visit completed'
              : b.status,
          b.clinic.name,
        ),
        _gap(),
        _Heading(b.service, b.pet.name),
        _bookingSummary4(
          b.clinic,
          b.pet,
          b.service,
          b.doctor.isEmpty ? b.clinic.doctor : b.doctor,
          b.date,
          b.time,
          b.note,
        ),
        _gap(),
        _bookingTimeline5(b),
        _gap(),
        if (b.status == 'Pending') ...[
          const _Section('Booking messages'),
          _gap(),
          for (final m in b.messages) _box(child: Text(m)),
          _primary('Send message', () async {
            final v = await form(context, 'Reply to clinic', ['Message']);
            if (v != null && v[0].trim().isNotEmpty && b.status == 'Pending') {
              d.change(() => b.messages.add('You: ${v[0]}'));
            }
          }),
          OutlinedButton(
            onPressed: () => book(b.clinic, previous: b, reschedule: true),
            child: const Text('Reschedule'),
          ),
          ExpansionTile(
            title: const Text('Demo controls'),
            children: [
              OutlinedButton(
                onPressed: () => d.change(
                  () => b.status = 'Approved',
                  'Demo appointment approved',
                  b.id,
                ),
                child: const Text('Simulate approval (demo)'),
              ),
            ],
          ),
        ],
        if (b.status == 'Approved')
          OutlinedButton(
            onPressed: () => book(b.clinic, previous: b, reschedule: true),
            child: const Text('Reschedule'),
          ),
        if (b.status == 'Pending' || b.status == 'Approved')
          OutlinedButton(
            onPressed: () async {
              if (await confirm(
                context,
                'Cancel booking?',
                'The booking will move to History.',
              )) {
                d.change(
                  () => b.status = 'Cancelled',
                  'Demo booking cancelled',
                  b.id,
                );
              }
            },
            child: const Text('Cancel booking'),
          ),
        if (b.status == 'Approved')
          ExpansionTile(
            title: const Text('Demo controls'),
            children: [
              _primary('Simulate completed visit (demo)', () {
                if (b.status != 'Approved') return;
                d.change(
                  () {
                    final reports = d.care(b.pet, false);
                    if (!reports.any(
                      (r) => r.isVisitReport && r.reportBookingId == b.id,
                    )) {
                      reports.add(
                        _Care(
                            'Visit · ${b.service}',
                            'Visits',
                            b.date,
                            'Demo visit completed. No clinical findings or prescriptions entered.',
                          )
                          ..reportBookingId = b.id
                          ..clinic = b.clinic.name
                          ..vetName = b.doctor.isEmpty
                              ? b.clinic.doctor
                              : b.doctor,
                      );
                    }
                    b.status = 'Done';
                  },
                  'Demo visit report available',
                  b.id,
                );
              }),
            ],
          ),
        if (b.status == 'Done') ...[
          _item(
            'View visit report',
            'Open report for this appointment',
            Icons.description_outlined,
            () => records(b.pet, initial: 'Visits', reportBookingId: b.id),
          ),
          OutlinedButton(
            onPressed: () => book(b.clinic, previous: b),
            child: const Text('Book again'),
          ),
        ],
        if (b.status == 'Done' && b.review.isNotEmpty)
          _box(child: Text(b.review)),
        if (b.status == 'Done' && b.review.isEmpty)
          _primary('Write a review', () async {
            final v = await form(context, 'Write a review', [
              'Rating (1–5)',
              'Your experience',
            ]);
            if (v != null && context.mounted) {
              final n = int.tryParse(v[0]);
              if (n == null || n < 1 || n > 5 || v[1].isEmpty) {
                notice(context, 'Enter a rating from 1 to 5 and your review.');
                return;
              }
              d.change(() => b.review = '$n/5 · ${v[1]}');
              notice(context, 'Demo review submitted');
            }
          }),
      ]),
    ),
  );
  Future<void> catalog([String category = 'All']) => owner._open(
    'Pet essentials',
    _Catalog(flows: this, initial: category),
    actions: [_cartAction(this)],
    bottomNavigationBar: live(
      (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: _primary('View cart (${d.count})', cart),
        ),
      ),
    ),
  );
  Future<void> product(_Product p) {
    d.recent.remove(p);
    d.recent.insert(0, p);
    return page(
      'Product details',
      _ProductDetail(flows: this, product: p),
      navigationTab: 3,
      persistentNavigation: true,
      scrollContent: false,
      actions: [_cartAction(this)],
    );
  }

  Future<void> storeProfile(String store) => page(
    store,
    _StoreProfile5(flows: this, store: store),
    actions: [_cartAction(this)],
    navigationTab: 3,
  );

  Future<void> cart() => page(
    'Your cart',
    live(
      (context) => _column([
        if (d.cart.isEmpty)
          _emptyPanel(
            Icons.shopping_cart_outlined,
            'Your cart is empty',
            'Browse pet essentials to get started.',
          ),
        for (final store in d.cart.keys.map((p) => p.store).toSet()) ...[
          _Section(store),
          _gap(),
          for (final e in d.cart.entries.where((e) => e.key.store == store))
            _box(
              child: Row(
                children: [
                  _photoTile(e.key.photoKey, e.key.icon, 46),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${e.key.displayName}\n${_money(e.key.price * e.value)}',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Decrease ${e.key.name}',
                    onPressed: () => d.quantity(e.key, -1),
                    icon: const Icon(Icons.remove),
                  ),
                  Text('${e.value}'),
                  IconButton(
                    tooltip: 'Increase ${e.key.name}',
                    onPressed: d.remaining(e.key) <= 0
                        ? null
                        : () => d.quantity(e.key, 1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          _gap(),
        ],
        if (d.cart.isNotEmpty) ...[
          _status5(
            'Separate store orders',
            'Each store prepares its own order. Delivery fees are calculated at checkout.',
          ),
          _gap(),
          _Section('Subtotal · ${_money(d.total)}'),
          _gap(),
          _primary(
            'Checkout',
            () =>
                page('Checkout', _Checkout(flows: this), scrollContent: false),
          ),
        ],
        OutlinedButton(
          onPressed: catalog,
          child: const Text('Continue shopping'),
        ),
      ]),
    ),
  );
  Future<void> orders() =>
      page('My orders', _ActivityList(flows: this, orders: true));
  Future<void> order(_Order o) => page(
    'Track order',
    live(
      (context) => _column([
        _status5(o.status, 'Order PC-${o.id} · ${o.store}'),
        _gap(),
        const _Section('Your items'),
        _gap(),
        for (final e in o.items.entries)
          _item(
            e.key.displayName,
            '${e.value} × ${_money(e.key.price)}',
            e.key.icon,
            () => product(e.key),
          ),
        _box(
          child: _column([
            const _Section('Order summary'),
            _detail4(Icons.local_shipping_outlined, 'Fulfilment', o.delivery),
            _detail4(Icons.payments_outlined, 'Payment', o.payment),
            if (o.address.isNotEmpty)
              _detail4(
                Icons.location_on_outlined,
                'Delivery address',
                o.address,
              ),
            _detail4(
              Icons.shopping_bag_outlined,
              'Products',
              _money(
                o.items.entries.fold<int>(
                  0,
                  (n, e) => n + e.key.price * e.value,
                ),
              ),
            ),
            _detail4(
              Icons.local_shipping_outlined,
              'Delivery',
              _money(
                o.total -
                    o.items.entries.fold<int>(
                      0,
                      (n, e) => n + e.key.price * e.value,
                    ),
              ),
            ),
            const Divider(color: _line),
            _detail4(Icons.payments_outlined, 'Total', _money(o.total)),
          ]),
        ),
        _gap(),
        _orderTimeline(o),
        _gap(),
        if (o.status == 'Pending')
          _primary(
            'Simulate order accepted (demo)',
            () => d.change(
              () => o.status = 'Preparing',
              'Demo order accepted',
              o.id.toString(),
            ),
          ),
        if (o.status == 'Preparing')
          _primary(
            'Simulate ready (demo)',
            () => d.change(
              () => o.status = o.delivery == 'Store pickup'
                  ? 'Ready for pickup'
                  : 'Out for delivery',
            ),
          ),
        if (o.status == 'Out for delivery' || o.status == 'Ready for pickup')
          _primary(
            'Confirm received (demo)',
            () => d.change(
              () => o.status = 'Delivered',
              'Demo order completed',
              o.id.toString(),
            ),
          ),
        if (o.status == 'Delivered')
          _primary('Reorder', () {
            d.reorder(o);
            cart();
          }),
      ]),
    ),
  );
  Future<void> listings(bool adoption) => page(
    adoption ? 'Adopt a pet' : 'Lost & found',
    _ListingList(flows: this, adoption: adoption),
  );
  Future<void> listing(_Listing a) => page(
    a.kind == 'Adoption' ? 'Meet ${a.name}' : a.name,
    _ListingDetail(flows: this, listing: a),
  );
  Future<void> createListing(bool adoption) => page(
    adoption ? 'Create adoption listing' : 'Report lost or found pet',
    _ListingForm(flows: this, adoption: adoption),
  );
  Future<void> favorites() => page(
    'Favorites',
    live(
      (context) => _column([
        const _Section('Clinics'),
        _gap(),
        for (final c in d.savedClinics)
          _item(
            c.name,
            c.area,
            Icons.medical_services_outlined,
            () => clinic(c),
          ),
        const _Section('Adoption'),
        _gap(),
        for (final a in d.savedListings.where(_publicListing6))
          _item(a.name, a.area, Icons.pets, () => listing(a)),
        const _Section('Products'),
        _gap(),
        for (final p in d.savedProducts)
          _item(p.name, _money(p.price), p.icon, () => product(p)),
        if (d.savedClinics.isEmpty &&
            d.savedProducts.isEmpty &&
            d.savedListings.isEmpty)
          _emptyPanel(
            Icons.favorite_border,
            'No favorites yet',
            'Save clinics and products here.',
          ),
      ]),
    ),
  );
  Future<void> notifications() =>
      page('Notifications', _Activity5(flows: this));
  Future<void> search() => page(
    'Search',
    _OwnerSearch(
      recent: d.searches,
      actions: [
        (
          'Veterinary clinics',
          'Book a visit',
          Icons.medical_services_outlined,
          clinics,
        ),
        (
          'Pet store',
          'Food, toys and essentials',
          Icons.shopping_bag_outlined,
          catalog,
        ),
        (
          'Adoption',
          'Find a companion',
          Icons.favorite_border,
          () => listings(true),
        ),
        (
          'Lost & found',
          'Help reunite pets',
          Icons.search,
          () => listings(false),
        ),
        (
          'AI Scan',
          'Photo screening only',
          Icons.center_focus_strong,
          owner._scan,
        ),
        for (final c in _clinicsData)
          (c.name, c.area, Icons.medical_services_outlined, () => clinic(c)),
        for (final p in _products)
          (p.name, '${p.category} · ${p.store}', p.icon, () => product(p)),
        for (final p in session.pets)
          (p.name, p.breed, Icons.pets, () => owner._passport(p)),
        for (final a in [...d.adoption, ...d.lost].where(_publicListing6))
          (a.name, '${a.kind} · ${a.area}', Icons.pets, () => listing(a)),
      ],
    ),
  );
}

class _OwnerForm extends StatefulWidget {
  const _OwnerForm({required this.title, required this.labels, this.values});
  final String title;
  final List<String> labels;
  final List<String>? values;
  @override
  State<_OwnerForm> createState() => _OwnerFormState();
}

class _OwnerFormState extends State<_OwnerForm> {
  late final List<TextEditingController> controllers = [
    for (var i = 0; i < widget.labels.length; i++)
      TextEditingController(text: widget.values?[i] ?? ''),
  ];
  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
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
          _Section(widget.title),
          _gap(),
          for (var i = 0; i < controllers.length; i++)
            _field(widget.labels[i], controllers[i]),
          _primary(
            'Save',
            () => Navigator.pop(
              context,
              controllers.map((c) => c.text.trim()).toList(),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ClinicList extends StatefulWidget {
  const _ClinicList({required this.flows});
  final _OwnerFlows flows;
  @override
  State<_ClinicList> createState() => _ClinicListState();
}

class _ClinicListState extends State<_ClinicList> {
  String query = '', distance = 'Any', sort = 'Nearest';
  bool open = false, map = false;
  @override
  Widget build(BuildContext context) {
    final list = _clinicsData
        .where(
          (c) =>
              '${c.name} ${c.area} ${c.doctor}'.toLowerCase().contains(query) &&
              (!open || c.open) &&
              (distance == 'Any' || c.distance <= int.parse(distance)),
        )
        .toList();
    if (sort == 'Highest rated') {
      list.sort(
        (a, b) => double.parse(b.rating).compareTo(double.parse(a.rating)),
      );
    } else {
      list.sort((a, b) => a.distance.compareTo(b.distance));
    }
    return _column([
      OutlinedButton.icon(
        onPressed: () => widget.flows.localClinicPortal(),
        icon: const Icon(Icons.medical_services_outlined),
        label: const Text('Local clinic directory'),
      ),
      _gap(),
      _demoNote(),
      _gap(),
      TextField(
        onChanged: (v) => setState(() => query = v.toLowerCase().trim()),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Clinic, specialty or area',
          border: OutlineInputBorder(),
        ),
      ),
      _gap(),
      Wrap(
        spacing: 8,
        children: [
          FilterChip(
            label: const Text('Open now'),
            selected: open,
            onSelected: (v) => setState(() => open = v),
          ),
          ActionChip(
            label: Text('Distance: $distance'),
            onPressed: () async {
              final v = await showModalBottomSheet<String>(
                context: context,
                builder: (ctx) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final x in ['1', '5', '10', 'Any'])
                        ListTile(
                          title: Text(x == 'Any' ? x : '$x km'),
                          onTap: () => Navigator.pop(ctx, x),
                        ),
                    ],
                  ),
                ),
              );
              if (v != null && mounted) setState(() => distance = v);
            },
          ),
          ActionChip(
            label: Text(map ? 'List view' : 'Map view'),
            onPressed: () => setState(() => map = !map),
          ),
        ],
      ),
      _gap(),
      if (map) ...[
        _box(
          color: _soft,
          child: Column(
            children: [
              const Text('Sample map · not live navigation'),
              SizedBox(
                height: 170,
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _MapSketch())),
                    for (var i = 0; i < list.length; i++)
                      Align(
                        alignment: Alignment(-.7 + i * .65, -.5 + i * .5),
                        child: IconButton(
                          tooltip: list[i].name,
                          onPressed: () => widget.flows.clinic(list[i]),
                          icon: const Icon(
                            Icons.location_on,
                            color: _rust,
                            size: 34,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _gap(),
      ],
      _Section('Clinics near you · ${list.length}'),
      _chips(
        ['Nearest', 'Highest rated'],
        sort,
        (v) => setState(() => sort = v),
      ),
      _gap(),
      for (final c in list) ...[_clinicCard5(widget.flows, c), _gap()],
      if (list.isEmpty)
        _emptyPanel(Icons.search, 'No results', 'Try another filter.'),
    ]);
  }
}

class _MapSketch extends CustomPainter {
  _MapSketch();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE5D8CF)
      ..strokeWidth = 9;
    for (var i = 1; i < 5; i++) {
      canvas.drawLine(
        Offset(size.width * i / 5, 0),
        Offset(size.width * i / 5 - 25, size.height),
        p,
      );
      canvas.drawLine(
        Offset(0, size.height * i / 5),
        Offset(size.width, size.height * i / 5 + 18),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Widget _bookingSelection(
  String label,
  String value,
  IconData icon, {
  required String subtitle,
  VoidCallback? onChange,
}) => _box(
  child: Row(
    children: [
      _iconTile(icon),
      const SizedBox(width: 12),
      Expanded(
        child: _column([
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
          Text(
            value,
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
          Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
        ]),
      ),
      if (onChange != null)
        TextButton(onPressed: onChange, child: const Text('Change')),
    ],
  ),
);

class _BookingForm extends StatefulWidget {
  const _BookingForm({
    required this.flows,
    required this.clinic,
    this.previous,
    this.initialDoctor,
    this.initialService,
    this.reschedule = false,
  });
  final _OwnerFlows flows;
  final _Clinic clinic;
  final _Booking? previous;
  final String? initialDoctor, initialService;
  final bool reschedule;
  @override
  State<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<_BookingForm> {
  OwnerPet? pet;
  late String service, doctor;
  String time = '';
  late DateTime date;
  bool review = false, submitting = false;
  bool _changeService = false, _changeDoctor = false;
  bool get _hasService =>
      widget.initialService != null || widget.previous != null;
  bool get _hasDoctor =>
      widget.initialDoctor != null ||
      (widget.previous?.doctor.isNotEmpty ?? false);
  final note = TextEditingController();
  DateTime get today => DateUtils.dateOnly(DateTime.now());
  @override
  void initState() {
    super.initState();
    final old = widget.previous, pets = widget.flows.session.pets;
    pet = pets.contains(old?.pet)
        ? old!.pet
        : pets.isEmpty
        ? null
        : pets.first;
    service =
        widget.initialService ?? old?.service ?? widget.clinic.services.first;
    doctor =
        widget.initialDoctor ??
        ((old?.doctor.isNotEmpty ?? false)
            ? old!.doctor
            : 'Any available doctor');
    date = widget.reschedule && old != null && !old.date.isBefore(today)
        ? DateUtils.dateOnly(old.date)
        : today.add(const Duration(days: 1));
    if (old != null) {
      note.text = old.note;
    }
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  List<String> get slots => _slots4(
    widget.flows,
    widget.clinic,
    doctor,
    date,
    except: widget.reschedule ? widget.previous : null,
  );
  Future<void> chooseDate() async {
    final v = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
    );
    if (v != null && mounted) {
      setState(() {
        date = v;
        time = '';
      });
    }
  }

  void submit() {
    if (submitting || pet == null || !slots.contains(time)) {
      return;
    }
    final d = widget.flows.d;
    if (d.bookings.any(
      (b) =>
          b != (widget.reschedule ? widget.previous : null) &&
          b.pet == pet &&
          DateUtils.isSameDay(b.date, date) &&
          b.time == time &&
          ['Pending', 'Approved'].contains(b.status),
    )) {
      widget.flows.notice(
        context,
        'This pet already has an appointment at that time.',
      );
      return;
    }
    submitting = true;
    final actualDoctor = doctor == 'Any available doctor'
        ? _doctors4(widget.clinic).firstWhere(
            (name) => _slots4(
              widget.flows,
              widget.clinic,
              name,
              date,
              except: widget.reschedule ? widget.previous : null,
            ).contains(time),
          )
        : doctor;
    if (widget.reschedule && widget.previous != null) {
      final b = widget.previous!;
      d.change(
        () {
          b.date = date;
          b.time = time;
          b.doctor = actualDoctor;
          b.status = 'Pending';
        },
        'Demo appointment rescheduled',
        b.id,
      );
      Navigator.pop(context);
      return;
    }
    final b = _Booking(
      widget.clinic,
      pet!,
      service,
      date,
      time,
      note.text.trim(),
    )..doctor = actualDoctor;
    d.change(() => d.bookings.add(b), 'Demo appointment requested', b.id);
    Navigator.pop(context);
    widget.flows.booking(b);
  }

  @override
  Widget build(BuildContext context) => _column([
    _demoNote(),
    _gap(),
    _Heading(
      widget.clinic.name,
      review
          ? 'Step 2 of 2 · Review booking'
          : 'Step 1 of 2 · Appointment details',
    ),
    LinearProgressIndicator(
      value: review ? 1 : 0.5,
      color: _rust,
      backgroundColor: _line,
    ),
    _gap(),
    if (review) ...[
      _bookingSummary4(
        widget.clinic,
        pet!,
        service,
        doctor,
        date,
        time,
        note.text,
      ),
      _gap(),
      _status5(
        'Awaiting clinic approval',
        'The appointment is confirmed only after the clinic accepts your request.',
      ),
      _gap(),
      _primary(widget.reschedule ? 'Confirm new time' : 'Send request', submit),
      OutlinedButton(
        onPressed: () => setState(() => review = false),
        child: const Text('Edit details'),
      ),
    ] else ...[
      if (widget.reschedule || (_hasService && !_changeService))
        _bookingSelection(
          'Selected service',
          service,
          Icons.medical_services_outlined,
          subtitle: 'Estimated ${_money(_fee4(service))}',
          onChange: widget.reschedule
              ? null
              : () => setState(() => _changeService = true),
        )
      else ...[
        const _Section('Select service'),
        _gap(),
        for (final s in widget.clinic.services)
          _choice4(
            s,
            _money(_fee4(s)),
            s == service,
            () => setState(() {
              service = s;
              if (_hasService) {
                _changeService = false;
              }
            }),
          ),
      ],
      _gap(),
      const _Section('Who needs care?'),
      _gap(),
      if (widget.reschedule && pet != null)
        _item(
          pet!.name,
          pet!.breed,
          Icons.pets,
          () {},
          leading: _petPhoto(pet!, 46),
        )
      else
        for (final p in widget.flows.session.pets)
          _choice4(
            p.name,
            p.breed,
            p == pet,
            () => setState(() => pet = p),
            leading: _petPhoto(p, 42),
          ),
      if (pet == null)
        _emptyPanel(
          Icons.pets,
          'Add a pet first',
          'Return to My pets before booking.',
        ),
      _gap(),
      if (_hasDoctor && !_changeDoctor)
        _bookingSelection(
          'Selected doctor',
          doctor,
          Icons.person_outline,
          subtitle: 'Demo availability',
          onChange: () => setState(() => _changeDoctor = true),
        )
      else ...[
        const _Section('Select doctor'),
        _gap(),
        for (final name in [
          'Any available doctor',
          ..._doctors4(widget.clinic),
        ])
          _choice4(
            name,
            'Demo availability',
            doctor == name,
            () => setState(() {
              doctor = name;
              time = '';
              if (_hasDoctor) {
                _changeDoctor = false;
              }
            }),
          ),
      ],
      _gap(),
      _sectionLink('Choose date', chooseDate),
      Text(_day(date), style: const TextStyle(color: _muted)),
      _gap(),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < 7; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    _day(today.add(Duration(days: i)))
                        .split(' ')
                        .take(2)
                        .join(' '),
                  ),
                  selected: DateUtils.isSameDay(
                    date,
                    today.add(Duration(days: i)),
                  ),
                  onSelected: (_) => setState(() {
                    date = today.add(Duration(days: i));
                    time = '';
                  }),
                ),
              ),
          ],
        ),
      ),
      _gap(),
      const _Section('Available times'),
      _gap(),
      if (slots.isEmpty)
        _emptyPanel(
          Icons.event_busy,
          'No times available',
          'Choose another day or doctor.',
        ),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final s in _times4)
            ChoiceChip(
              label: Text(s),
              selected: s == time,
              onSelected: slots.contains(s)
                  ? (_) => setState(() => time = s)
                  : null,
            ),
        ],
      ),
      _gap(),
      if (!widget.reschedule)
        _field('Reason for visit (optional)', note, lines: 2),
      _box(
        color: _peach,
        child: Row(
          children: [
            const Expanded(child: Text('Estimated fee')),
            Text(
              _money(_fee4(service)),
              style: const TextStyle(
                color: _rust,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      _gap(),
      FilledButton(
        onPressed: pet == null || !slots.contains(time)
            ? null
            : () => setState(() => review = true),
        child: const Text('Review booking'),
      ),
    ],
  ]);
}

class _Catalog extends StatefulWidget {
  const _Catalog({required this.flows, required this.initial});
  final _OwnerFlows flows;
  final String initial;
  @override
  State<_Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<_Catalog> {
  late String category = widget.initial;
  String query = '',
      store = 'All stores',
      species = 'All pets',
      sort = 'Recommended';
  @override
  Widget build(BuildContext context) => widget.flows.live((context) {
    final list = _products
        .where(
          (p) =>
              (category == 'All' || category == p.category) &&
              (store == 'All stores' || p.store == store) &&
              (species == 'All pets' || p.fits(species)) &&
              '${p.name} ${p.store} ${p.category}'.toLowerCase().contains(
                query,
              ),
        )
        .toList();
    if (sort == 'Price low to high') {
      list.sort((a, b) => a.price.compareTo(b.price));
    }
    return _column([
      _demoNote(),
      _gap(),
      TextField(
        onChanged: (v) => setState(() => query = v.toLowerCase().trim()),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search products',
          border: OutlineInputBorder(),
        ),
      ),
      _gap(),
      _chips(
        ['All', 'Food', 'Toys', 'Health', 'Care'],
        category,
        (v) => setState(() => category = v),
      ),
      _gap(),
      _chips(
        ['All pets', 'Dog', 'Cat', 'Bird', 'Other'],
        species,
        (v) => setState(() => species = v),
      ),
      _gap(),
      _chips(
        ['All stores', 'Paw Mart', 'Pet Zone'],
        store,
        (v) => setState(() => store = v),
      ),
      _gap(),
      _chips(
        ['Recommended', 'Price low to high'],
        sort,
        (v) => setState(() => sort = v),
      ),
      _gap(),
      _Section('Available products · ${list.length}'),
      _gap(),
      _productGrid(widget.flows, list),
      if (list.isEmpty)
        _emptyPanel(
          Icons.search,
          'No results',
          'Change the search or category.',
        ),
      _gap(),
    ]);
  });
}

class _Checkout extends StatefulWidget {
  const _Checkout({required this.flows});
  final _OwnerFlows flows;
  @override
  State<_Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<_Checkout> {
  final methods = <String, String>{};
  String payment = 'Cash on delivery';
  String? governorate, area;
  final address = TextEditingController();
  bool submitting = false;
  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  void _useAddress(String value) {
    // New addresses use the existing structured string format. Legacy free
    // text is retained, but its delivery area must be explicitly confirmed.
    final parts = value.split(',').map((x) => x.trim()).toList();
    setState(() {
      governorate = null;
      area = null;
      address.text = value;
      if (parts.length >= 3 &&
          (OwnerPreviewRules.deliveryAreas[parts.last]?.contains(
                parts[parts.length - 2],
              ) ??
              false)) {
        governorate = parts.last;
        area = parts[parts.length - 2];
        address.text = parts.take(parts.length - 2).join(', ');
      }
    });
  }

  Widget _addressPicker({
    required Key key,
    required String label,
    required String placeholder,
    required String? value,
    required List<String> options,
    required ValueChanged<String> onChanged,
  }) => _column([
    Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
    const SizedBox(height: 6),
    OutlinedButton(
      key: key,
      onPressed: options.isEmpty
          ? null
          : () async {
              final selected = await showModalBottomSheet<String>(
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
                      padding: const EdgeInsets.all(16),
                      children: [
                        _Section('Select ${label.toLowerCase()}'),
                        _gap(),
                        for (final option in options)
                          ListTile(
                            title: Text(option),
                            trailing: option == value
                                ? const Icon(Icons.check, color: _rust)
                                : null,
                            onTap: () => Navigator.pop(sheetContext, option),
                          ),
                      ],
                    ),
                  ),
                ),
              );
              if (selected != null && mounted) {
                onChanged(selected);
              }
            },
      child: Row(
        children: [
          Expanded(
            child: Text(
              value ?? placeholder,
              style: TextStyle(color: value == null ? _muted : _ink),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.keyboard_arrow_down, color: _muted),
        ],
      ),
    ),
  ]);

  Widget _choice(
    IconData icon,
    String title,
    String subtitle,
    bool selected,
    VoidCallback onTap,
  ) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: selected ? _peach : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: selected ? _rust : _line),
      ),
      child: Row(
        children: [
          Icon(icon, color: selected ? _rust : _muted),
          const SizedBox(width: 10),
          Expanded(
            child: _column([
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                subtitle,
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
            ]),
          ),
          Icon(
            selected ? Icons.check_circle : Icons.radio_button_unchecked,
            color: selected ? _rust : _muted,
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => widget.flows.live((context) {
    final d = widget.flows.d;
    final stores = d.cart.keys.map((p) => p.store).toSet();
    String method(String s) => methods[s] ?? 'Home delivery';
    final delivering = stores.any((s) => method(s) == 'Home delivery');
    final deliveryAddress = OwnerPreviewRules.structuredAddress(
      governorate,
      area,
      address.text,
    );
    int? rate(String s) => method(s) == 'Store pickup'
        ? 0
        : deliveryAddress == null
        ? null
        : _deliveryFee6(s, governorate!);
    final fee = stores.fold<int>(0, (n, s) => n + (rate(s) ?? 0));
    final valid = stores.isNotEmpty && stores.every((s) => rate(s) != null);
    final stockValid = d.cartStockValid;
    final total = d.total + fee;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              _demoNote(),
              _gap(),
              const _Heading(
                'Review your order',
                'Cart  /  Checkout  /  Confirmation',
              ),
              const _Section('Delivery & pickup'),
              _gap(),
              for (final store in stores) ...[
                _box(
                  child: _column([
                    Row(
                      children: [
                        const Icon(Icons.storefront_outlined, color: _rust),
                        const SizedBox(width: 8),
                        Expanded(child: _Section(store)),
                        Text(
                          '${d.cart.entries.where((e) => e.key.store == store).fold<int>(0, (n, e) => n + e.value)} items',
                          style: const TextStyle(color: _muted),
                        ),
                      ],
                    ),
                    _gap(),
                    _choice(
                      Icons.local_shipping_outlined,
                      'Home delivery',
                      method(store) == 'Home delivery' && rate(store) != null
                          ? _money(rate(store)!)
                          : 'Fee depends on delivery area',
                      method(store) == 'Home delivery',
                      () => setState(() => methods[store] = 'Home delivery'),
                    ),
                    const SizedBox(height: 8),
                    _choice(
                      Icons.shopping_bag_outlined,
                      'Store pickup',
                      'Free · Collect from this store',
                      method(store) == 'Store pickup',
                      () => setState(() => methods[store] = 'Store pickup'),
                    ),
                  ]),
                ),
                _gap(),
              ],
              if (delivering) ...[
                const _Section('Delivery address'),
                _gap(),
                _box(
                  child: _column([
                    if (d.addresses.isNotEmpty) ...[
                      const Text(
                        'Saved addresses',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      for (final saved in d.addresses)
                        TextButton(
                          onPressed: () => _useAddress(saved),
                          child: Text(saved, textAlign: TextAlign.start),
                        ),
                      const Divider(color: _line),
                    ],
                    const Text(
                      'Demo coverage: selected areas in Cairo and Giza.',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    _gap(),
                    _addressPicker(
                      key: const Key('checkout_governorate'),
                      label: 'Governorate',
                      placeholder: 'Select governorate',
                      value: governorate,
                      options: OwnerPreviewRules.deliveryAreas.keys.toList(),
                      onChanged: (value) => setState(() {
                        if (governorate != value) {
                          governorate = value;
                          area = null;
                        }
                      }),
                    ),
                    _gap(),
                    _addressPicker(
                      key: const Key('checkout_area'),
                      label: 'City / area',
                      placeholder: governorate == null
                          ? 'Select governorate first'
                          : 'Select city / area',
                      value: area,
                      options:
                          OwnerPreviewRules.deliveryAreas[governorate] ??
                          const <String>[],
                      onChanged: (value) => setState(() => area = value),
                    ),
                    _gap(),
                    TextField(
                      controller: address,
                      onChanged: (_) => setState(() {}),
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Street, building and apartment',
                      ),
                    ),
                    if (deliveryAddress != null &&
                        !d.addresses.contains(deliveryAddress))
                      TextButton.icon(
                        onPressed: () =>
                            d.change(() => d.addresses.add(deliveryAddress)),
                        icon: const Icon(Icons.bookmark_border),
                        label: const Text('Save this address'),
                      ),
                  ]),
                ),
                _gap(),
              ],
              const _Section('Payment method'),
              _gap(),
              _box(
                child: _column([
                  _choice(
                    Icons.payments_outlined,
                    'Cash on delivery',
                    'Pay when you receive or collect your order',
                    payment == 'Cash on delivery',
                    () => setState(() => payment = 'Cash on delivery'),
                  ),
                  const SizedBox(height: 8),
                  _choice(
                    Icons.credit_card,
                    'Visa (demo)',
                    'No real card details or charges',
                    payment == 'Visa (demo)',
                    () => setState(() => payment = 'Visa (demo)'),
                  ),
                  if (payment == 'Visa (demo)') ...[
                    _gap(),
                    const Text('Demo card ending 4242 · No real payment.'),
                  ],
                ]),
              ),
              _gap(),
              const _Section('Order summary'),
              _gap(),
              _box(
                child: _column([
                  for (final e in d.cart.entries) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text('${e.key.displayName} × ${e.value}'),
                        ),
                        Text(_money(e.key.price * e.value)),
                      ],
                    ),
                    _gap(),
                  ],
                  const Divider(color: _line),
                  _detail4(
                    Icons.shopping_bag_outlined,
                    'Subtotal',
                    _money(d.total),
                  ),
                  for (final store in stores)
                    _detail4(
                      Icons.local_shipping_outlined,
                      store,
                      rate(store) == null
                          ? 'Choose area'
                          : rate(store) == 0
                          ? 'Free'
                          : _money(rate(store)!),
                    ),
                  const Divider(color: _line),
                  _detail4(
                    Icons.payments_outlined,
                    'Total',
                    valid ? _money(total) : 'Pending address',
                  ),
                  Text(
                    stores.length == 1
                        ? 'One store order will be created.'
                        : '${stores.length} separate store orders will be created.',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ]),
              ),
              if (!stockValid)
                const Text(
                  'Stock changed. Return to your cart to update quantities.',
                ),
            ],
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: _column([
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    valid ? _money(total) : 'Choose delivery area',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: _rust,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('checkout_place_order'),
              onPressed: submitting || !valid || !stockValid
                  ? null
                  : () {
                      if (!d.cartStockValid || d.cart.isEmpty) return;
                      setState(() => submitting = true);
                      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
                      d.change(() {
                        for (final store in stores) {
                          final items = Map<_Product, int>.fromEntries(
                            d.cart.entries.where((e) => e.key.store == store),
                          );
                          final sum =
                              items.entries.fold<int>(
                                0,
                                (n, e) => n + e.key.price * e.value,
                              ) +
                              rate(store)!;
                          d.orders.insert(
                            0,
                            _Order(
                                1001 + d.orders.length,
                                items,
                                method(store),
                                payment,
                                sum,
                              )
                              ..address = method(store) == 'Home delivery'
                                  ? deliveryAddress!
                                  : '',
                          );
                        }
                        d.cart.clear();
                      }, 'Demo order request sent');
                      Navigator.pop(context);
                      widget.flows.orders();
                    },
              child: const Text('Place demo order'),
            ),
          ]),
        ),
      ],
    );
  });
}

class _ActivityList extends StatefulWidget {
  const _ActivityList({required this.flows, required this.orders});
  final _OwnerFlows flows;
  final bool orders;
  @override
  State<_ActivityList> createState() => _ActivityListState();
}

class _ActivityListState extends State<_ActivityList> {
  String filter = 'Active';
  @override
  Widget build(BuildContext context) => widget.flows.live((context) {
    final d = widget.flows.d;
    final orders = d.orders
        .where((o) => (o.status == 'Delivered') == (filter == 'History'))
        .toList();
    final bookings = d.bookings
        .where(
          (b) =>
              (b.status == 'Done' ||
                  b.status == 'Cancelled' ||
                  b.status == 'Rejected') ==
              (filter == 'History'),
        )
        .toList();
    return _column([
      if (!widget.orders) ...[
        OutlinedButton.icon(
          onPressed: () => widget.flows.localClinicPortal(bookings: true),
          icon: const Icon(Icons.medical_services_outlined),
          label: const Text('Local clinic bookings'),
        ),
        _gap(),
      ],
      _chips(['Active', 'History'], filter, (v) => setState(() => filter = v)),
      _gap(),
      if (widget.orders) ...[
        for (final o in orders) ...[_orderCard5(widget.flows, o), _gap()],
        if (orders.isEmpty)
          _emptyPanel(
            Icons.inventory_2_outlined,
            'No ${filter.toLowerCase()} orders',
            'Orders appear here after checkout.',
          ),
      ] else ...[
        for (final b in bookings) ...[_bookingCard5(widget.flows, b), _gap()],
        if (bookings.isEmpty)
          _emptyPanel(
            Icons.calendar_today_outlined,
            'No ${filter.toLowerCase()} bookings',
            'Appointments appear here after booking.',
          ),
      ],
    ]);
  });
}

class _ListingList extends StatefulWidget {
  const _ListingList({required this.flows, required this.adoption});
  final _OwnerFlows flows;
  final bool adoption;
  @override
  State<_ListingList> createState() => _ListingListState();
}

class _ListingListState extends State<_ListingList> {
  String query = '', filter = 'All';
  bool ownerDelivery = false, compatibility = false;
  @override
  Widget build(BuildContext context) => widget.flows.live((context) {
    final items =
        (widget.adoption ? widget.flows.d.adoption : widget.flows.d.lost)
            .where(
              (a) =>
                  '${a.name} ${a.species} ${a.area} ${a.details}'
                      .toLowerCase()
                      .contains(query) &&
                  (filter == 'All' ||
                      filter == 'My listings' && a.mine ||
                      filter == 'My requests' &&
                          !a.mine &&
                          a.requestNote.isNotEmpty ||
                      filter == a.kind ||
                      filter == a.species) &&
                  ((filter == 'My listings' ||
                          filter == 'My requests' ||
                          _publicListing6(a)) &&
                      (!widget.adoption ||
                          ((!ownerDelivery || a.delivery) &&
                              (!compatibility || a.childFriendly)))),
            )
            .toList();
    return _column([
      _demoNote(),
      _gap(),
      if (widget.adoption)
        _box(
          color: _peach,
          child: Row(
            children: [
              const Expanded(
                child: _Heading(
                  'Give them a home',
                  'Free adoption · Safe handover',
                ),
              ),
              const SizedBox(width: 8),
              _photoTile('adoption', Icons.pets, 92),
            ],
          ),
        )
      else
        Row(
          children: [
            _quick(
              'I lost my pet',
              Icons.search,
              () => widget.flows.page(
                'Report lost or found pet',
                _ListingForm(
                  flows: widget.flows,
                  adoption: false,
                  initialKind: 'Lost',
                ),
              ),
            ),
            _quick(
              'I found a pet',
              Icons.location_on_outlined,
              () => widget.flows.page(
                'Report lost or found pet',
                _ListingForm(
                  flows: widget.flows,
                  adoption: false,
                  initialKind: 'Found',
                ),
              ),
            ),
          ],
        ),
      _gap(),
      TextField(
        onChanged: (v) => setState(() => query = v.toLowerCase().trim()),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search area or pet',
          border: OutlineInputBorder(),
        ),
      ),
      _gap(),
      _chips(
        widget.adoption
            ? [
                'All',
                'Dog',
                'Cat',
                'Bird',
                'Other',
                'My listings',
                'My requests',
              ]
            : ['All', 'Lost', 'Found', 'My listings'],
        filter,
        (v) => setState(() => filter = v),
      ),
      if (widget.adoption)
        Wrap(
          spacing: 6,
          children: [
            FilterChip(
              label: const Text('Owner delivery'),
              selected: ownerDelivery,
              onSelected: (v) => setState(() => ownerDelivery = v),
            ),
            FilterChip(
              label: const Text('Reported child-friendly'),
              selected: compatibility,
              onSelected: (v) => setState(() => compatibility = v),
            ),
          ],
        ),
      _gap(),
      _primary(
        widget.adoption
            ? 'Create adoption listing'
            : 'Report lost or found pet',
        () => widget.flows.createListing(widget.adoption),
      ),
      _gap(),
      if (widget.adoption)
        _listingGrid(widget.flows, items)
      else
        for (final a in items) ...[_lostCard5(widget.flows, a), _gap()],
      if (items.isEmpty)
        _emptyPanel(Icons.search, 'No listings', 'Try another filter.'),
    ]);
  });
}
