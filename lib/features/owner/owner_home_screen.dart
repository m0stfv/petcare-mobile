import 'dart:async';
import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:flutter/services.dart' show SystemUiOverlayStyle, rootBundle;
import 'package:flutter/widgets.dart' as fw show AnnotatedRegion;
// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    as fm
    show DropdownButtonFormField, DropdownMenuItem, InputDecoration;
import 'package:file_selector/file_selector.dart' show openFile, XTypeGroup;
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import 'owner_session.dart';
import 'owner_local_account_store.dart';
import 'owner_local_files.dart';
import 'owner_rules.dart';

part 'owner_frontend.dart';
part 'owner_phase3.dart';
part 'owner_phase4.dart';
part 'owner_phase5.dart';
part 'owner_local_storage.dart';
part 'owner_stability.dart';

const _rust = Color(0xFFBE462D);
const _ink = Color(0xFF30241F);
const _muted = Color(0xFF78655D);
const _peach = Color(0xFFFCECE4);
const _soft = Color(0xFFF7F3F1);
const _line = Color(0xFFECDDD5);
const _hero = Color(0xFFA43D2B);

/// Native Flutter implementation of the original Terracotta owner shell.
/// Owner preview data is persisted locally per demo profile; no backend is connected.
class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key, required this.session});
  final OwnerSession session;
  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  final _demo = _OwnerDemo();
  late final _flows = _OwnerFlows(this);
  late final _LocalWorkspace _workspace = _LocalWorkspace(this);
  bool _restoringLocalWorkspace = false;
  @override
  void initState() {
    super.initState();
    _demo.addListener(_refresh);
    if (session.id.isEmpty) {
      session.id = OwnerLocalAccountStore.newLocalId();
    }
    unawaited(_initializeLocalPersistence());
  }

  Future<void> _initializeLocalPersistence() async {
    _restoringLocalWorkspace = true;
    try {
      await _workspace.restoreIfExists();
    } catch (error) {
      debugPrint('PetCare local workspace restore: $error');
    } finally {
      _restoringLocalWorkspace = false;
    }
    if (!mounted) return;
    if (_workspace.blocked) {
      setState(() {});
      return;
    }
    _workspace.enabled = true;
    await _workspace.schedule();
    if (!mounted) return;
    try {
      await OwnerLocalAccountStore.saveSession(session);
    } catch (error) {
      debugPrint('PetCare local profile save: $error');
    }
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
      _workspace.schedule();
      if (!_restoringLocalWorkspace && !_workspace.blocked) {
        unawaited(
          OwnerLocalAccountStore.saveSession(session).catchError((error) {
            debugPrint('PetCare local profile auto-save: $error');
          }),
        );
      }
    }
  }

  @override
  void dispose() {
    _demo.removeListener(_refresh);
    _demo.dispose();
    super.dispose();
  }

  int _tab = 0;
  int _selectedPet = 0;
  OwnerSession get session => widget.session;
  OwnerPet? get pet => session.pets.isEmpty
      ? null
      : session.pets[_selectedPet.clamp(0, session.pets.length - 1).toInt()];

  void _switch(int index) {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    setState(() => _tab = index);
  }

  Future<void> _addPet() async {
    await context.push<void>(AppRoutes.petSetup, extra: session);
    if (!mounted) return;
    setState(() {
      if (session.pets.isNotEmpty) {
        _selectedPet = session.pets.length - 1;
      }
    });
    _workspace.schedule();
    await OwnerLocalAccountStore.saveSession(session);
  }

  Future<void> _open(
    String title,
    Widget content, {
    Widget? bottomNavigationBar,
  }) async {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => Theme(
          data: _ownerTheme4(routeContext),
          child: Scaffold(
            backgroundColor: const Color(0xFFFAF8F5),
            bottomNavigationBar: bottomNavigationBar,
            appBar: AppBar(
              backgroundColor: Colors.white,
              foregroundColor: _ink,
              surfaceTintColor: Colors.transparent,
              systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
                systemNavigationBarColor: Colors.white,
                systemNavigationBarIconBrightness: Brightness.dark,
              ),
              title: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
            ),
            body: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [content],
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) {
      setState(() {});
      _workspace.schedule();
    }
  }

  void _empty(String title, String explanation, IconData icon) {
    _open(title, _emptyPanel(icon, title, explanation));
  }

  void _notifications() => _flows.notifications();
  void _bookings() => _flows.bookings();
  void _orders() => _flows.orders();
  void _favorites() => _flows.favorites();
  void _adoption() => _flows.listings(true);
  void _lost() => _flows.listings(false);
  void _clinics() => _flows.clinics();
  void _scan() => _open(
    'AI Scan',
    _ScanPreview(
      pets: session.pets,
      onFindVet: _clinics,
      data: _demo,
      initial: pet,
    ),
  );
  void _passport(OwnerPet selected) => _open(
    'Health passport',
    _flows.live(
      (context) => session.pets.contains(selected)
          ? _Passport(
              pet: selected,
              onScan: () => _open(
                'AI Scan',
                _ScanPreview(
                  pets: session.pets,
                  onFindVet: _clinics,
                  data: _demo,
                  initial: selected,
                ),
              ),
              data: _demo,
              flows: _flows,
              onRecords: () => _flows.records(selected),
              onReminders: () => _flows.records(selected, reminder: true),
              onEdit: () => _flows.editPet(selected),
            )
          : _emptyPanel(Icons.pets, 'Pet removed', 'Return to My pets.'),
    ),
  );
  Future<void> _choosePet() async {
    if (session.pets.isEmpty) {
      await _addPet();
      return;
    }
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Choose your pet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < session.pets.length; i++)
              _item(
                session.pets[i].name,
                session.pets[i].breed,
                Icons.pets,
                () => Navigator.of(sheet).pop(i),
                leading: _petPhoto(session.pets[i], 44),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _selectedPet = selected);
    }
  }

  void _search() => _flows.search();
  void _stepPet(int direction) {
    if (session.pets.length > 1) {
      setState(
        () => _selectedPet =
            (_selectedPet.clamp(0, session.pets.length - 1).toInt() +
                direction) %
            session.pets.length,
      );
    }
  }

  Widget _home() {
    final current = pet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Original wordmark is only on Home, never repeated across the tabs.
        Row(
          children: [
            const Icon(Icons.pets, color: _rust, size: 29),
            const SizedBox(width: 4),
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontFamily: 'serif',
                  color: _ink,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
                children: [
                  TextSpan(text: 'Pet'),
                  TextSpan(
                    text: 'Care',
                    style: TextStyle(color: _rust),
                  ),
                ],
              ),
            ),
            const Spacer(),
            _profileRoundAction6(session, () => _switch(4)),
            const SizedBox(width: 8),
            _roundAction(
              _demo.notices.any((n) => !_demo.readNotices.contains(n.id))
                  ? Icons.notifications_active
                  : Icons.notifications_none,
              'Notifications',
              _notifications,
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Welcome back,',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
        Text(
          session.firstName,
          key: const Key('owner_welcome_name'),
          style: const TextStyle(
            fontFamily: 'serif',
            color: _rust,
            fontSize: 29,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.location_on_outlined, color: _rust, size: 20),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                session.location.isEmpty
                    ? 'Location not set'
                    : session.location,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _searchBox('Search vets, products and services', _search),
        const SizedBox(height: 10),
        if (current != null) ...[
          Row(
            children: [
              const Expanded(child: _Section('My Pet')),
              if (session.pets.length > 1)
                IconButton(
                  tooltip: 'Switch pet',
                  onPressed: _choosePet,
                  icon: const Icon(Icons.expand_more, color: _rust),
                ),
              TextButton(
                onPressed: () => _switch(2),
                child: const Text('My pets'),
              ),
            ],
          ),
          GestureDetector(
            onHorizontalDragEnd: (details) =>
                _stepPet((details.primaryVelocity ?? 0) < 0 ? 1 : -1),
            child: Material(
              color: _peach,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                key: const Key('owner_pet_card'),
                borderRadius: BorderRadius.circular(20),
                onTap: () => _passport(current),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _column([
                          Text(
                            current.name,
                            style: const TextStyle(
                              fontFamily: 'serif',
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          Text(current.breed),
                          Text(
                            '${current.age} · ${current.gender}',
                            style: const TextStyle(color: _muted),
                          ),
                          _gap(),
                          const Text(
                            'View health passport ›',
                            style: TextStyle(
                              color: _rust,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      _petPhoto(current, 96),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (session.pets.length > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < session.pets.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _selectedPet = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 8,
                      ),
                      child: Container(
                        width: i == _selectedPet ? 17 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _selectedPet ? _rust : _line,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 5),
        ] else ...[
          _box(
            color: _peach,
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Pet',
                        style: TextStyle(
                          color: _ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Add your companion to get started.',
                        style: TextStyle(color: _muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.pets, color: _rust, size: 42),
              ],
            ),
          ),
          const SizedBox(height: 6),
          _primary(
            'Add a new pet',
            _addPet,
            key: const Key('owner_add_pet_home'),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(child: _Section('Quick services')),
            TextButton(
              onPressed: () => _switch(1),
              child: const Text(
                'View all ›',
                style: TextStyle(
                  color: _rust,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _quick('Vet', Icons.medical_services_outlined, _clinics),
            _quick('Store', Icons.shopping_bag_outlined, () => _switch(3)),
            _quick('Adoption', Icons.favorite_border, _adoption),
            _quick('Lost pets', Icons.search, _lost),
            _quick('AI Scan', Icons.center_focus_strong, _scan),
          ],
        ),
        const SizedBox(height: 14),
        if (_demo.bookings.any((b) => _upcoming6(b))) ...[
          const _Section('Upcoming appointment'),
          const SizedBox(height: 7),
          for (final b
              in (_demo.bookings.where(_upcoming6).toList()
                    ..sort((a, b) => a.date.compareTo(b.date)))
                  .take(2))
            _item(
              b.clinic.name,
              '${b.pet.name} · ${_day(b.date)} · ${b.status}',
              Icons.event_available_outlined,
              () => _flows.booking(b),
            ),
        ],
        if (current != null) ...[_gap(), _dailyCare(_flows, current)],
        if (_demo.savedClinics.isNotEmpty) ...[
          _gap(),
          const _Section('Your favorite clinic'),
          _gap(),
          _item(
            _demo.savedClinics.first.name,
            'Saved clinic',
            Icons.favorite_border,
            () => _flows.clinic(_demo.savedClinics.first),
          ),
        ],
        _gap(),
        _sectionLink('Clinics near you', _clinics),
        const Text(
          'Sample clinics · Demo data',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
        _gap(),
        for (final c in _clinicsData.take(2))
          _item(
            c.name,
            '${c.area} · ★ ${c.rating} · ${c.distance} km',
            Icons.medical_services_outlined,
            () => _flows.clinic(c),
            leading: _photoTile(
              _clinicPhoto5(c),
              Icons.medical_services_outlined,
              56,
            ),
          ),
        _sectionLink('Recommended essentials', () => _switch(3)),
        _gap(),
        _productGrid(
          _flows,
          _products
              .where((p) => current == null || p.fits(current.species))
              .take(2)
              .toList(),
        ),
        _gap(),
        if (_demo.orders.any((o) => o.status == 'Delivered')) ...[
          _sectionLink('Buy again', _orders),
          _gap(),
          for (final o
              in _demo.orders.where((o) => o.status == 'Delivered').take(1))
            _item(o.store, 'Repeat your previous order', Icons.replay, () {
              _demo.reorder(o);
              _flows.cart();
            }),
        ],
        _serviceTile(
          'A home changes everything',
          'Explore adoption',
          'adoption',
          Icons.favorite_border,
          _adoption,
        ),
        if (_demo.orders.any((o) => o.status != 'Delivered')) ...[
          _gap(),
          _sectionLink('Active orders', _orders),
          for (final o
              in _demo.orders.where((o) => o.status != 'Delivered').take(2))
            _item(
              o.store,
              o.status,
              Icons.inventory_2_outlined,
              () => _flows.order(o),
            ),
        ],
      ],
    );
  }

  Widget _services() => _column([
    const _Heading('Explore PetCare', 'Everything your pet needs', serif: true),
    _searchBox('Search by service or name', _search),
    _gap(),
    _serviceTile(
      'Veterinary clinics',
      'Find the right care for your pet',
      'clinic',
      Icons.medical_services_outlined,
      _clinics,
      large: true,
    ),
    _gap(),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _serviceTile(
            'Pet store',
            'Everyday essentials',
            'shop',
            Icons.shopping_bag_outlined,
            () => _switch(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _serviceTile(
            'Adoption',
            'Find a companion',
            'adoption',
            Icons.favorite_border,
            _adoption,
          ),
        ),
      ],
    ),
    _gap(),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _serviceTile(
            'Lost & found',
            'Help reunite pets',
            'lostdog',
            Icons.search,
            _lost,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _serviceTile(
            'AI Scan',
            'Photo screening',
            'scan',
            Icons.center_focus_strong,
            _scan,
          ),
        ),
      ],
    ),
  ]);
  Widget _pets() => _column([
    Row(
      children: [
        Expanded(
          child: _Heading(
            'My pets',
            '${session.pets.length} ${session.pets.length == 1 ? 'companion' : 'companions'}',
            serif: true,
          ),
        ),
        _roundAction(Icons.add, 'Add a new pet', _addPet),
      ],
    ),
    if (session.pets.isEmpty) ...[
      _emptyPanel(
        Icons.pets,
        'No pets yet',
        'Add your first companion whenever you are ready.',
      ),
      _gap(),
      _primary('Add a new pet', _addPet, key: const Key('owner_add_pet')),
    ],
    for (final animal in session.pets) ...[_petCard4(this, animal), _gap()],
    if (session.archivedPets.isNotEmpty) ...[
      _item(
        'Archived pets',
        '${session.archivedPets.length} · History retained',
        Icons.archive_outlined,
        () => _open('Archived pets', _archivedPetsB()),
      ),
      _gap(),
    ],
    const _Section('Upcoming care'),
    _gap(),
    _item(
      'Pet calendar',
      'All companions · Upcoming reminders',
      Icons.calendar_today_outlined,
      _flows.calendar,
    ),
  ]);
  Widget _archivedPetsB() => _flows.live(
    (context) => _column([
      const Text(
        'Archived pets are excluded from active care. Restore a pet to manage its records again.',
      ),
      _gap(),
      if (session.archivedPets.isEmpty)
        _emptyPanel(
          Icons.archive_outlined,
          'No archived pets',
          'Restored pets appear in My pets.',
        ),
      for (final animal in session.archivedPets) ...[
        _box(
          child: _column([
            Row(
              children: [
                _petPhoto(animal, 56),
                const SizedBox(width: 12),
                Expanded(child: Text('${animal.name} · ${animal.breed}')),
              ],
            ),
            _gap(),
            Text(
              '${(_demo.records[animal] ?? []).length} medical records retained',
            ),
            for (final record in _demo.records[animal] ?? <_Care>[])
              Text(
                '${record.title} · ${_day(record.date)}',
                style: const TextStyle(color: _muted),
              ),
            OutlinedButton(
              onPressed: () {
                _demo.change(() {
                  session.restorePet(animal);
                  _selectedPet = session.pets.indexOf(animal);
                });
              },
              child: const Text('Restore pet'),
            ),
          ]),
        ),
        _gap(),
      ],
    ]),
  );
  Widget _store() => _StoreLanding(flows: _flows, pet: pet);
  Widget _profile() => _profile5(this);
  @override
  Widget build(BuildContext context) =>
      fw.AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Theme(
          data: _ownerTheme4(context),
          child: Scaffold(
            backgroundColor: const Color(0xFFFAF8F5),
            body: SafeArea(
              bottom: false,
              child: ListView(
                key: ValueKey('owner-tab-$_tab'),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                children: [
                  if (_workspace.blocked)
                    _status5('Local workspace protected', _workspace.error),
                  switch (_tab) {
                    0 => _home(),
                    1 => _services(),
                    2 => _pets(),
                    3 => _store(),
                    _ => _profile(),
                  },
                ],
              ),
            ),
            bottomNavigationBar: SafeArea(
              top: false,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: _line)),
                ),
                padding: const EdgeInsets.fromLTRB(5, 6, 5, 4),
                child: Row(
                  children: [
                    for (var i = 0; i < 5; i++)
                      Expanded(
                        child: Semantics(
                          selected: i == _tab,
                          button: true,
                          child: InkWell(
                            key: Key('owner_tab_$i'),
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _switch(i),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              decoration: BoxDecoration(
                                color: i == _tab ? _peach : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    [
                                      Icons.home_outlined,
                                      Icons.grid_view,
                                      Icons.pets,
                                      Icons.shopping_bag_outlined,
                                      Icons.person_outline,
                                    ][i],
                                    color: i == _tab ? _rust : _ink,
                                    size: 24,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    [
                                      'Home',
                                      'Services',
                                      'Pets',
                                      'Store',
                                      'Profile',
                                    ][i],
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: i == _tab ? _rust : _ink,
                                      fontWeight: i == _tab
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.subtitle, {this.serif = false});
  final String title, subtitle;
  final bool serif;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: _ink,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            fontFamily: serif ? 'serif' : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13)),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'serif',
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: _ink,
    ),
  );
}

Widget _box({
  required Widget child,
  Color color = Colors.white,
  EdgeInsets padding = const EdgeInsets.all(12),
}) => Material(
  color: color,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
    side: const BorderSide(color: _line),
  ),
  child: Padding(padding: padding, child: child),
);
Widget _iconTile(IconData icon) => Container(
  width: 42,
  height: 42,
  decoration: BoxDecoration(
    color: _peach,
    borderRadius: BorderRadius.circular(13),
  ),
  child: Icon(icon, color: _rust, size: 23),
);
Widget _roundAction(IconData icon, String tooltip, VoidCallback onTap) =>
    Material(
      color: _peach,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: _ink),
        constraints: const BoxConstraints(minHeight: 42, minWidth: 42),
      ),
    );
Widget _primary(String label, VoidCallback onTap, {Key? key}) => FilledButton(
  key: key,
  onPressed: onTap,
  style: FilledButton.styleFrom(
    backgroundColor: _rust,
    foregroundColor: Colors.white,
    minimumSize: const Size(double.infinity, 48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
);
Widget _searchBox(String label, VoidCallback onTap) => Material(
  color: _soft,
  borderRadius: BorderRadius.circular(14),
  child: InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Row(
        children: [
          const Icon(Icons.search, color: _muted, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
          ),
          const Icon(Icons.tune, color: _rust, size: 20),
        ],
      ),
    ),
  ),
);
Widget _item(
  String title,
  String subtitle,
  IconData icon,
  VoidCallback onTap, {
  Widget? leading,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: const BorderSide(color: _line),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            leading ?? _iconTile(icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _muted, size: 18),
          ],
        ),
      ),
    ),
  ),
);
Widget _quick(String label, IconData icon, VoidCallback onTap) => Expanded(
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: Material(
      color: _peach,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Column(
            children: [
              Icon(icon, color: _rust, size: 24),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
Widget _emptyPanel(IconData icon, String title, String subtitle) => _box(
  color: _soft,
  child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      children: [
        Icon(icon, size: 35, color: _rust),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 13),
        ),
      ],
    ),
  ),
);
Widget _petPhoto(OwnerPet pet, double size) => ClipRRect(
  borderRadius: BorderRadius.circular(10),
  child: SizedBox(
    width: size,
    height: size,
    child: pet.photo == null
        ? Container(
            color: _peach,
            child: const Icon(Icons.pets, color: _rust),
          )
        : Image.memory(
            pet.photo!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.pets, color: _rust),
          ),
  ),
);

