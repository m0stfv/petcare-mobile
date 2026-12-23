import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import '../auth/petcare_auth.dart';
import '../auth/account_destination.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/localization/locale_provider.dart';
import '../../core/router/app_routes.dart';
import '../owner/owner_session.dart';
import '../owner/owner_local_account_store.dart';

const _rust = Color(0xFFBE462D);
const _cream = Color(0xFFFAF8F5);
const _ink = Color(0xFF351D15);
const _muted = Color(0xFF78655D);
const _line = Color(0xFFE4D9D2);

class _SetupFrame extends StatelessWidget {
  const _SetupFrame({
    required this.title,
    required this.subtitle,
    required this.children,
    this.back,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;
  final VoidCallback? back;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _cream,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            children: [
              if (back != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    onPressed: back,
                    icon: const Icon(Icons.arrow_back_rounded, color: _ink),
                  ),
                ),
              const SizedBox(height: 30),
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 34),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onPressed, this.buttonKey});
  final String label;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  @override
  Widget build(BuildContext context) => FilledButton(
    key: buttonKey,
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: _rust,
      foregroundColor: Colors.white,
      minimumSize: const Size(double.infinity, 56),
      shape: const StadiumBorder(),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.fieldKey,
    this.validator,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
    this.prefix,
    this.hint,
  });
  final TextEditingController controller;
  final String label;
  final Key fieldKey;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;
  final IconData? prefix;
  final String? hint;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: fieldKey,
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          obscureText: obscure,
          enableSuggestions: !obscure,
          autocorrect: !obscure,
          style: const TextStyle(color: _ink),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            suffixIcon: suffix,
            prefixIcon: prefix == null ? null : Icon(prefix, color: _muted, size: 21),
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _rust, width: 1.5),
            ),
          ),
        ),
      ],
    ),
  );
}

class AccountSetupScreen extends ConsumerStatefulWidget {
  const AccountSetupScreen({super.key, this.createAccount = false});
  final bool createAccount;
  @override
  ConsumerState<AccountSetupScreen> createState() => _AccountSetupScreenState();
}

