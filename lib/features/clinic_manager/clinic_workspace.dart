import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import 'clinic_application.dart';
import 'clinic_operations.dart';

const _rust = Color(0xFFBE462D);
const _ink = Color(0xFF30241F);
const _muted = Color(0xFF78655D);
const _background = Color(0xFFFAF8F5);
const _peach = Color(0xFFFCECE4);
const _line = Color(0xFFECDDD5);

enum _Page { roles, intro, details, documents, status, dashboard }

/// A local-only role workspace, opened from the existing owner profile.
class ClinicWorkspace extends StatefulWidget {
  const ClinicWorkspace({
    super.key,
    required this.accountId,
    required this.email,
    required this.name,
    this.initialRole,
    this.onExit,
    this.allowDemoApproval = true,
  });
  final String accountId, email, name;
  final ClinicRole? initialRole;
  final VoidCallback? onExit;
  final bool allowDemoApproval;
  @override
  State<ClinicWorkspace> createState() => _ClinicWorkspaceState();
}

class _ClinicWorkspaceState extends State<ClinicWorkspace> {
  late final ClinicLocalStore _store;
  final _applications = <ClinicRole, ClinicApplication>{};
  final _controllers = <String, TextEditingController>{};
  final _species = <String>{};
  _Page _page = _Page.roles;
  ClinicRole? _role;
  bool _busy = true;
  String _error = '';
  String _governorate = '';
  bool _showValidation = false;

  ClinicApplication get _app => _applications[_role]!;
  bool get _manager => _role == ClinicRole.manager;

  @override
  void initState() {
    super.initState();
    _store = ClinicLocalStore(
      widget.accountId.isNotEmpty
          ? 'id:${widget.accountId}'
          : (widget.email.trim().isNotEmpty
                ? 'email:${widget.email.trim().toLowerCase()}'
                : ''),
    );
    _load();
  }

