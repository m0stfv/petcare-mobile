part of 'clinic_operations.dart';

/// Public information only. Never render application documents, account
/// identity, internal activity, clinical records or payment data here.
class ClinicPublicDetails {
  static const fields = <String, String>{
    'branchName': 'Clinic name',
    'description': 'About the clinic',
    'governorate': 'Governorate',
    'address': 'Full address',
    'phone': 'Public phone',
    'whatsapp': 'WhatsApp number',
    'publicEmail': 'Public email',
    'website': 'Website / social page',
    'specialties': 'Specialties',
    'facilities': 'Facilities and equipment',
    'established': 'Year established',
    'paymentMethods': 'Payment methods at the clinic',
    'bookingPolicy': 'Booking and cancellation policy',
  };
  static const photos = 'publicPhotos';
  static const maxGallery = 12;

  static void save(
    ClinicBranch branch,
    ClinicRow values,
    List<ClinicRow> images,
  ) {
    final next = <String, String>{
      for (final key in fields.keys) key: (values[key] ?? '').trim(),
    };
    for (final key in ['branchName', 'governorate', 'address', 'phone']) {
      ClinicData.requiredText(next, key, fields[key]!);
    }
    if (!ClinicApplication.governorates.contains(next['governorate'])) {
      throw const FormatException('Choose a valid governorate.');
    }
    for (final key in ['phone', 'whatsapp']) {
      final value = next[key]!;
      final digits = value.replaceAll(RegExp(r'\D'), '');
      if (value.isNotEmpty && (digits.length < 7 || digits.length > 15)) {
        throw FormatException('Enter a valid ${fields[key]!.toLowerCase()}.');
      }
    }
    if (next['publicEmail']!.isNotEmpty &&
        !ClinicData.validEmail(next['publicEmail']!)) {
      throw const FormatException('Enter a valid public email.');
    }
    if (next['established']!.isNotEmpty) {
      ClinicData.number(
        next['established'],
        'Year established',
        min: 1800,
        max: DateTime.now().year,
      );
    }
    if (images.where((r) => r['kind'] == 'gallery').length > maxGallery ||
        images.where((r) => r['kind'] == 'cover').length > 1 ||
        images.where((r) => r['kind'] == 'logo').length > 1 ||
        images.any(
          (r) =>
              !['cover', 'logo', 'gallery'].contains(r['kind']) ||
              (r['path'] ?? '').isEmpty,
        )) {
      throw const FormatException('Invalid clinic photo selection.');
    }
    final species = (values['species'] ?? branch.profile['species'] ?? '')
        .split(', ')
        .where((s) => s.isNotEmpty)
        .toSet();
    if (species.isEmpty ||
        !species.every(ClinicApplication.animalTypes.contains)) {
      throw const FormatException('Choose at least one accepted animal type.');
    }
    branch.profile.addAll({...next, 'species': species.join(', ')});
    branch.tables[photos] = [
      for (final r in images) {'kind': r['kind']!, 'path': r['path']!},
    ];
    branch.log('Public clinic profile updated');
  }

  static String photo(ClinicBranch branch, String kind) =>
      branch
          .rows(photos)
          .where((r) => r['kind'] == kind)
          .firstOrNull?['path'] ??
      '';
}

Widget _clinicImage(
  String path, {
  double height = 170,
  IconData icon = Icons.image_outlined,
}) => ClipRRect(
  borderRadius: BorderRadius.circular(14),
  child: SizedBox(
    height: height,
    width: double.infinity,
    child: path.isEmpty
        ? ColoredBox(
            color: _peach,
            child: Center(child: Icon(icon, color: _rust, size: 34)),
          )
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => ColoredBox(
              color: _peach,
              child: Center(child: Icon(icon, color: _rust, size: 34)),
            ),
          ),
  ),
);

Widget _publicCard(List<Widget> children) => Container(
  margin: const EdgeInsets.only(bottom: 12),
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: _line),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  ),
);
Widget _publicTitle(String value) => Text(
  value,
  style: const TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w800,
    color: _ink,
  ),
);
Widget _publicNote(String value) => Text(
  value,
  style: const TextStyle(fontSize: 13, height: 1.45, color: _muted),
);

