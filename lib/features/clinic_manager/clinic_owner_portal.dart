part of 'clinic_operations.dart';

/// Separate local clinic directory so existing sample clinics and bookings are
/// not migrated or overwritten. Uses the same registry as the clinic workspace.
class ClinicOwnerPortal extends StatefulWidget {
  const ClinicOwnerPortal({
    super.key,
    required this.session,
    required this.persistPet,
    required this.importReport,
    this.showBookings = false,
  });
  final OwnerSession session;
  final Future<void> Function() persistPet;
  final Future<void> Function(
    OwnerPet pet,
    ClinicRow report,
    ClinicRow booking,
    String clinic,
    String doctor,
  )
  importReport;
  final bool showBookings;
  @override
  State<ClinicOwnerPortal> createState() => _ClinicOwnerPortalState();
}

class _ClinicOwnerPortalState extends State<ClinicOwnerPortal> {
  ClinicData? _data;
  bool _busy = false;
  String _error = '';
  late bool _bookings = widget.showBookings;
  String? _branchId, _visitId, _publicBranchId;
  String _directoryQuery = '';
  String get _ownerId => widget.session.id;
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
      if (mounted) setState(() => _data = data);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load local clinics.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _change(void Function(ClinicData) action) async {
    if (_busy) throw StateError('Please wait.');
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      // Reload before every write so a previous role's data is never overwritten.
      final next = await ClinicData.load();
      action(next);
      await next.save();
      if (mounted) setState(() => _data = next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    }
  }