  Future<void> _load() async {
    try {
      final loaded = <ClinicRole, ClinicApplication>{};
      for (final role in ClinicRole.values) {
        final app = await _store.load(role);
        if (app != null) loaded[role] = app;
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _applications.addAll(loaded);
        _busy = false;
        _error = '';
      });
      final initial = widget.initialRole;
      if (initial != null) _select(initial);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _error = 'Could not load saved applications. Return to Pet Owner and try again.';
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _select(ClinicRole role) {
    setState(() {
      _role = role;
      _error = '';
      final app = _applications.putIfAbsent(
        role,
        () => ClinicApplication(role: role),
      );
      _page = switch (app.review) {
        ClinicReview.approved => widget.allowDemoApproval ? _Page.dashboard : _Page.status,
        ClinicReview.pending || ClinicReview.correction => _Page.status,
        ClinicReview.draft => app.detailsValid ? _Page.documents : _Page.intro,
      };
    });
  }

  void _details() {
    // Reuse controllers to avoid disposing a controller still attached to a text field.
    for (final key in _app.requiredFields.where(
      (key) => key != 'governorate',
    )) {
      final controller = _controllers.putIfAbsent(
        key,
        () => TextEditingController(),
      );
      controller.text =
          _app.fields[key] ??
          (key == 'name'
              ? widget.name
              : key == 'email'
              ? widget.email
              : '');
    }
    _species
      ..clear()
      ..addAll(_app.species);
    _governorate = _app.fields['governorate'] ?? '';
    setState(() {
      _page = _Page.details;
      _showValidation = false;
      _error = '';
    });
  }

  Future<void> _save(ClinicApplication next, _Page page) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await _store.save(next);
      if (!mounted) {
        return;
      }
      setState(() {
        _applications[next.role] = next;
        _page = page;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not save the application. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _continueDetails() async {
    final fields = <String, String>{
      for (final key in _app.requiredFields)
        key: key == 'governorate'
            ? _governorate
            : _controllers[key]!.text.trim(),
    };
    final next = _app.copyWith(fields: fields, species: _species);
    if (!next.detailsValid) {
      setState(() {
        _showValidation = true;
        _error = 'Please complete the highlighted fields before continuing.';
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check your branch details and required fields.')));
      return;
    }
    await _save(next, _Page.documents);
  }

  Future<void> _pick(String key) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Documents',
            extensions: ['pdf', 'jpg', 'jpeg', 'png'],
          ),
        ],
      );
      if (file == null || !mounted) {
        return;
      }
      final role = _role!;
      final value = await _store.copyDocument(role, key, file);
      if (!mounted) {
        await _store.discardDocument(role, value);
        return;
      }
      final next = _app.copyWith(documents: {..._app.documents, key: value});
      try {
        await _store.save(next);
      } catch (_) {
        await _store.discardDocument(role, value);
        rethrow;
      }
      if (mounted) {
        setState(() => _applications[next.role] = next);
      }
    } on FormatException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not copy the document. Use a sample file or try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _exit() {
    final callback = widget.onExit;
    if (callback != null) { callback(); } else { Navigator.of(context).pop(); }
  }

  void _back() {
    if (_busy) {
      return;
    }
    switch (_page) {
      case _Page.roles:
        _exit();
        break;
      case _Page.intro:
      case _Page.status:
      case _Page.dashboard:
        if (widget.initialRole != null) { _exit(); return; }
        setState(() {
          _page = _Page.roles;
          _role = null;
          _error = '';
        });
        break;
      case _Page.details:
        setState(() {
          _page = _app.review == ClinicReview.correction
              ? _Page.status
              : _Page.intro;
          _error = '';
        });
        break;
      case _Page.documents:
        if (_app.review == ClinicReview.correction) {
          setState(() {
            _page = _Page.status;
            _error = '';
          });
        } else {
          _details();
        }
        break;
    }
  }

  String get _title => switch (_page) {
    _Page.roles => 'Switch account',
    _Page.intro => 'Join PetCare',
    _Page.details => _manager ? 'Register branch' : 'Veterinarian profile',
    _Page.documents =>
      _manager ? 'Verify your branch' : 'Verify your credentials',
    _Page.status => 'Application status',
    _Page.dashboard => _manager ? 'Clinic dashboard' : 'Veterinarian dashboard',
  };

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      colorScheme: Theme.of(context).colorScheme.copyWith(
        primary: _rust,
        onPrimary: Colors.white,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: _background,
    ),
    child: _page == _Page.dashboard && !_busy
        ? ClinicOperations(
            key: ValueKey(_role),
            application: _app,
            identity: widget.accountId.isNotEmpty
                ? 'id:${widget.accountId}'
                : 'email:${widget.email.trim().toLowerCase()}',
            onExit: _back,
          )
        : Scaffold(
            backgroundColor: _background,
            appBar: AppBar(
              backgroundColor: _background,
              elevation: 0,
              leading: IconButton(
                tooltip: _page == _Page.roles ? 'Back to Pet Owner' : 'Back',
                onPressed: _busy ? null : _back,
                icon: const Icon(Icons.arrow_back),
              ),
              title: Text(
                _title,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                ),
              ),
            ),
            bottomNavigationBar: _manager && (_page == _Page.details || _page == _Page.documents)
                ? SafeArea(top: false, child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    decoration: const BoxDecoration(color: _background, border: Border(top: BorderSide(color: _line))),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      _primary(_page == _Page.details ? 'Continue' : 'Submit for review',
                        _page == _Page.details ? _continueDetails : (_app.canSubmit ? () => _save(_app.submit(), _Page.status) : null)),
                      const SizedBox(height: 5),
                      Text(_page == _Page.details ? 'Next: verification documents' : 'Saved on this device for the demo', style: const TextStyle(color: _muted, fontSize: 11)),
                    ]),
                  )) : null,
            body: SafeArea(
              child: ListView(
                key: ValueKey(_page),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: LinearProgressIndicator(),
                    ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _panel([
                        Text(
                          _error,
                          style: const TextStyle(color: Color(0xFFBA1A1A)),
                        ),
                      ], color: const Color(0xFFFFEFEB)),
                    ),
                  if (_page == _Page.roles && _busy && _applications.isEmpty)
                    const Text('Loading workspaces...')
                  else if (_page == _Page.roles && widget.initialRole != null)
                    _primary('Back to workspaces', _exit)
                  else
                    ...(switch (_page) {
                      _Page.roles => _roles(),
                      _Page.intro => _intro(),
                      _Page.details => _detailsPage(),
                      _Page.documents => _documentsPage(),
                      _Page.status => _statusPage(),
                      _Page.dashboard => const <Widget>[],
                    }),
                ],
              ),
            ),
          ),
  );

  List<Widget> _roles() => [
    _heading('Your PetCare workspaces', 'Choose how you want to use PetCare.'),
    _panel([
      _row(
        Icons.pets,
        'Pet Owner',
        'Your current personal workspace',
        trailing: const Icon(Icons.check_circle_outline, color: _rust),
        onTap: _busy ? null : _back,
      ),
    ]),
    const SizedBox(height: 12),
    for (final role in ClinicRole.values) ...[
      _panel([
        _row(
          role == ClinicRole.manager
              ? Icons.business
              : Icons.medical_services_outlined,
          role.label,
          _applications[role] == null
              ? (role == ClinicRole.manager
                    ? 'Register one clinic branch'
                    : 'Create your professional profile')
              : '${_applications[role]!.displayName} · ${_reviewLabel(_applications[role]!.review)}',
          onTap: _busy || _error.isNotEmpty ? null : () => _select(role),
        ),
      ]),
      const SizedBox(height: 12),
    ],
    _note(
      'Each branch has its own manager account. A veterinarian can have a separate professional role. This is a device-only preview.',
    ),
    if (!_store.persistent)
      _note(
        'No local account identity is available. Changes in this preview will not persist.',
      ),
  ];

  List<Widget> _intro() => [
    _panel([
      Icon(
        _manager ? Icons.business : Icons.medical_services_outlined,
        color: _rust,
        size: 40,
      ),
      const SizedBox(height: 16),
      _heading(
        _manager ? 'Grow your clinic' : 'Care with confidence',
        _manager
            ? 'Manage bookings, services and your veterinary team in one branch workspace.'
            : 'Create your professional profile and join clinic teams after verification.',
      ),
    ], color: _peach),
    const SizedBox(height: 24),
    _section('What you need'),
    _panel([
      _row(
        Icons.location_on_outlined,
        _manager ? 'Branch details' : 'Professional details',
        _manager
            ? 'Contact information and accurate location'
            : 'Contact information and registration number',
      ),
      const Divider(color: _line),
      _row(
        Icons.description_outlined,
        'Verification documents',
        'PDF, JPG or PNG · up to 10 MB each',
      ),
      const Divider(color: _line),
      _row(
        Icons.verified_user_outlined,
        'Review before activation',
        widget.allowDemoApproval ? 'Access is enabled after approval in the preview' : 'Live access requires PetCare approval',
      ),
    ]),
    const SizedBox(height: 24),
    _primary(
      _manager ? 'Register clinic' : 'Create veterinarian profile',
      _details,
    ),
    _note(
      'Frontend preview only. Do not enter real sensitive identity or medical data.',
    ),
  ];

  Widget _groupHeader(IconData icon, String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(children: [
      Container(width: 42, height: 42, decoration: BoxDecoration(color: _peach, borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 22, color: _rust)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: _ink, fontSize: 16)),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12, height: 1.3)),
      ])),
    ]),
  );

  List<Widget> _detailsPage() => [
    _step(1, 'Details'),
    _heading(_manager ? 'Let’s set up your clinic' : 'Your professional profile',
      _manager ? 'Create a branch profile that helps pet owners find and contact you.' : 'Add your professional details.'),
    if (_manager) ...[
      _panel([
        _groupHeader(Icons.local_hospital_outlined, 'Branch details', 'Your clinic’s name and location'),
        _field('branchName', 'Branch name', icon: Icons.business_outlined, hint: 'e.g. Happy Paws Clinic'),
        const Text('Governorate', style: TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Material(
          color: const Color(0xFFF9F6F3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: _showValidation && _governorate.isEmpty ? const Color(0xFFBA1A1A) : _line)),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), child: _row(
            Icons.location_on_outlined, _governorate.isEmpty ? 'Choose governorate' : _governorate,
            'Egypt', onTap: _busy ? null : _chooseGovernorate,
          )),
        ),
        if (_showValidation && _governorate.isEmpty) const Padding(padding: EdgeInsets.only(top: 5), child: Text('Select a governorate', style: TextStyle(color: Color(0xFFBA1A1A), fontSize: 12))),
        const SizedBox(height: 14),
        _field('address', 'Branch address', icon: Icons.place_outlined, hint: 'Street, building and area', lines: 2),
      ]),
      const SizedBox(height: 14),
      _panel([
        _groupHeader(Icons.call_outlined, 'Contact details', 'How clients can reach your branch'),
        _field('phone', 'Business phone', keyboard: TextInputType.phone, icon: Icons.phone_outlined, hint: '+20 ...'),
        _field('email', 'Business email', keyboard: TextInputType.emailAddress, icon: Icons.email_outlined, hint: 'clinic@example.com'),
      ]),
      const SizedBox(height: 14),
      _panel([
        _groupHeader(Icons.person_outline, 'Manager details', 'Who is responsible for this branch?'),
        _field('name', 'Manager name', icon: Icons.badge_outlined, hint: 'Full name'),
        const Text('You can edit the contact details above.', style: TextStyle(color: _muted, fontSize: 11)),
      ]),
      const SizedBox(height: 14),
      _panel([
        _groupHeader(Icons.pets_rounded, 'Animals treated', 'Select all species your branch accepts.'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final species in ClinicApplication.animalTypes)
            FilterChip(
              label: Text(species), selected: _species.contains(species),
              selectedColor: _peach, checkmarkColor: _rust,
              side: BorderSide(color: _species.contains(species) ? _rust : _line),
              onSelected: _busy ? null : (selected) => setState(() {
                if (selected) { _species.add(species); } else { _species.remove(species); }
              }),
            ),
        ]),
        if (_showValidation && _species.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Select at least one species', style: TextStyle(color: Color(0xFFBA1A1A), fontSize: 12))),
      ]),
      const SizedBox(height: 12),
      const Text('All fields are required.', style: TextStyle(color: _muted, fontSize: 12)),
    ] else ...[
      _field('name', 'Full name'),
      _field('email', 'Professional email', keyboard: TextInputType.emailAddress),
      _field('phone', 'Phone', keyboard: TextInputType.phone),
      _field('registration', 'Professional registration number'),
      _field('specialty', 'Specialty'),
      const SizedBox(height: 24),
      _primary('Continue', _continueDetails),
    ],
  ];

  Future<void> _chooseGovernorate() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section('Select governorate'),
            for (final governorate in ClinicApplication.governorates)
              ListTile(
                title: Text(governorate),
                trailing: governorate == _governorate
                    ? const Icon(Icons.check, color: _rust)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(governorate),
              ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) {
      setState(() => _governorate = selected);
    }
  }

  List<Widget> _documentsPage() => [
    _step(2, 'Documents'),
    _heading('Verification documents', 'Complete each requirement before submitting your application.'),
    _panel([_groupHeader(Icons.shield_outlined, 'Required documents', 'PDF, JPG or PNG · up to 10 MB each'),
      LinearProgressIndicator(value: _app.requiredDocuments.keys.where(_app.documents.containsKey).length / _app.requiredDocuments.length, color: _rust, backgroundColor: _peach),
      const SizedBox(height: 8),
      Text('${_app.documents.length} of ${_app.requiredDocuments.length} added', style: const TextStyle(color: _muted, fontSize: 12)),
    ]),
    const SizedBox(height: 8),
    _note(
      widget.allowDemoApproval ? 'Use sample documents for this demo. Selected files are copied to private app storage, not uploaded. Local data is not encrypted.' : 'Use sample documents only. Secure upload and live admin review are not connected yet.',
    ),
    for (final entry in _app.requiredDocuments.entries) ...[
      _panel([
        _row(
          Icons.description_outlined,
          entry.value,
          _app.documents[entry.key] == null
              ? 'Required'
              : ClinicLocalStore.documentLabel(_app.documents[entry.key]!),
          trailing: Icon(
            _app.documents.containsKey(entry.key)
                ? Icons.check_circle_outline
                : Icons.file_upload_outlined,
            color: _rust,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _busy || !_store.persistent || !widget.allowDemoApproval
              ? null
              : () => _pick(entry.key),
          child: Text(
            _app.documents.containsKey(entry.key)
                ? 'Replace file'
                : 'Select file',
          ),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => _save(
                  _app.copyWith(
                    documents: {
                      ..._app.documents,
                      entry.key: 'Sample document (demo)',
                    },
                  ),
                  _Page.documents,
                ),
          child: const Text('Use sample document'),
        ),
      ]),
      const SizedBox(height: 12),
    ],
    if (!_manager) _primary(
      'Submit for review',
      _app.canSubmit ? () => _save(_app.submit(), _Page.status) : null,
    ),
  ];

  List<Widget> _statusPage() => [
    _step(3, 'Review'),
    _panel([
      Icon(
        _app.review == ClinicReview.correction
            ? Icons.error_outline
            : Icons.schedule,
        color: _rust,
        size: 42,
      ),
      const SizedBox(height: 12),
      _heading(
        _app.review == ClinicReview.correction
            ? 'Action required'
            : 'Verification pending',
        _app.displayName,
      ),
      Text(
        _app.review == ClinicReview.correction ? _app.reason : 'Your application is saved on this device only. It has not been sent to PetCare Admin.',
        style: const TextStyle(color: _muted),
      ),
    ], color: _peach),
    const SizedBox(height: 18),
    _panel([
      _row(
        Icons.check_circle_outline,
        'Application submitted',
        'Local application saved',
      ),
      const Divider(color: _line),
      _row(
        Icons.description_outlined,
        'Documents',
        _app.review == ClinicReview.correction
            ? 'Replacement required'
            : 'Waiting for review',
      ),
      const Divider(color: _line),
      _row(Icons.lock_outline, 'Workspace activation', 'Waiting for approval'),
    ]),
    const SizedBox(height: 18),
    if (_app.review == ClinicReview.correction)
      _primary(
        'Replace documents',
        () => setState(() {
          _page = _Page.documents;
          _error = '';
        }),
      )
    else if (widget.allowDemoApproval) ...[
      _section('Demo review controls'),
      _note(
        'These buttons simulate an admin decision for frontend testing. They do not verify documents or grant real permissions.',
      ),
      _primary(
        'Simulate approval',
        () => _save(_app.demoApprove(), _Page.dashboard),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: _busy
            ? null
            : () => _save(_app.demoRequestCorrection(), _Page.status),
        child: const Text('Simulate correction request'),
      ),
    ],
    const SizedBox(height: 12),
    if (!widget.allowDemoApproval) _panel([
      _row(Icons.info_outline, 'Awaiting live verification', 'Your draft is saved locally. Real document upload and admin review are not connected yet.'),
    ]),
    TextButton(
      onPressed: _busy ? null : _back,
      child: const Text('Back to workspaces'),
    ),
  ];

  String _reviewLabel(ClinicReview review) => switch (review) {
    ClinicReview.draft => 'Draft',
    ClinicReview.pending => 'Under review',
    ClinicReview.correction => 'Action required',
    ClinicReview.approved => 'Demo approved',
  };
  Widget _step(int step, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('STEP $step OF 3  ·  ${label.toUpperCase()}', style: const TextStyle(color: _rust, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
      const SizedBox(height: 12),
      Row(children: [
        for (var i = 1; i <= 3; i++) ...[
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(height: 5, decoration: BoxDecoration(color: i <= step ? _rust : _line, borderRadius: BorderRadius.circular(8))),
            const SizedBox(height: 6),
            Text(const ['Details', 'Documents', 'Review'][i - 1], style: TextStyle(color: i == step ? _rust : _muted, fontSize: 11, fontWeight: i == step ? FontWeight.w700 : FontWeight.w400)),
          ])),
          if (i < 3) const SizedBox(width: 8),
        ],
      ]),
    ]),
  );
  Widget _heading(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: _ink,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: _muted, height: 1.5),
        ),
      ],
    ),
  );
  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: const TextStyle(
        color: _ink,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
  Widget _note(String message) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      message,
      style: const TextStyle(color: _muted, fontSize: 12, height: 1.5),
    ),
  );
  Widget _panel(List<Widget> children, {Color color = Colors.white}) =>
      Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      );
  Widget _row(
    IconData icon,
    String title,
    String subtitle, {
    Widget? trailing,
    VoidCallback? onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _peach,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: _rust, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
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
          if (trailing != null)
            trailing
          else if (onTap != null)
            const Icon(Icons.chevron_right, color: _rust),
        ],
      ),
    ),
  );
  String? _fieldError(String key) {
    if (!_showValidation) return null;
    final value = _controllers[key]?.text.trim() ?? '';
    if (value.isEmpty) return 'Required';
    if (key == 'email' && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) return 'Enter a valid email';
    if (key == 'phone' && value.replaceAll(RegExp(r'\D'), '').length < 7) return 'Enter a valid phone';
    return null;
  }

  Widget _field(String key, String label, {
    TextInputType keyboard = TextInputType.text, IconData? icon, String? hint, int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: _ink, fontSize: 13)),
      const SizedBox(height: 7),
      TextField(
        key: ValueKey('clinic_$key'), controller: _controllers[key], enabled: !_busy,
        keyboardType: lines > 1 ? TextInputType.multiline : keyboard, maxLines: lines, textInputAction: lines > 1 ? TextInputAction.newline : TextInputAction.next,
        onChanged: (_) { if (_showValidation) setState(() {}); },
        style: const TextStyle(color: _ink, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint ?? label, hintStyle: const TextStyle(color: _muted, fontSize: 13),
          prefixIcon: icon == null ? null : Icon(icon, color: _muted, size: 20),
          errorText: _fieldError(key), filled: true, fillColor: const Color(0xFFF9F6F3),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _rust, width: 1.5)),
        ),
      ),
    ]),
  );
  Widget _primary(String label, VoidCallback? action) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: _rust,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: _busy ? null : action,
      child: Text(label),
    ),
  );
}
