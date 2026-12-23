part of 'owner_home_screen.dart';

// A single-device DEMO workspace, not an authenticated account.
// Local JSON and binary attachments are not encrypted.
class _LocalWorkspace {
  _LocalWorkspace(this.owner);
  final _OwnerHomeScreenState owner;
  bool enabled = false;
  bool blocked = false;
  String error = '';
  Future<void> _queue = Future<void>.value();
  String? _lastQueuedSnapshot;

  Future<File> _file() async {
    final id = owner.session.id;
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) {
      throw const FormatException('Invalid local workspace identifier.');
    }
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return File('${dir.path}${Platform.pathSeparator}petcare-demo-v6-$id.json');
  }

  OwnerLocalFiles _attachments(File file) =>
      OwnerLocalFiles(Directory('${file.path}.files'));

  Future<Map<String, dynamic>> _read(File file, {bool legacy = false}) async {
    if (await file.length() > 64 * 1024 * 1024) {
      throw StateError('Workspace too large');
    }
    final raw = _map6(jsonDecode(await file.readAsString()));
    if (!OwnerLocalFiles.matchesAccount(
      raw,
      owner.session.id,
      owner.session.email,
      legacy: legacy,
    )) {
      throw const FormatException('Workspace belongs to another profile.');
    }
    return _attachments(file).hydrate(raw);
  }

  Future<void> schedule({bool force = false}) {
    if (!enabled || blocked) return Future<void>.value();
    String snapshot;
    try {
      // Capture immutable values now; decode only when the queued write runs.
      snapshot = jsonEncode(_snapshot6(owner.session, owner._demo));
    } catch (_) {
      error = 'Could not encode the demo workspace.';
      return Future<void>.value();
    }
    if (!force && snapshot == _lastQueuedSnapshot) return _queue;
    // Avoid retaining a second large attachment-heavy JSON string in memory.
    _lastQueuedSnapshot = snapshot.length <= 1024 * 1024 ? snapshot : null;
    _queue = _queue.then((_) async {
      try {
        final file = await _file();
        final files = _attachments(file);
        final committed = await files.externalize(_map6(jsonDecode(snapshot)));
        final encoded = jsonEncode(committed);
        if (utf8.encode(encoded).length > 64 * 1024 * 1024) {
          throw StateError('Demo storage exceeds 64 MB');
        }
        if (encoded.contains('"blobSha256"')) {
          await OwnerLocalFiles.preserveInlineBackup(file);
        }
        final temp = File('${file.path}.tmp');
        await temp.writeAsString(encoded, flush: true);
        await temp.rename(file.path);
        error = '';
        try {
          await files.prune(committed);
        } catch (_) {
          // Saving succeeded; unused attachments can be cleaned later.
        }
      } catch (_) {
        if (_lastQueuedSnapshot == snapshot) _lastQueuedSnapshot = null;
        error = 'Could not save the local workspace. Check device storage.';
      }
    });
    return _queue;
  }

  Future<void> restoreIfExists() async {
    final file = await _file();
    if (await file.exists()) {
      await restore();
      return;
    }
    // Never import an anonymous or foreign single-workspace file.
    if (owner.session.pets.isNotEmpty) return;
    final legacy = File(
      '${file.parent.path}${Platform.pathSeparator}petcare-demo-v6.json',
    );
    if (!await legacy.exists()) return;
    try {
      final raw = await _read(legacy, legacy: true);
      final (session, demo) = _decode6(raw);
      if (!owner.mounted) {
        demo.dispose();
        return;
      }
      // Commit a validated copy before moving the legacy file to a backup.
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(jsonEncode(raw), flush: true);
      await temporary.rename(file.path);
      if (!owner.mounted) {
        demo.dispose();
        return;
      }
      _apply(session, demo);
      await legacy.rename(
        '${legacy.path}.migrated-${OwnerLocalAccountStore.newLocalId()}.bak',
      );
    } catch (_) {
      // Unclaimed legacy data remains untouched; do not adopt its identity.
    }
  }

  Future<void> restore() async {
    await _queue;
    final file = await _file();
    if (!await file.exists()) throw StateError('No saved workspace');
    try {
      final raw = await _read(file);
      final (session, demo) = _decode6(raw);
      if (!owner.mounted) {
        demo.dispose();
        return;
      }
      _apply(session, demo);
      blocked = false;
      error = '';
    } catch (_) {
      blocked = true;
      enabled = false;
      error = 'Saved workspace could not be restored. The original file is protected.';
      rethrow;
    }
  }

  void _apply(OwnerSession session, _OwnerDemo demo) {
    _lastQueuedSnapshot = null;
    enabled = false;
    // The account store owns identity and profile fields. A workspace only
    // restores its pet-related data, never the current account's identity.
    owner.session.pets
      ..clear()
      ..addAll(session.pets);
    owner.session.archivedPets
      ..clear()
      ..addAll(session.archivedPets);
    owner._selectedPet = 0;
    owner._demo.change(() => _copyDemo6(owner._demo, demo));
    demo.dispose();
    enabled = true;
  }

  Future<void> clear() async {
    enabled = false;
    await _queue;
    _lastQueuedSnapshot = null;
    final file = await _file();
    if (await file.exists()) await file.delete();
    final temp = File('${file.path}.tmp');
    if (await temp.exists()) await temp.delete();
    final files = _attachments(file).directory;
    if (await files.exists()) await files.delete(recursive: true);
    final backup = File('${file.path}.before-attachments.bak');
    if (await backup.exists()) await backup.delete();
    blocked = false;
    error = '';
  }
}

