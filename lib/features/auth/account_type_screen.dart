import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_routes.dart';
import '../owner/owner_session.dart';
import 'account_destination.dart';
import 'petcare_auth.dart';

const _rust = Color(0xFFBE462D);
const _cream = Color(0xFFFAF8F5);
const _ink = Color(0xFF351D15);
const _muted = Color(0xFF78655D);
const _line = Color(0xFFE4D9D2);

class _AccountOption {
  const _AccountOption(this.id, this.title, this.subtitle, this.icon, this.tint);
  final String id, title, subtitle;
  final IconData icon;
  final Color tint;
}

const _options = [
  _AccountOption('PET_OWNER', 'Pet Owner', 'Care, book visits and shop for your pets.', Icons.pets_rounded, Color(0xFFF4E0D5)),
  _AccountOption('CLINIC_MANAGER', 'Clinic Manager', 'Manage your clinic, team and appointments.', Icons.local_hospital_outlined, Color(0xFFE2EBE4)),
  _AccountOption('VETERINARIAN', 'Veterinarian', 'Care for patients and manage medical visits.', Icons.medical_services_outlined, Color(0xFFE3E9F0)),
  _AccountOption('STORE_MANAGER', 'Store Manager', 'Manage your pet shop and products.', Icons.storefront_outlined, Color(0xFFF4E8CB)),
];

class _AccountPage extends StatelessWidget {
  const _AccountPage({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _cream,
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: ListView(padding: const EdgeInsets.fromLTRB(24, 22, 24, 26), children: children),
    ))),
  );
}

Widget _primary(String label, VoidCallback? onPressed, {Key? key}) => FilledButton(
  key: key, onPressed: onPressed,
  style: FilledButton.styleFrom(backgroundColor: _rust, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
  child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
);

class AccountTypeScreen extends StatefulWidget {
  const AccountTypeScreen({super.key, required this.session});
  final OwnerSession session;
  @override
  State<AccountTypeScreen> createState() => _AccountTypeScreenState();
}

class _AccountTypeScreenState extends State<AccountTypeScreen> {
  String? _selected;
  @override
  void initState() {
    super.initState();
    _selected = widget.session.requestedAccountType;
  }
  bool _busy = false;
  Future<void> _continue() async {
    final selected = _selected;
    if (_busy || selected == null) return;
    setState(() => _busy = true);
    try {
      await PetCareAuth.selectAccountType(widget.session, selected);
      if (mounted) context.go(accountDestination(widget.session), extra: widget.session);
    } on FormatException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save your account type. Try again.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => _AccountPage(children: [
    Row(children: [
      Container(width: 42, height: 42, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _rust, borderRadius: BorderRadius.circular(14)), child: Image.asset('assets/images/petcare_intro/petcare_mark.png')),
      const SizedBox(width: 10),
      const Text('PetCare', style: TextStyle(color: _ink, fontSize: 20, fontWeight: FontWeight.w800)),
      const Spacer(),
      Text(widget.session.requestedAccountTypes.isEmpty ? 'ACCOUNT SETUP' : 'YOUR WORKSPACES', style: const TextStyle(color: _muted, fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
    ]),
    const SizedBox(height: 28),
    Text(widget.session.requestedAccountTypes.isEmpty ? 'How will you\nuse PetCare?' : 'Choose your\nworkspace', style: const TextStyle(color: _ink, fontSize: 34, height: 1.12, letterSpacing: -1.4, fontWeight: FontWeight.w800)),
    const SizedBox(height: 10),
    Text(widget.session.requestedAccountTypes.isEmpty ? 'Choose the account type that best fits you.' : 'Switch to an existing account type or add another using the same email.', style: const TextStyle(color: _muted, height: 1.5, fontSize: 14)),
    const SizedBox(height: 22),
    for (final option in _options) Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(selected: _selected == option.id, button: true, child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19), side: BorderSide(color: _selected == option.id ? _rust : _line, width: _selected == option.id ? 1.8 : 1)),
        child: InkWell(
          key: Key('account_type_${option.id}'),
          borderRadius: BorderRadius.circular(19),
          onTap: _busy ? null : () => setState(() => _selected = option.id),
          child: Padding(padding: const EdgeInsets.all(13), child: Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: option.tint, borderRadius: BorderRadius.circular(14)), child: Icon(option.icon, color: _ink, size: 25)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(option.title, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              if (widget.session.requestedAccountTypes.contains(option.id))
                const Text('ADDED', style: TextStyle(color: _rust, fontSize: 10, fontWeight: FontWeight.w700)),
              Text(option.subtitle, style: const TextStyle(color: _muted, fontSize: 12, height: 1.4)),
            ])),
            const SizedBox(width: 8),
            Icon(_selected == option.id ? Icons.check_circle_rounded : Icons.radio_button_unchecked, color: _selected == option.id ? _rust : _line, size: 23),
          ])),
        ),
      )),
    ),
    const SizedBox(height: 8),
    _primary(_busy ? 'Saving…' : (_selected != null && !widget.session.requestedAccountTypes.contains(_selected) && widget.session.requestedAccountTypes.isNotEmpty ? 'Add & continue' : 'Continue'), _busy || _selected == null ? null : _continue, key: const Key('account_type_continue')),
    const SizedBox(height: 12),
    const Text('Professional account types require verification before live access.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
    TextButton(onPressed: _busy ? null : () async { await PetCareAuth.signOut(); if (context.mounted) context.go(AppRoutes.signIn); }, child: const Text('Sign out')),
  ]);
}

class ProfessionalSetupScreen extends StatelessWidget {
  const ProfessionalSetupScreen({super.key, required this.session});
  final OwnerSession session;
  @override
  Widget build(BuildContext context) {
    final option = _options.firstWhere((item) => item.id == session.requestedAccountType, orElse: () => _options.first);
    return _AccountPage(children: [
      const SizedBox(height: 38),
      Center(child: Container(width: 88, height: 88, decoration: BoxDecoration(color: option.tint, borderRadius: BorderRadius.circular(26)), child: Icon(option.icon, size: 44, color: _ink))),
      const SizedBox(height: 24),
      Text(option.title, textAlign: TextAlign.center, style: const TextStyle(color: _ink, fontSize: 30, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      const Text('Your account type has been saved.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 15)),
      const SizedBox(height: 28),
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _line)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.verified_user_outlined, color: _rust, size: 30),
        const SizedBox(height: 12),
        const Text('Verification required', style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 18)),
        const SizedBox(height: 8),
        const Text('Professional access is not active. Verification and onboarding will be available when the professional account workflow is connected. No application has been submitted yet.', style: TextStyle(color: _muted, fontSize: 14, height: 1.6)),
        const SizedBox(height: 12),
        Text(session.email, style: const TextStyle(color: _ink, fontSize: 13)),
      ])),
      const SizedBox(height: 24),
      _primary('Switch account', () => context.go(AppRoutes.accountType, extra: session)),
      TextButton(onPressed: () async { await PetCareAuth.signOut(); if (context.mounted) context.go(AppRoutes.signIn); }, child: const Text('Sign out')),
    ]);
  }
}