class _Passport extends StatelessWidget {
  const _Passport({
    required this.pet,
    required this.onScan,
    required this.onRecords,
    required this.onReminders,
    required this.onEdit,
    required this.data,
    required this.flows,
  });
  final OwnerPet pet;
  final VoidCallback onScan, onRecords, onReminders, onEdit;
  final _OwnerDemo data;
  final _OwnerFlows flows;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        '${pet.name} · Digital medical profile',
        style: const TextStyle(color: _muted, fontSize: 13),
      ),
      const SizedBox(height: 12),
      _box(
        color: _peach,
        child: _column([
          Row(
            children: [
              _petPhoto(pet, 86),
              const SizedBox(width: 12),
              Expanded(child: _Heading(pet.name, pet.breed, serif: true)),
              IconButton(
                tooltip: 'Edit pet profile',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, color: _rust),
              ),
            ],
          ),
          const Divider(color: _line),
          _detail4(Icons.info_outline, 'Age', pet.age),
          _detail4(Icons.pets, 'Gender', pet.gender),
          _detail4(
            Icons.monitor_weight_outlined,
            'Weight',
            pet.weight.isEmpty ? 'Not recorded' : pet.weight,
          ),
        ]),
      ),
      _gap(),
      const _Section('Health overview'),
      _gap(),
      _healthSummary5(data, pet, flows),
      const SizedBox(height: 16),
      const _Section('Health information'),
      const SizedBox(height: 8),
      _item(
        'Medical records',
        'Vaccinations, visits and files',
        Icons.description_outlined,
        onRecords,
      ),
      _item(
        'Medication & allergies',
        'Medication schedule and reported conditions',
        Icons.medication_outlined,
        () => flows.page(
          'Medications',
          _CareScreen(
            pet: pet,
            data: data,
            reminder: false,
            initial: 'Medications',
          ),
        ),
      ),
      _item(
        'Weight tracker',
        'Record and view weight over time',
        Icons.monitor_weight_outlined,
        () => flows.page('Weight tracker', _WeightScreen(pet: pet, data: data)),
      ),
      _item(
        'AI Scan history',
        'Saved demo scan previews',
        Icons.history,
        () => flows.page('AI Scan history', _scanHistory(data, pet)),
      ),
      _item(
        'Health reminders',
        'Upcoming care schedule',
        Icons.calendar_today_outlined,
        onReminders,
      ),
      _item(
        'AI Scan for ${pet.name}',
        'Photo screening',
        Icons.center_focus_strong,
        onScan,
      ),
      _gap(),
      _petId4(pet),
      _gap(),
      const _Section('Medical timeline'),
      _gap(),
      if (data.care(pet, false).isEmpty)
        _emptyPanel(
          Icons.description_outlined,
          'No medical records yet',
          'Add a record from the health information above.',
        )
      else
        for (final r
            in (data.care(pet, false).toList()
                  ..sort((a, b) => b.date.compareTo(a.date)))
                .take(3))
          _item(
            r.title,
            '${_day(r.date)} · ${r.type}',
            Icons.description_outlined,
            onRecords,
          ),
      if ((data.weights[pet] ?? []).isNotEmpty) ...[
        _gap(),
        const _Section('Weight history'),
        _gap(),
        _box(
          child: SizedBox(
            height: 120,
            child: CustomPaint(
              painter: _WeightChart(data.weights[pet]!),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ],
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => flows.page(
          'Share health passport',
          _SharePassport(pet: pet, data: data),
        ),
        child: const Text(
          'Share health passport',
          style: TextStyle(color: _rust),
        ),
      ),
    ],
  );
}