class _WorkspacePanel extends StatefulWidget {
  const _WorkspacePanel({required this.owner});
  final _OwnerHomeScreenState owner;
  @override
  State<_WorkspacePanel> createState() => _WorkspacePanelState();
}

class _WorkspacePanelState extends State<_WorkspacePanel> {
  bool busy = false;
  String message = '';
  Future<void> run(Future<void> Function() fn, String success) async {
    setState(() => busy = true);
    try {
      await fn();
      if (mounted) {
        setState(
          () => message = widget.owner._workspace.error.isEmpty
              ? success
              : widget.owner._workspace.error,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = 'Operation failed. No valid saved workspace may exist, or storage is unavailable.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.owner._workspace;
    return _column([
      const _Heading('Local demo workspace', 'Automatic on-device saving'),
      _status5(
        'Demo data only',
        'Your Pet Owner preview data is saved automatically for this local profile on this device. This file is not encrypted and is not secure account storage. Use demo data only.',
      ),
      _gap(),
      if (w.error.isNotEmpty)
        Text(w.error, style: const TextStyle(color: _rust)),
      Text(
        w.enabled
            ? 'Automatic local saving is enabled.'
            : 'Automatic local saving is off.',
      ),
      _gap(),
      FilledButton(
        onPressed: busy || w.blocked
            ? null
            : () async {
                if (!await widget.owner._flows.confirm(
                  context,
                  'Save demo data?',
                  'This saves the current demo workspace for this local profile on this device.',
                )) {
                  return;
                }
                if (!mounted) return;
                await run(() async {
                  w.enabled = true;
                  await w.schedule(force: true);
                }, 'Workspace saved. Changes will be saved automatically.');
              },
        child: const Text('Save now'),
      ),
      OutlinedButton(
        onPressed: busy
            ? null
            : () async {
                if (!await widget.owner._flows.confirm(
                  context,
                  'Restore saved demo?',
                  'This replaces the current in-memory demo data.',
                )) {
                  return;
                }
                if (!mounted) return;
                await run(w.restore, 'Workspace restored.');
              },
        child: const Text('Restore saved workspace'),
      ),
      OutlinedButton(
        onPressed: busy
            ? null
            : () async {
                if (!await widget.owner._flows.confirm(
                  context,
                  'Delete local copy?',
                  'Current session is kept, but the saved file will be removed.',
                )) {
                  return;
                }
                if (!mounted) return;
                await run(
                  w.clear,
                  'Local file deleted. Automatic saving is off.',
                );
              },
        child: const Text('Delete saved workspace'),
      ),
      if (busy) const LinearProgressIndicator(),
      if (message.isNotEmpty) Text(message),
    ]);
  }
}

String _date6(DateTime d) => d.toIso8601String();
DateTime? _optionalDate6(dynamic x) =>
    x == null ? null : DateTime.parse(x as String);
String? _bytes6(Uint8List? b) => b == null ? null : base64Encode(b);
Uint8List? _readBytes6(dynamic x) =>
    x == null ? null : base64Decode(x as String);
Map<String, dynamic> _map6(dynamic v) => Map<String, dynamic>.from(v as Map);
List<dynamic> _list6(dynamic v) => v as List<dynamic>;
List<String> _strings6(dynamic v) => List<String>.from(v as List);
Map<String, dynamic> _pet6(OwnerPet p) => {
  'name': p.name,
  'species': p.species,
  'breed': p.breed,
  'age': p.age,
  'gender': p.gender,
  'neutered': p.neutered,
  'notes': p.notes,
  'conditions': p.conditions,
  'weight': p.weight,
  'clinicLinkId': p.clinicLinkId,
  'photo': _bytes6(p.photo),
};
OwnerPet _readPet6(Map<String, dynamic> m) =>
    OwnerPet(
        name: m['name'],
        species: m['species'],
        breed: m['breed'],
        age: m['age'],
        gender: m['gender'],
        neutered: m['neutered'],
        notes: m['notes'],
        conditions: _strings6(m['conditions']),
        photo: _readBytes6(m['photo']),
      )
      ..weight = m['weight']
      ..clinicLinkId = m['clinicLinkId'] as String? ?? '';
Map<String, dynamic> _care6(_Care r) => {
  'id': r.id,
  'source': r.sourceRecordId,
  'reportBookingId': r.reportBookingId,
  'title': r.title,
  'type': r.type,
  'date': _date6(r.date),
  'note': r.note,
  'done': r.done,
  'remind': r.remindNext,
  'next': r.nextDose?.toIso8601String(),
  'visitWeight': r.visitWeight,
  'dosage': r.dosage,
  'frequency': r.frequency,
  'clinic': r.clinic,
  'times': r.times,
  'documentName': r.documentName,
  'reminderTime': r.reminderTime,
  'repeat': r.repeat,
  'documentType': r.documentType,
  'vetName': r.vetName,
  'recommendations': r.recommendations,
  'clinicalFindings': r.clinicalFindings,
  'diagnosis': r.diagnosis,
  'document': _bytes6(r.document),
  'taken': r.taken.toList(),
};
_Care _readCare6(Map<String, dynamic> m) =>
    _Care(m['title'], m['type'], DateTime.parse(m['date']), m['note'])
      ..id = m['id']
      ..sourceRecordId = m['source']
      ..reportBookingId = m['reportBookingId'] as String?
      ..done = m['done']
      ..remindNext = m['remind']
      ..nextDose = _optionalDate6(m['next'])
      ..visitWeight = (m['visitWeight'] as num?)?.toDouble()
      ..dosage = m['dosage']
      ..frequency = m['frequency']
      ..clinic = m['clinic']
      ..times = m['times']
      ..documentName = m['documentName']
      ..reminderTime = m['reminderTime']
      ..repeat = m['repeat']
      ..documentType = m['documentType']
      ..vetName = m['vetName']
      ..recommendations = m['recommendations']
      ..clinicalFindings = m['clinicalFindings'] as String? ?? ''
      ..diagnosis = m['diagnosis'] as String? ?? ''
      ..document = _readBytes6(m['document'])
      ..taken.addAll(_strings6(m['taken']));
Map<String, dynamic> _product6(_Product p) => {
  'name': p.name,
  'store': p.store,
  'variant': p.variant,
  'price': p.price,
};
_Product _readProduct6(Map<String, dynamic> m) {
  final p = _products.firstWhere(
    (p) => p.name == m['name'] && p.store == m['store'],
  );
  return _Product(
    p.name,
    p.category,
    p.store,
    m['price'] as int,
    p.icon,
    variant: m['variant'],
  );
}

List<Map<String, dynamic>> _items6(Map<_Product, int> items) => [
  for (final e in items.entries)
    {'product': _product6(e.key), 'quantity': e.value},
];
Map<_Product, int> _readItems6(dynamic raw) => {
  for (final e in _list6(raw))
    _readProduct6(_map6(e['product'])): e['quantity'] as int,
};
Map<String, dynamic> _snapshot6(OwnerSession s, _OwnerDemo d) {
  // Keep detached pet references for historical bookings without restoring ownership.
  final pets = <OwnerPet>{
    ...s.pets,
    ...s.archivedPets,
    ...d.records.keys,
    ...d.reminders.keys,
    ...d.weights.keys,
    ...d.scans.keys,
    ...d.bookings.map((b) => b.pet),
    for (final a in [...d.adoption, ...d.lost])
      if (a.sourcePet != null) a.sourcePet!,
  }.toList();
  final listings = [...d.adoption, ...d.lost];
  Map<String, dynamic> listing(_Listing a) => {
    'id': a.id,
    'name': a.name,
    'species': a.species,
    'area': a.area,
    'details': a.details,
    'kind': a.kind,
    'mine': a.mine,
    'photo': _bytes6(a.photo),
    'status': a.status,
    'observed': a.observedAt?.toIso8601String(),
    'markings': a.markings,
    'foundSituation': a.foundSituation,
    'activity': a.activity,
    'requestNote': a.requestNote,
    'breed': a.breed,
    'age': a.age,
    'gender': a.gender,
    'health': a.health,
    'vaccinations': a.vaccinations,
    'personality': a.personality,
    'reason': a.reason,
    'neutered': a.neutered,
    'pickup': a.pickup,
    'delivery': a.delivery,
    'shareHealth': a.shareHealth,
    'childFriendly': a.childFriendly,
    'deliveryFee': a.deliveryFee,
    'deliveryArea': a.deliveryArea,
    'method': a.method,
    'address': a.address,
    'phone': a.phone,
    'handoverDate': a.handoverDate,
    'transferred': a.transferred,
    'ownerConfirmed': a.ownerConfirmed,
    'adopterConfirmed': a.adopterConfirmed,
    'source': a.sourcePet == null ? null : pets.indexOf(a.sourcePet!),
    'photos': a.additionalPhotos.map(_bytes6).toList(),
  };
  return {
    'version': 6,
    'id': s.id,
    'email': s.email,
    'phone': s.phone,
    'name': s.name,
    'country': s.country,
    'city': s.city,
    'profilePhoto': _bytes6(s.profilePhoto),
    'pets': pets.map(_pet6).toList(),
    'activePets': s.pets.map(pets.indexOf).toList(),
    'archivedPets': s.archivedPets.map(pets.indexOf).toList(),
    'records': [
      for (final p in pets) (d.records[p] ?? []).map(_care6).toList(),
    ],
    'reminders': [
      for (final p in pets) (d.reminders[p] ?? []).map(_care6).toList(),
    ],
    'weights': [
      for (final p in pets)
        [
          for (final w in d.weights[p] ?? <_WeightEntry>[])
            {'date': _date6(w.date), 'kg': w.kg, 'source': w.sourceRecordId},
        ],
    ],
    'scans': [
      for (final p in pets)
        [
          for (final w in d.scans[p] ?? <_ScanEntry>[])
            {'date': _date6(w.date), 'photo': _bytes6(w.photo)},
        ],
    ],
    'bookings': [
      for (final b in d.bookings)
        {
          'id': b.id,
          'clinic': b.clinic.name,
          'pet': pets.indexOf(b.pet),
          'service': b.service,
          'date': _date6(b.date),
          'time': b.time,
          'note': b.note,
          'doctor': b.doctor,
          'status': b.status,
          'messages': b.messages,
          'review': b.review,
        },
    ],
    'cart': _items6(d.cart),
    'orders': [
      for (final o in d.orders)
        {
          'id': o.id,
          'items': _items6(o.items),
          'delivery': o.delivery,
          'payment': o.payment,
          'total': o.total,
          'address': o.address,
          'status': o.status,
        },
    ],
    'savedClinics': d.savedClinics.map((c) => c.name).toList(),
    'savedProducts': d.savedProducts.map(_product6).toList(),
    'recent': d.recent.map(_product6).toList(),
    'notices': [
      for (final n in d.notices)
        {
          'id': n.id,
          'text': n.text,
          'date': _date6(n.date),
          'target': n.target,
        },
    ],
    'readNotices': d.readNotices.toList(),
    'addresses': d.addresses,
    'searches': d.searches,
    'listings': listings.map(listing).toList(),
    'savedListings': d.savedListings
        .where(listings.contains)
        .map(listings.indexOf)
        .toList(),
  };
}

(OwnerSession, _OwnerDemo) _decode6(Map<String, dynamic> m) {
  if (m['version'] != 6) {
    throw const FormatException('Unsupported demo workspace version');
  }
  final s = OwnerSession(
    id: m['id'] as String? ?? '',
    email: m['email'] as String? ?? '',
    phone: m['phone'] as String? ?? '',
    name: m['name'] as String? ?? '',
    country: m['country'] as String? ?? '',
    city: m['city'] as String? ?? '',
    profilePhoto: _readBytes6(m['profilePhoto']),
  );
  final d = _OwnerDemo();
  final pets = _list6(m['pets']).map((v) => _readPet6(_map6(v))).toList();
  s.pets.addAll(_list6(m['activePets']).map((i) => pets[i as int]));
  s.archivedPets.addAll(
    _list6(m['archivedPets'] ?? []).map((i) => pets[i as int]),
  );
  for (var i = 0; i < pets.length; i++) {
    final p = pets[i];
    d.records[p] = _list6(m['records'][i])
        .map((v) => _readCare6(_map6(v)))
        .toList();
    d.reminders[p] = _list6(m['reminders'][i])
        .map((v) => _readCare6(_map6(v)))
        .toList();
    d.weights[p] = [
      for (final w in _list6(m['weights'][i]))
        _WeightEntry(
          DateTime.parse(w['date']),
          (w['kg'] as num).toDouble(),
          sourceRecordId: w['source'],
        ),
    ];
    d.scans[p] = [
      for (final w in _list6(m['scans'][i]))
        _ScanEntry(DateTime.parse(w['date']), _readBytes6(w['photo'])!),
    ];
  }
  _Clinic clinic(dynamic name) =>
      _clinicsData.firstWhere((c) => c.name == name);
  for (final b in _list6(m['bookings'])) {
    d.bookings.add(
      _Booking(
          clinic(b['clinic']),
          pets[b['pet'] as int],
          b['service'],
          DateTime.parse(b['date']),
          b['time'],
          b['note'],
        )
        ..id = b['id']
        ..doctor = b['doctor']
        ..status = b['status']
        ..messages.addAll(_strings6(b['messages']))
        ..review = b['review'],
    );
  }
  d.cart.addAll(_readItems6(m['cart']));
  for (final o in _list6(m['orders'])) {
    d.orders.add(
      _Order(
          o['id'],
          _readItems6(o['items']),
          o['delivery'],
          o['payment'],
          o['total'],
        )
        ..status = o['status']
        ..address = o['address'],
    );
  }
  d.savedClinics.addAll(_list6(m['savedClinics']).map(clinic));
  d.savedProducts.addAll(
    _list6(m['savedProducts']).map((v) => _readProduct6(_map6(v))),
  );
  d.recent.addAll(_list6(m['recent']).map((v) => _readProduct6(_map6(v))));
  d.notices.addAll(
    _list6(m['notices']).map(
      (n) => _Notice6(
        n['text'],
        target: n['target'],
        id: n['id'],
        date: DateTime.parse(n['date']),
      ),
    ),
  );
  d.readNotices.addAll(_strings6(m['readNotices']));
  d.addresses.addAll(_strings6(m['addresses']));
  d.searches.addAll(_strings6(m['searches']));
  final listings = <_Listing>[];
  for (final a in _list6(m['listings'])) {
    final l =
        _Listing(
            a['name'],
            a['species'],
            a['area'],
            a['details'],
            a['kind'],
            mine: a['mine'],
            photo: _readBytes6(a['photo']),
          )
          ..id = a['id'] as String? ?? OwnerLocalAccountStore.newLocalId()
          ..status = a['status']
          ..observedAt = _optionalDate6(a['observed'])
          ..markings = a['markings']
          ..foundSituation = a['foundSituation']
          ..activity.addAll(_strings6(a['activity']))
          ..requestNote = a['requestNote']
          ..breed = a['breed']
          ..age = a['age']
          ..gender = a['gender']
          ..health = a['health']
          ..vaccinations = a['vaccinations']
          ..personality = a['personality']
          ..reason = a['reason']
          ..neutered = a['neutered']
          ..pickup = a['pickup']
          ..delivery = a['delivery']
          ..shareHealth = a['shareHealth']
          ..childFriendly = a['childFriendly']
          ..deliveryFee = a['deliveryFee']
          ..deliveryArea = a['deliveryArea']
          ..method = a['method']
          ..address = a['address']
          ..phone = a['phone']
          ..handoverDate = a['handoverDate']
          ..transferred = a['transferred']
          ..ownerConfirmed = a['ownerConfirmed']
          ..adopterConfirmed = a['adopterConfirmed']
          ..sourcePet = (a['source'] == null ? null : pets[a['source'] as int])
          ..additionalPhotos.addAll(
            _list6(a['photos']).map((v) => _readBytes6(v)!),
          );
    listings.add(l);
  }
  d.adoption
    ..clear()
    ..addAll(listings.where((l) => l.kind == 'Adoption'));
  d.lost
    ..clear()
    ..addAll(listings.where((l) => l.kind != 'Adoption'));
  d.savedListings.addAll(
    _list6(m['savedListings']).map((i) => listings[i as int]),
  );
  return (s, d);
}

void _copyDemo6(_OwnerDemo to, _OwnerDemo from) {
  to.records
    ..clear()
    ..addAll(from.records);
  to.reminders
    ..clear()
    ..addAll(from.reminders);
  to.weights
    ..clear()
    ..addAll(from.weights);
  to.scans
    ..clear()
    ..addAll(from.scans);
  to.bookings
    ..clear()
    ..addAll(from.bookings);
  to.cart
    ..clear()
    ..addAll(from.cart);
  to.orders
    ..clear()
    ..addAll(from.orders);
  to.savedClinics
    ..clear()
    ..addAll(from.savedClinics);
  to.savedProducts
    ..clear()
    ..addAll(from.savedProducts);
  to.savedListings
    ..clear()
    ..addAll(from.savedListings);
  to.recent
    ..clear()
    ..addAll(from.recent);
  to.notices
    ..clear()
    ..addAll(from.notices);
  to.readNotices
    ..clear()
    ..addAll(from.readNotices);
  to.addresses
    ..clear()
    ..addAll(from.addresses);
  to.searches
    ..clear()
    ..addAll(from.searches);
  to.adoption
    ..clear()
    ..addAll(from.adoption);
  to.lost
    ..clear()
    ..addAll(from.lost);
}