  Widget _card(List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
  Widget _title(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      color: _ink,
    ),
  );
  Widget _note(String text) => Text(
    text,
    style: const TextStyle(color: _muted, fontSize: 13, height: 1.4),
  );
  Widget _button(String label, VoidCallback action, {bool outline = false}) =>
      outline
      ? OutlinedButton(onPressed: _busy ? null : action, child: Text(label))
      : FilledButton(onPressed: _busy ? null : action, child: Text(label));
  Future<void> _form(
    String title,
    List<_Field> fields,
    Future<void> Function(ClinicRow) save, {
    ClinicRow? initial,
    List<String> Function(ClinicRow)? slotOptions,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ClinicForm(
          title: title,
          fields: fields,
          initial: initial ?? {},
          save: save,
          slotOptions: slotOptions,
        ),
      ),
    );
  }

  String _species(OwnerPet pet, ClinicBranch branch) {
    final aliases = {
      'dog': 'Dogs',
      'cat': 'Cats',
      'bird': 'Birds',
      'rabbit': 'Rabbits',
      'reptile': 'Reptiles',
      'horse': 'Horses',
      'hamster': 'Small mammals',
      'guinea pig': 'Small mammals',
    };
    final accepted = (branch.profile['species'] ?? '').split(', ');
    final raw = pet.species.trim().toLowerCase();
    for (final s in accepted) {
      if (s.toLowerCase() == raw) return s;
    }
    final mapped = aliases[raw];
    if (mapped != null && accepted.contains(mapped)) return mapped;
    if (mapped == null && accepted.contains('Other')) return 'Other';
    return '';
  }

  String _serviceLabel(
    ClinicBranch branch,
    ClinicRow service,
    List<ClinicRow> doctors,
  ) {
    final labels = <String>[
      '${service['name']} · base EGP ${service['price']}',
    ];
    for (final price in branch.rows('prices')) {
      if (price['serviceId'] == service['id'] &&
          doctors.any((d) => d['id'] == price['doctorId'])) {
        final doctor = branch.find('team', price['doctorId']!);
        labels.add('${doctor['name']}: EGP ${price['price']}');
      }
    }
    return labels.join(' · ');
  }

  void _book(String branchId) {
    final branch = _data!.branches[branchId]!;
    final pets = widget.session.pets
        .where((p) => _species(p, branch).isNotEmpty)
        .toList();
    final services = branch
        .rows('services')
        .where((r) => r['status'] == 'Active')
        .toList();
    final doctors = branch
        .rows('team')
        .where((r) => r['status'] == 'Active')
        .toList();
    if (_ownerId.isEmpty ||
        pets.isEmpty ||
        services.isEmpty ||
        doctors.isEmpty) {
      setState(
        () => _error = 'An account, an accepted pet, an active doctor and a service are required.',
      );
      return;
    }
    if (widget.session.name.trim().isEmpty ||
        widget.session.phone.replaceAll(RegExp(r'\D'), '').length < 7) {
      setState(
        () => _error =
            'Complete your owner name and phone in Profile before booking.',
      );
      return;
    }
    _form(
      'Request local appointment',
      [
        _Field(
          'pet',
          'Pet',
          options: {
            for (var i = 0; i < pets.length; i++)
              '$i': '${pets[i].name} · ${pets[i].species}',
          },
        ),
        _Field(
          'serviceId',
          'Service',
          options: {
            for (final r in services)
              r['id']!: _serviceLabel(branch, r, doctors),
          },
        ),
        _Field(
          'doctorId',
          'Veterinarian',
          options: {for (final r in doctors) r['id']!: r['name']!},
        ),
        _Field('date', 'Appointment date', options: _appointmentDays()),
        const _Field('time', 'Available times'),
        const _Field('note', 'Reason for visit', lines: 3),
        const _Field(
          'consent',
          'Share basic pet details, your name and phone with this clinic for this visit?',
          options: {'yes': 'I agree', 'no': 'Do not share'},
        ),
      ],
      (v) async {
        if (v['consent'] != 'yes') {
          throw StateError('Consent is required to request an appointment.');
        }
        final index = int.tryParse(v['pet'] ?? '');
        if (index == null || index < 0 || index >= pets.length) {
          throw StateError('Choose a pet.');
        }
        final pet = pets[index];
        if (!widget.session.pets.contains(pet)) {
          throw StateError('This pet is no longer active.');
        }
        if (pet.clinicLinkId.isEmpty) {
          pet.clinicLinkId = ClinicData.newId();
        }
        await widget.persistPet();
        await _change((d) {
          final b = d.branches[branchId]!;
          final species = _species(pet, b);
          if (species.isEmpty) {
            throw StateError('This species is not accepted.');
          }
          var patient = b
              .rows('patients')
              .where(
                (r) =>
                    r['ownerId'] == _ownerId &&
                    r['petLinkId'] == pet.clinicLinkId,
              )
              .firstOrNull;
          final fields = <String, String>{
            'name': pet.name,
            'species': species,
            'breed': pet.breed,
            'age': pet.age,
            'gender': pet.gender,
            'owner': widget.session.name,
            'phone': widget.session.phone.replaceAll(RegExp(r'\D'), ''),
            'ownerId': _ownerId,
            'petLinkId': pet.clinicLinkId,
            'allergies': '',
            'notes': '',
          };
          if (patient == null) {
            // Never auto-claim an existing walk-in record based on phone/name.
            if (b
                .rows('patients')
                .any(
                  (r) =>
                      r['name']!.toLowerCase() == pet.name.toLowerCase() &&
                      r['species'] == species &&
                      r['phone'] == fields['phone'],
                )) {
              throw StateError(
                'A matching patient exists. Request a patient link from the clinic directory first.',
              );
            }
            b.savePatient(fields);
            patient = b.rows('patients').last;
          } else {
            patient.addAll({
              ...fields,
              'allergies': patient['allergies'] ?? '',
              'notes': patient['notes'] ?? '',
            });
          }
          d.createBooking(branchId, {
            'patientId': patient['id']!,
            'doctorId': v['doctorId'] ?? '',
            'serviceId': v['serviceId'] ?? '',
            'date': v['date'] ?? '',
            'time': v['time'] ?? '',
            'note': v['note'] ?? '',
            'source': 'Owner request',
            'ownerId': _ownerId,
            'petLinkId': pet.clinicLinkId,
          });
        });
        if (mounted) {
          setState(() {
            _bookings = true;
            _branchId = null;
            _publicBranchId = null;
          });
        }
      },
      slotOptions: (v) {
        final index = int.tryParse(v['pet'] ?? '');
        if (index == null || index < 0 || index >= pets.length) return [];
        final pet = pets[index];
        final patient = branch
            .rows('patients')
            .where(
              (r) =>
                  pet.clinicLinkId.isNotEmpty &&
                  r['ownerId'] == _ownerId &&
                  r['petLinkId'] == pet.clinicLinkId,
            )
            .firstOrNull;
        return _data!.availableSlots(
          branchId,
          doctorId: v['doctorId'] ?? '',
          serviceId: v['serviceId'] ?? '',
          dateValue: v['date'] ?? '',
          patientId: patient?['id'] ?? '',
        );
      },
      initial: {
        'date': ClinicData.day(DateTime.now().add(const Duration(days: 1))),
        'time': '',
        'consent': 'no',
      },
    );
  }

  void _link(String branchId) {
    final branch = _data!.branches[branchId]!;
    final pets = widget.session.pets
        .where((p) => _species(p, branch).isNotEmpty)
        .toList();
    final phone = widget.session.phone.replaceAll(RegExp(r'\D'), '');
    if (_ownerId.isEmpty ||
        pets.isEmpty ||
        phone.length < 7 ||
        widget.session.name.trim().isEmpty) {
      setState(
        () => _error = 'Complete your profile and add an accepted pet first.',
      );
      return;
    }
    _form(
      'Link existing patient',
      [
        _Field(
          'pet',
          'Pet',
          options: {for (var i = 0; i < pets.length; i++) '$i': pets[i].name},
        ),
        const _Field(
          'consent',
          'Allow the clinic to verify your name, phone and pet identity?',
          options: {'yes': 'I agree', 'no': 'Do not share'},
        ),
      ],
      (v) async {
        if (v['consent'] != 'yes') throw StateError('Consent is required.');
        final i = int.tryParse(v['pet'] ?? '');
        if (i == null || i < 0 || i >= pets.length) {
          throw StateError('Choose a pet.');
        }
        final pet = pets[i];
        if (pet.clinicLinkId.isEmpty) pet.clinicLinkId = ClinicData.newId();
        await widget.persistPet();
        await _change((d) {
          final b = d.branches[branchId]!;
          if (b
              .rows('patients')
              .any(
                (r) =>
                    r['ownerId'] == _ownerId &&
                    r['petLinkId'] == pet.clinicLinkId,
              )) {
            throw StateError('This pet is already linked.');
          }
          if (b
              .rows('links')
              .any(
                (r) =>
                    r['ownerId'] == _ownerId &&
                    r['petLinkId'] == pet.clinicLinkId &&
                    r['status'] == 'Pending',
              )) {
            throw StateError('A request is already pending.');
          }
          b.add('links', {
            'ownerId': _ownerId,
            'petLinkId': pet.clinicLinkId,
            'petName': pet.name,
            'species': _species(pet, b),
            'owner': widget.session.name,
            'phone': phone,
            'status': 'Pending',
          });
          b.log('Patient link requested');
        });
      },
      initial: {'consent': 'no'},
    );
  }

  List<Widget> _directory() {
    final entries = _data!.branches.entries
        .where(
          (e) =>
              [
                e.value.profile['branchName'],
                e.value.profile['governorate'],
                e.value.profile['address'],
                e.value.profile['specialties'],
              ].any(
                (v) => (v ?? '').toLowerCase().contains(
                  _directoryQuery.trim().toLowerCase(),
                ),
              ),
        )
        .toList();
    return [
      _title('Local clinic directory'),
      _note(
        'Approved demo branches on this device. No live location, distance or online verification.',
      ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('clinic_directory_search'),
        onChanged: (v) => setState(() => _directoryQuery = v),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search clinics or specialties',
        ),
      ),
      const SizedBox(height: 12),
      if (entries.isEmpty)
        _card([
          _title(
            _data!.branches.isEmpty
                ? 'No local clinics yet'
                : 'No matching clinics',
          ),
          _note(
            _data!.branches.isEmpty
                ? 'Register and demo-approve a clinic manager account first.'
                : 'Try another search.',
          ),
        ]),
      for (final entry in entries)
        _card([
          _clinicImage(
            ClinicPublicDetails.photo(entry.value, 'cover'),
            height: 140,
            icon: Icons.medical_services_outlined,
          ),
          const SizedBox(height: 10),
          _title(entry.value.profile['branchName'] ?? 'Clinic'),
          _note(
            '${entry.value.profile['governorate']} · ${entry.value.profile['address']}',
          ),
          _note('Animals: ${entry.value.profile['species']}'),
          for (final link
              in entry.value
                  .rows('links')
                  .where((r) => r['ownerId'] == _ownerId))
            _note('Link request for ${link['petName']}: ${link['status']}'),
          const SizedBox(height: 8),
          _button(
            'View clinic profile',
            () => setState(() {
              _publicBranchId = entry.key;
              _directoryQuery = '';
              _error = '';
            }),
          ),
          _button(
            'Clinic shop',
            () => _OwnerShop(this)._openShop(entry.key),
            outline: true,
          ),
        ]),
    ];
  }

  List<Widget> _myBookings() {
    final rows = <({String branchId, ClinicRow booking})>[
      for (final entry in _data!.branches.entries)
        for (final r in entry.value.rows('bookings'))
          if (r['ownerId'] == _ownerId) (branchId: entry.key, booking: r),
    ];
    rows.sort(
      (a, b) => '${b.booking['date']} ${b.booking['time']}'.compareTo(
        '${a.booking['date']} ${a.booking['time']}',
      ),
    );
    return [
      _title('My local clinic bookings'),
      _note(
        'Appointments and reports created through the local clinic directory.',
      ),
      const SizedBox(height: 12),
      if (rows.isEmpty)
        _card([
          _title('No local appointments'),
          _note('Request an appointment from the clinic directory.'),
        ]),
      for (final entry in rows)
        _card([
          _title(
            _data!.branches[entry.branchId]!.profile['branchName'] ?? 'Clinic',
          ),
          Text('${entry.booking['serviceName']} · ${entry.booking['status']}'),
          _note('${entry.booking['date']} · ${entry.booking['time']}'),
          _button(
            'View appointment',
            () => setState(() {
              _branchId = entry.branchId;
              _visitId = entry.booking['id'];
            }),
            outline: true,
          ),
        ]),
    ];
  }

  List<Widget> _details() {
    final branch = _data!.branches[_branchId]!;
    final r = branch.find('bookings', _visitId!);
    if (r['ownerId'] != _ownerId) {
      return [_note('This appointment is unavailable.')];
    }
    final doctor = branch.find('team', r['doctorId']!);
    final report = branch
        .rows('reports')
        .where((v) => v['bookingId'] == r['id'] && v['status'] == 'Final')
        .firstOrNull;
    final review = branch
        .rows('reviews')
        .where((v) => v['bookingId'] == r['id'])
        .firstOrNull;
    final pet = [...widget.session.pets, ...widget.session.archivedPets]
        .where(
          (p) => p.clinicLinkId.isNotEmpty && p.clinicLinkId == r['petLinkId'],
        )
        .firstOrNull;
    return [
      _card([
        _title(branch.profile['branchName'] ?? 'Clinic'),
        Text('${r['serviceName']} · ${r['status']}'),
        _note('${r['date']} · ${r['time']} · ${doctor['name']}'),
        Text('Total: EGP ${r['fee']}'),
        if (['Ready for billing', 'Completed'].contains(r['status']))
          Text('Paid: EGP ${r['paid']}'),
        if ((r['reason'] ?? '').isNotEmpty) Text('Reason: ${r['reason']}'),
        if (['Pending', 'Confirmed'].contains(r['status']))
          _button(
            'Cancel request',
            () => _form(
              'Cancel appointment',
              [const _Field('reason', 'Reason', lines: 3)],
              (v) => _change((d) {
                final current = d.branches[_branchId]!.find(
                  'bookings',
                  r['id']!,
                );
                if (current['ownerId'] != _ownerId) {
                  throw StateError('Appointment unavailable.');
                }
                d.transition(
                  _branchId!,
                  r['id']!,
                  'Cancelled',
                  manager: true,
                  doctorId: '',
                  reason: v['reason'] ?? '',
                );
              }),
            ),
            outline: true,
          ),
      ]),
      if (report != null)
        _card([
          _title('Visit report · read only'),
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
            if ((report[entry.key] ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('${entry.value}: ${report[entry.key]}'),
              ),
          if (pet != null)
            _button(
              'Save to medical file',
              () => _act(() async {
                setState(() => _busy = true);
                try {
                  await widget.importReport(
                    pet,
                    report,
                    r,
                    branch.profile['branchName'] ?? 'Clinic',
                    doctor['name'] ?? 'Veterinarian',
                  );
                  if (mounted) {
                    setState(
                      () => _error = 'Report saved to the medical file.',
                    );
                  }
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              }),
            ),
          if (pet == null)
            _note('The original pet is no longer available in this account.'),
        ]),
      if (r['status'] == 'Completed')
        _card([
          _title('Your review'),
          if (review != null) ...[
            Text(
              'Clinic ${review['clinicRating']}/5 · Doctor ${review['doctorRating']}/5',
            ),
            Text(review['comment'] ?? ''),
            if ((review['reply'] ?? '').isNotEmpty)
              Text('Clinic reply: ${review['reply']}'),
          ] else
            _button(
              'Rate clinic and doctor',
              () => _form(
                'Review visit',
                [
                  const _Field(
                    'clinicRating',
                    'Clinic rating',
                    options: {'1': '1', '2': '2', '3': '3', '4': '4', '5': '5'},
                  ),
                  const _Field(
                    'doctorRating',
                    'Doctor rating',
                    options: {'1': '1', '2': '2', '3': '3', '4': '4', '5': '5'},
                  ),
                  const _Field('comment', 'Comment', lines: 3),
                ],
                (v) => _change((d) {
                  final b = d.branches[_branchId]!;
                  final visit = b.find('bookings', r['id']!);
                  if (visit['ownerId'] != _ownerId ||
                      visit['status'] != 'Completed' ||
                      b.rows('reviews').any((x) => x['bookingId'] == r['id'])) {
                    throw StateError('Review unavailable.');
                  }
                  ClinicData.number(
                    v['clinicRating'],
                    'Clinic rating',
                    min: 1,
                    max: 5,
                  );
                  ClinicData.number(
                    v['doctorRating'],
                    'Doctor rating',
                    min: 1,
                    max: 5,
                  );
                  b.add('reviews', {
                    ...v,
                    'bookingId': r['id']!,
                    'doctorId': r['doctorId']!,
                    'reply': '',
                  });
                  b.log('New owner review');
                }),
              ),
            ),
        ]),
    ];
  }

  void _back() {
    if (_busy) return;
    if (_visitId != null) {
      setState(() {
        _visitId = null;
        _branchId = null;
        _error = '';
      });
    } else if (_publicBranchId != null) {
      setState(() {
        _publicBranchId = null;
        _error = '';
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => fw.PopScope(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Local clinics'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _busy ? null : _back,
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          key: ValueKey(
            _visitId ??
                _publicBranchId ??
                (_bookings ? 'bookings' : 'directory'),
          ),
          padding: const EdgeInsets.all(16),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error.isNotEmpty) _card([Text(_error)]),
            if (_data == null) ...[
              if (!_busy) _button('Retry', _load),
            ] else if (_visitId != null)
              ..._details()
            else if (_publicBranchId != null &&
                _data!.branches.containsKey(_publicBranchId))
              ClinicPublicProfile(
                branch: _data!.branches[_publicBranchId]!,
                onBook: _busy ? null : () => _book(_publicBranchId!),
                onShop: _busy
                    ? null
                    : () => _OwnerShop(this)._openShop(_publicBranchId!),
                onLink: _busy ? null : () => _link(_publicBranchId!),
              )
            else ...[
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Clinics'),
                    selected: !_bookings,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _bookings = false),
                  ),
                  ChoiceChip(
                    label: const Text('My bookings'),
                    selected: _bookings,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() {
                            _bookings = true;
                            _directoryQuery = '';
                          }),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...(_bookings ? _myBookings() : _directory()),
            ],
          ],
        ),
      ),
    ),
  );
}