class _OwnerSearch extends StatefulWidget {
  const _OwnerSearch({required this.actions, required this.recent});
  final List<String> recent;
  final List<(String, String, IconData, VoidCallback)> actions;
  @override
  State<_OwnerSearch> createState() => _OwnerSearchState();
}

class _OwnerSearchState extends State<_OwnerSearch> {
  String _query = '', category = 'All';
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  String group((String, String, IconData, VoidCallback) a) {
    if (a.$3 == Icons.medical_services_outlined) {
      return 'Clinics';
    }
    if (a.$3 == Icons.pets) {
      return a.$2.startsWith('Adoption')
          ? 'Adoption'
          : a.$2.startsWith('Lost') || a.$2.startsWith('Found')
          ? 'Lost pets'
          : 'My pets';
    }
    if (_products.any((p) => p.name == a.$1)) {
      return 'Products';
    }
    return 'Services';
  }

  void remember() {
    if (_query.isNotEmpty) {
      widget.recent.remove(_query);
      widget.recent.insert(0, _query);
      if (widget.recent.length > 8) {
        widget.recent.removeLast();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = widget.actions
        .where(
          (a) =>
              '${a.$1} ${a.$2}'.toLowerCase().contains(_query) &&
              (category == 'All' || group(a) == category),
        )
        .toList();
    return _column([
      TextField(
        key: const Key('owner_search_input'),
        controller: controller,
        onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        onSubmitted: (_) => setState(remember),
        decoration: InputDecoration(
          hintText: 'Search vets, products and services',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Clear search',
            onPressed: () => setState(() {
              controller.clear();
              _query = '';
            }),
            icon: const Icon(Icons.close),
          ),
          border: const OutlineInputBorder(),
        ),
      ),
      _gap(),
      _chips(
        [
          'All',
          'Clinics',
          'Products',
          'Adoption',
          'Lost pets',
          'My pets',
          'Services',
        ],
        category,
        (v) => setState(() => category = v),
      ),
      _gap(),
      if (_query.isEmpty && widget.recent.isNotEmpty) ...[
        const _Section('Recent searches'),
        Wrap(
          spacing: 6,
          children: [
            for (final q in widget.recent)
              ActionChip(
                label: Text(q),
                onPressed: () => setState(() {
                  controller.text = q;
                  _query = q;
                }),
              ),
          ],
        ),
        _gap(),
      ],
      for (final g in [
        'Clinics',
        'Products',
        'Adoption',
        'Lost pets',
        'My pets',
        'Services',
      ])
        if (matches.any((a) => group(a) == g)) ...[
          _Section(g),
          _gap(),
          for (final a in matches.where((a) => group(a) == g))
            _item(a.$1, a.$2, a.$3, () {
              remember();
              a.$4();
            }),
          _gap(),
        ],
      if (matches.isEmpty)
        _emptyPanel(
          Icons.search,
          'No results',
          'Try a different search or filter.',
        ),
    ]);
  }
}

class _ScanPreview extends StatefulWidget {
  const _ScanPreview({
    required this.pets,
    required this.onFindVet,
    required this.data,
    this.initial,
  });
  final VoidCallback onFindVet;
  final List<OwnerPet> pets;
  final _OwnerDemo data;
  final OwnerPet? initial;
  @override
  State<_ScanPreview> createState() => _ScanPreviewState();
}

class _ScanPreviewState extends State<_ScanPreview> {
  OwnerPet? selected;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    selected = widget.initial;
  }