class _AccountSetupScreenState extends ConsumerState<AccountSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _notice(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try { await action(); }
    on FirebaseAuthException catch (error) {
      _notice(switch (error.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Incorrect email or password.',
        'email-already-in-use' => 'An account already exists. Sign in instead.',
        'weak-password' => 'Choose a stronger password.',
        'network-request-failed' => 'Check your internet connection.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        _ => 'Authentication could not complete. Please try again.',
      });
    } on FormatException catch (error) {
      if (widget.createAccount && error.message == 'Verification email sent. Open the link, then sign in.' && mounted) {
        _notice(error.message);
        context.go(AppRoutes.signIn);
      } else {
        _notice(error.message);
      }
    }
    catch (_) { _notice('Could not complete the request. Check your connection and try again.'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _openSession(OwnerSession session) async {
    if (!mounted) return;
    _password.clear();
    _confirm.clear();
    await OwnerLocalAccountStore.activate(session);
    if (mounted) context.go(PetCareAuth.testing ? accountDestination(session) : AppRoutes.accountType, extra: session);
  }

  Future<void> _continueAccount() async {
    if (!_form.currentState!.validate()) return;
    await _run(() async => _openSession(await PetCareAuth.email(_email.text.trim(), _password.text, create: widget.createAccount)));
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) { _notice('Enter your email address first.'); return; }
    await _run(() async {
      await PetCareAuth.reset(email);
      _notice('If an account exists, a password reset email has been sent.');
    });
  }

  Future<void> _resend() async {
    if (!_form.currentState!.validate()) return;
    await _run(() async {
      await PetCareAuth.resend(_email.text.trim(), _password.text);
      _notice('Check your email for the verification link.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final create = widget.createAccount;
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
              children: [
                Row(children: [
                  if (create) ...[
                    IconButton(onPressed: _busy ? null : () => context.go(AppRoutes.signIn), icon: const Icon(Icons.arrow_back_rounded, color: _ink)),
                    const SizedBox(width: 4),
                  ],
                  Container(
                    width: 45, height: 45,
                    decoration: BoxDecoration(color: _rust, borderRadius: BorderRadius.circular(15)),
                    child: Padding(padding: const EdgeInsets.all(8), child: Image.asset('assets/images/petcare_intro/petcare_mark.png', fit: BoxFit.contain)),
                  ),
                  const SizedBox(width: 9),
                  const Text('PetCare', style: TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.7)),
                ]),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: const Color(0xFFF0DCD1), borderRadius: BorderRadius.circular(26)),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(create ? 'LET’S GET STARTED' : 'GOOD TO SEE YOU', style: const TextStyle(color: _rust, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(create ? 'Care begins here.' : 'Welcome back.', style: const TextStyle(color: _ink, fontSize: 29, height: 1.12, fontWeight: FontWeight.w800, letterSpacing: -1.4)),
                      const SizedBox(height: 8),
                      Text(create ? 'One place for everything pet care.' : 'Your pet’s world is waiting for you.', style: const TextStyle(color: _muted, fontSize: 13, height: 1.4)),
                    ])),
                    const SizedBox(width: 8),
                    Container(width: 60, height: 60, decoration: const BoxDecoration(color: _cream, shape: BoxShape.circle), child: const Icon(Icons.pets_rounded, color: _rust, size: 32)),
                  ]),
                ),
                const SizedBox(height: 22),
                Text(create ? 'Create account' : 'Sign in', style: const TextStyle(color: _ink, fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.6)),
                const SizedBox(height: 14),
                OutlinedButton(
                  key: const Key('account_google'),
                  onPressed: _busy ? null : () => _run(() async => _openSession(await PetCareAuth.google())),
                  style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF1F1F1F), minimumSize: const Size(double.infinity, 52), side: const BorderSide(color: Color(0xFF747775)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Image.asset('assets/images/petcare_setup/google_g.png', width: 20, height: 20, fit: BoxFit.contain),
                    const SizedBox(width: 10),
                    const Text('Continue with Google', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ]),
                ),
                const SizedBox(height: 16),
                const Row(children: [Expanded(child: Divider(color: _line)), Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or use email', style: TextStyle(color: _muted, fontSize: 12))), Expanded(child: Divider(color: _line))]),
                const SizedBox(height: 15),
                Form(key: _form, child: Column(children: [
                  _Field(controller: _email, label: 'Email address', fieldKey: const Key('account_email'), keyboardType: TextInputType.emailAddress, prefix: Icons.mail_outline_rounded, hint: 'you@example.com', validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v?.trim() ?? '') ? null : 'Enter a valid email address'),
                  _Field(controller: _password, label: 'Password', fieldKey: const Key('account_password'), obscure: _hidden, prefix: Icons.lock_outline_rounded, hint: create ? 'At least 8 characters' : 'Enter your password', validator: (v) => (v ?? '').length >= (create ? 8 : 1) ? null : (create ? 'Use at least 8 characters' : 'Enter your password'), suffix: IconButton(onPressed: () => setState(() => _hidden = !_hidden), tooltip: 'Show or hide password', icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _muted))),
                  if (create) _Field(controller: _confirm, label: 'Confirm password', fieldKey: const Key('account_confirm'), obscure: _hidden, prefix: Icons.lock_outline_rounded, hint: 'Repeat password', validator: (v) => v == _password.text ? null : 'Passwords do not match'),
                  if (!create) Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?', style: TextStyle(color: _rust, fontWeight: FontWeight.w600)))),
                  const SizedBox(height: 4),
                  _Action(buttonKey: const Key('account_continue'), label: _busy ? 'Please wait…' : (create ? 'Create account' : 'Sign in'), onPressed: _busy ? null : _continueAccount),
                ])),
                const SizedBox(height: 12),
                TextButton(key: const Key('account_switch'), onPressed: _busy ? null : () => context.go(create ? AppRoutes.signIn : AppRoutes.signUp), child: Text(create ? 'Already a member? Sign in' : 'New to PetCare? Create an account', style: const TextStyle(color: _rust, fontWeight: FontWeight.w700))),
                if (!create) TextButton(onPressed: _busy ? null : _resend, child: const Text('Resend verification email', style: TextStyle(color: _muted, fontSize: 12))),
                if (create) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Verify your email before choosing your account type.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _country = TextEditingController();
  final _city = TextEditingController();
  Uint8List? _profilePhoto;
  bool _pickingPhoto = false;

  Future<void> _pickProfilePhoto() async {
    if (_pickingPhoto) return;
    setState(() => _pickingPhoto = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        throw StateError('Profile photo is too large');
      }
      if (mounted) setState(() => _profilePhoto = bytes);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this photo. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _country.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = ref.watch(localeProvider).languageCode == 'ar';
    String? requiredField(String? v) => (v?.trim().isEmpty ?? true)
        ? (ar ? 'هذا الحقل مطلوب' : 'This field is required')
        : null;
    return _SetupFrame(
      title: ar ? 'لنعد ملفك الشخصي' : 'Let’s set up your profile',
      subtitle: ar
          ? 'بعض المعلومات لنخصص تجربتك.'
          : 'A few details to make your experience more personal.',
      back: () => context.go(AppRoutes.signIn),
      children: [
        Center(
          child: Column(
            children: [
              InkWell(
                onTap: _pickingPhoto ? null : _pickProfilePhoto,
                borderRadius: BorderRadius.circular(60),
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: const Color(0xFFF2DCCD),
                      backgroundImage: _profilePhoto == null
                          ? null
                          : MemoryImage(_profilePhoto!),
                      child: _profilePhoto == null
                          ? const Icon(
                              Icons.person_outline_rounded,
                              size: 44,
                              color: _rust,
                            )
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: _rust,
                        child: _pickingPhoto
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white,
                                size: 17,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _pickingPhoto ? null : _pickProfilePhoto,
                child: const Text(
                  'Add profile photo',
                  style: TextStyle(color: _rust, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Form(
          key: _form,
          child: Column(
            children: [
              _Field(
                controller: _name,
                label: ar ? 'الاسم الكامل' : 'Full name',
                fieldKey: const Key('profile_name'),
                validator: requiredField,
              ),
              _Field(
                controller: _country,
                label: ar ? 'الدولة' : 'Country',
                fieldKey: const Key('profile_country'),
                validator: requiredField,
              ),
              _Field(
                controller: _city,
                label: ar ? 'المدينة' : 'City',
                fieldKey: const Key('profile_city'),
                validator: requiredField,
              ),
              const SizedBox(height: 12),
              _Action(
                buttonKey: const Key('profile_continue'),
                label: ar ? 'متابعة' : 'Continue',
                onPressed: () async {
                  if (!_form.currentState!.validate()) return;
                  final extra = GoRouterState.of(context).extra;
                  final session = extra is OwnerSession
                      ? extra
                      : OwnerSession();
                  session.name = _name.text.trim();
                  session.country = _country.text.trim();
                  session.city = _city.text.trim();
                  session.profilePhoto = _profilePhoto ?? session.profilePhoto;
                  try {
                    await PetCareAuth.saveProfile(session);
                    await OwnerLocalAccountStore.activate(session);
                    if (context.mounted) {
                      context.go(AppRoutes.petChoice, extra: session);
                    }
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Could not save your local profile.'),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          ar
              ? 'يتم مزامنة الاسم مع حسابك. يتم حفظ الموقع والصورة محليًا حاليًا.'
              : 'Your name is synced to your account. Location and photo are currently stored on this device.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    );
  }
}

class PetChoiceScreen extends ConsumerWidget {
  const PetChoiceScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ar = ref.watch(localeProvider).languageCode == 'ar';
    return _SetupFrame(
      title: ar ? 'هل لديك حيوان أليف؟' : 'Do you have a pet?',
      subtitle: ar ? 'يمكنك إضافة حيوانك الآن أو لاحقًا.' : 'Add your companion now, or explore first. You can always add a pet later.',
      children: [
        const SizedBox(height: 28),
        const Icon(Icons.pets_rounded, color: _rust, size: 92),
        const SizedBox(height: 52),
        _Action(
          buttonKey: const Key('pet_choice_yes'),
          label: ar ? 'نعم، لدي حيوان' : 'Yes, I have a pet',
          onPressed: () => context.go(
            AppRoutes.petSetup,
            extra: GoRouterState.of(context).extra,
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton(
          key: const Key('pet_choice_no'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
            foregroundColor: _rust,
            side: const BorderSide(color: _rust),
            shape: const StadiumBorder(),
          ),
          onPressed: () async {
            final extra = GoRouterState.of(context).extra;
            final session = extra is OwnerSession ? extra : OwnerSession();
            try {
              await OwnerLocalAccountStore.activate(session);
              if (context.mounted) {
                context.go(AppRoutes.dashboard, extra: session);
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not save your local profile.'),
                  ),
                );
              }
            }
          },
          child: Text(ar ? 'ليس بعد' : 'Not yet'),
        ),
      ],
    );
  }
}

class SetupDestinationPreview extends ConsumerWidget {
  const SetupDestinationPreview({super.key, required this.petSetup});
  final bool petSetup;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ar = ref.watch(localeProvider).languageCode == 'ar';
    return _SetupFrame(
      title: petSetup
          ? (ar ? 'إعداد الحيوان' : 'Pet Setup')
          : (ar ? 'الرئيسية' : 'Home'),
      subtitle: ar ? 'وجهة مؤقتة لاختبار التنقل.' : 'Temporary destination for testing navigation. Full screen coming in the next implementation phase.',
      back: () => context.go(AppRoutes.petChoice),
      children: [
        const SizedBox(height: 36),
        Icon(
          petSetup ? Icons.pets_rounded : Icons.home_outlined,
          color: _rust,
          size: 72,
        ),
        const SizedBox(height: 40),
        _Action(
          label: ar ? 'العودة للاختيار' : 'Back to pet choice',
          onPressed: () => context.go(AppRoutes.petChoice),
        ),
      ],
    );
  }
}