/// The manager preview and owner profile share the same public presentation.
class ClinicPublicProfile extends StatelessWidget {
  const ClinicPublicProfile({
    super.key,
    required this.branch,
    this.preview = false,
    this.onBook,
    this.onShop,
    this.onLink,
  });
  final ClinicBranch branch;
  final bool preview;
  final VoidCallback? onBook, onShop, onLink;
  @override
  Widget build(BuildContext context) {
    final p = branch.profile;
    final gallery = branch
        .rows(ClinicPublicDetails.photos)
        .where((r) => r['kind'] == 'gallery');
    final services = branch
        .rows('services')
        .where((r) => r['status'] == 'Active');
    final doctors = branch.rows('team').where((r) => r['status'] == 'Active');
    final reviews = branch.rows('reviews');
    final rating = reviews.isEmpty
        ? 'Not rated yet'
        : '${(reviews.fold(0, (n, r) => n + ClinicData.amount(r, 'clinicRating')) / reviews.length).toStringAsFixed(1)} / 5 · ${reviews.length} reviews';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (preview)
          _publicCard([
            _publicNote('Preview only · This is the public clinic page.'),
          ]),
        _publicCard([
          _clinicImage(
            ClinicPublicDetails.photo(branch, 'cover'),
            icon: Icons.medical_services_outlined,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 62,
                child: _clinicImage(
                  ClinicPublicDetails.photo(branch, 'logo'),
                  height: 62,
                  icon: Icons.pets,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _publicTitle(p['branchName'] ?? 'Clinic'),
                    _publicNote(
                      '${p['governorate'] ?? ''} · ${p['address'] ?? ''}',
                    ),
                    _publicNote('Demo approved · $rating'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (onBook != null || preview)
            FilledButton(
              onPressed: onBook,
              child: const Text('Request appointment'),
            ),
          if (onShop != null || preview)
            OutlinedButton(onPressed: onShop, child: const Text('Clinic shop')),
        ]),
        _publicCard([
          _publicTitle('About the clinic'),
          const SizedBox(height: 8),
          Text(
            (p['description'] ?? '').isEmpty
                ? 'No description provided yet.'
                : p['description']!,
          ),
          const SizedBox(height: 10),
          _publicNote('Animals we treat: ${p['species'] ?? 'Not specified'}'),
          for (final key in ['specialties', 'facilities', 'established'])
            if ((p[key] ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                ClinicPublicDetails.fields[key]!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              _publicNote(p[key]!),
            ],
        ]),
        if (gallery.isNotEmpty)
          _publicCard([
            _publicTitle('Clinic gallery'),
            const SizedBox(height: 10),
            for (final r in gallery)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _clinicImage(r['path']!, height: 180),
              ),
          ]),
        _publicCard([
          _publicTitle('Services & prices'),
          if (services.isEmpty) _publicNote('No services listed yet.'),
          for (final r in services) ...[
            const Divider(color: _line),
            Text(
              r['name']!,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            _publicNote(
              '${r['category'] ?? 'Veterinary care'} · EGP ${r['price']} · ${r['duration']} min',
            ),
            if ((r['description'] ?? '').isNotEmpty) Text(r['description']!),
          ],
        ]),
        _publicCard([
          _publicTitle('Veterinary team'),
          if (doctors.isEmpty) _publicNote('No active doctors listed yet.'),
          for (final r in doctors) ...[
            const Divider(color: _line),
            Text(
              r['name'] ?? 'Veterinarian',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if ((r['specialty'] ?? '').isNotEmpty) _publicNote(r['specialty']!),
            if ((r['bio'] ?? '').isNotEmpty) Text(r['bio']!),
            if ((r['experience'] ?? '').isNotEmpty)
              _publicNote('${r['experience']} years of experience'),
          ],
        ]),
        _publicCard([
          _publicTitle('Contact & working hours'),
          _publicNote(
            '${p['days'] ?? ''} · ${p['open'] ?? ''} – ${p['close'] ?? ''}',
          ),
          for (final key in [
            'phone',
            'whatsapp',
            'publicEmail',
            'website',
            'paymentMethods',
            'bookingPolicy',
          ])
            if ((p[key] ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                ClinicPublicDetails.fields[key]!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              _publicNote(p[key]!),
            ],
        ]),
        _publicCard([
          _publicTitle('Reviews'),
          _publicNote(rating),
          for (final r in reviews.reversed) ...[
            const Divider(color: _line),
            Text('Clinic rating: ${r['clinicRating']}/5'),
            if ((r['comment'] ?? '').isNotEmpty) Text(r['comment']!),
            if ((r['reply'] ?? '').isNotEmpty)
              _publicNote('Clinic reply: ${r['reply']}'),
          ],
        ]),
        if (onLink != null || preview)
          OutlinedButton(
            onPressed: onLink,
            child: const Text('Link existing patient'),
          ),
      ],
    );
  }
}

class _ClinicProfileEditor extends StatefulWidget {
  const _ClinicProfileEditor({required this.branch, required this.save});
  final ClinicBranch branch;
  final Future<void> Function(ClinicRow, List<ClinicRow>) save;
  @override
  State<_ClinicProfileEditor> createState() => _ClinicProfileEditorState();
}

class _ClinicProfileEditorState extends State<_ClinicProfileEditor> {
  final _controllers = <String, TextEditingController>{};
  final _staged = <String>{};
  late final List<ClinicRow> _photos;
  late final Set<String> _species;
  bool _busy = false, _saved = false;
  String _error = '';
  @override
  void initState() {
    super.initState();
    for (final key in ClinicPublicDetails.fields.keys) {
      _controllers[key] = TextEditingController(
        text: widget.branch.profile[key] ?? '',
      );
    }
    _species = (widget.branch.profile['species'] ?? '')
        .split(', ')
        .where(ClinicApplication.animalTypes.contains)
        .toSet();
    _photos = widget.branch
        .rows(ClinicPublicDetails.photos)
        .map((r) => Map<String, String>.of(r))
        .toList();
  }

  void _deleteStaged(String path) {
    if (!_staged.remove(path)) return;
    try {
      File(path).deleteSync();
    } catch (_) {
      /* Best effort. */
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    if (!_saved) {
      for (final path in _staged.toList()) {
        _deleteStaged(path);
      }
    }
    super.dispose();
  }

  Future<void> _pick(String kind) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Clinic photos',
            extensions: ['jpg', 'jpeg', 'png'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final ext = file.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png'].contains(ext) ||
          await file.length() > 5 * 1024 * 1024) {
        throw const FormatException('Choose a JPG or PNG up to 5 MB.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Invalid photo size.');
      }
      final dir = await getApplicationSupportDirectory();
      final target = File(
        '${dir.path}/clinic-public-${ClinicData.newId()}.$ext',
      );
      await target.writeAsBytes(bytes, flush: true);
      if (!mounted) {
        await target.delete();
        return;
      }
      setState(() {
        _staged.add(target.path);
        if (kind != 'gallery') {
          for (final r in _photos.where((r) => r['kind'] == kind).toList()) {
            _photos.remove(r);
            _deleteStaged(r['path']!);
          }
        }
        _photos.add({'kind': kind, 'path': target.path});
      });
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _remove(ClinicRow r) => setState(() {
    _photos.remove(r);
    _deleteStaged(r['path']!);
  });
  void _move(ClinicRow r, int direction) => setState(() {
    final gallery = _photos.where((r) => r['kind'] == 'gallery').toList();
    final index = gallery.indexOf(r), next = index + direction;
    if (next < 0 || next >= gallery.length) return;
    final a = _photos.indexOf(r), b = _photos.indexOf(gallery[next]);
    final old = _photos[a];
    _photos[a] = _photos[b];
    _photos[b] = old;
  });
  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.save({
        for (final e in _controllers.entries) e.key: e.value.text,
        'species': _species.join(', '),
      }, _photos);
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
        title: const Text('Edit clinic profile'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _publicNote(
              'Changes become visible in the local clinic directory after saving. Use only photos you have permission to publish.',
            ),
            for (final kind in ['cover', 'logo', 'gallery'])
              _publicCard([
                _publicTitle(switch (kind) {
                  'cover' => 'Cover photo',
                  'logo' => 'Clinic logo',
                  _ => 'Photo gallery',
                }),
                const SizedBox(height: 8),
                for (final r in _photos.where((r) => r['kind'] == kind)) ...[
                  _clinicImage(r['path']!, height: kind == 'logo' ? 100 : 160),
                  Wrap(
                    spacing: 4,
                    children: [
                      if (kind == 'gallery') ...[
                        IconButton(
                          tooltip: 'Move photo earlier',
                          onPressed: _busy ? null : () => _move(r, -1),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          tooltip: 'Move photo later',
                          onPressed: _busy ? null : () => _move(r, 1),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                      ],
                      OutlinedButton(
                        onPressed: _busy ? null : () => _remove(r),
                        child: const Text('Remove photo'),
                      ),
                    ],
                  ),
                ],
                OutlinedButton(
                  onPressed:
                      _busy ||
                          (kind == 'gallery' &&
                              _photos
                                      .where((r) => r['kind'] == 'gallery')
                                      .length >=
                                  ClinicPublicDetails.maxGallery)
                      ? null
                      : () => _pick(kind),
                  child: Text(
                    kind == 'gallery' ? 'Add gallery photo' : 'Choose $kind',
                  ),
                ),
              ]),
            _publicCard([
              _publicTitle('Accepted animals'),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final species in ClinicApplication.animalTypes)
                    ChoiceChip(
                      label: Text(species),
                      selected: _species.contains(species),
                      onSelected: _busy
                          ? null
                          : (selected) => setState(() {
                              if (selected) {
                                _species.add(species);
                              } else {
                                _species.remove(species);
                              }
                            }),
                    ),
                ],
              ),
            ]),
            for (final entry in ClinicPublicDetails.fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: entry.key == 'governorate'
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _publicTitle(entry.value),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final governorate
                                  in ClinicApplication.governorates)
                                ChoiceChip(
                                  label: Text(governorate),
                                  selected:
                                      _controllers[entry.key]!.text ==
                                      governorate,
                                  onSelected: _busy
                                      ? null
                                      : (_) => setState(
                                          () => _controllers[entry.key]!.text =
                                              governorate,
                                        ),
                                ),
                            ],
                          ),
                        ],
                      )
                    : TextField(
                        key: ValueKey('public_${entry.key}'),
                        controller: _controllers[entry.key],
                        enabled: !_busy,
                        maxLines:
                            [
                              'description',
                              'facilities',
                              'bookingPolicy',
                            ].contains(entry.key)
                            ? 3
                            : 1,
                        decoration: InputDecoration(labelText: entry.value),
                      ),
              ),
            if (_error.isNotEmpty)
              Text(_error, style: const TextStyle(color: Color(0xFFBA1A1A))),
            if (_busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Save public profile'),
            ),
          ],
        ),
      ),
    ),
  );
}