  Future<void> pick(ImageSource source) async {
    if (busy) {
      return;
    }
    setState(() => busy = true);
    try {
      final f = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (f == null) {
        return;
      }
      final bytes = await f.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        throw StateError('Too large');
      }
      if (!mounted) {
        return;
      }
      final scan = _ScanEntry(DateTime.now(), bytes);
      final pet = selected;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (ctx) => Scaffold(
            appBar: AppBar(title: const Text('Scan result')),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _demoNote(),
                  _gap(),
                  _scanPhoto5(ctx, bytes),
                  _gap(),
                  if (pet != null) Text('${pet.name} · ${_day(scan.date)}'),
                  _status5(
                    'No analysis performed',
                    'AI model not connected. This is a photo preview.',
                  ),
                  _gap(),
                  const _Section('Analysis summary'),
                  _box(
                    child: _column([
                      _detail4(
                        Icons.center_focus_strong,
                        'Detected area',
                        'Not analyzed',
                      ),
                      _detail4(
                        Icons.visibility_outlined,
                        'Visual observations',
                        'No medical findings',
                      ),
                      const Text(
                        'Consult a veterinarian if you are concerned. Photo screening does not replace a veterinary examination.',
                      ),
                    ]),
                  ),
                  _gap(),
                  _primary('Find a veterinarian', widget.onFindVet),
                  if (pet != null)
                    OutlinedButton(
                      onPressed: () {
                        widget.data.change(() {
                          final history = widget.data.scans.putIfAbsent(
                            pet,
                            () => [],
                          );
                          if (!history.contains(scan)) {
                            history.add(scan);
                          }
                        }, 'Demo scan saved');
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Preview saved locally'),
                          ),
                        );
                      },
                      child: const Text('Save to medical records'),
                    ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Scan again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open photo. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => _column([
    const _Heading(
      'Check your pet',
      'Take or upload a clear photo of the area you are concerned about.',
      serif: true,
    ),
    _demoPhoto('scan', Icons.camera_alt_outlined, height: 110),
    _gap(),
    if (widget.pets.isNotEmpty) ...[
      const _Section('Save to pet (optional)'),
      Wrap(
        spacing: 6,
        children: [
          for (final p in widget.pets)
            ChoiceChip(
              label: Text(p.name),
              selected: p == selected,
              onSelected: (v) => setState(() => selected = v ? p : null),
            ),
        ],
      ),
      _gap(),
    ],
    _box(
      color: _soft,
      child: const SizedBox(
        height: 145,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: _rust, size: 44),
            SizedBox(height: 10),
            Text(
              'Add a pet photo',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Any visible area of concern'),
          ],
        ),
      ),
    ),
    _gap(),
    _primary('Take photo', () => pick(ImageSource.camera)),
    OutlinedButton.icon(
      onPressed: busy ? null : () => pick(ImageSource.gallery),
      icon: const Icon(Icons.photo_library_outlined),
      label: const Text('Upload photo'),
    ),
    if (busy) const LinearProgressIndicator(),
    _gap(),
    const Text(
      'Use natural light and keep your pet comfortable. Do not delay veterinary care for an urgent concern.',
    ),
    _gap(),
    _box(
      color: _peach,
      child: const Text(
        'Frontend preview only. The photo goes directly to the result preview. No AI model is connected and no medical analysis is performed.',
      ),
    ),
    if (selected != null)
      OutlinedButton(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('AI Scan history')),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [_scanHistory(widget.data, selected!)],
              ),
            ),
          ),
        ),
        child: const Text('Scan history'),
      ),
  ]);
}
