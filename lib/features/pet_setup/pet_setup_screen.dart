import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/router/app_routes.dart';
import '../owner/owner_session.dart';
import '../owner/owner_local_account_store.dart';

const _rust = Color(0xFFBE462D);
const _cream = Color(0xFFFAF8F5);
const _ink = Color(0xFF351D15);
const _muted = Color(0xFF78655D);
const _line = Color(0xFFE4D9D2);
const _selected = Color(0xFFF8E7DD);
const _species = <String, String>{
  'Dog': 'dog',
  'Cat': 'cat',
  'Rabbit': 'rabbit',
  'Bird': 'bird',
  'Horse': 'horse',
  'Reptile': 'reptile',
};
const _dogBreeds = <String, String>{
  'Labrador Retriever': 'labrador',
  'German Shepherd': 'german_shepherd',
  'Golden Retriever': 'golden_retriever',
  'Poodle': 'poodle',
  'Bulldog': 'bulldog',
  'Beagle': 'beagle',
};
const _otherBreeds = <String, List<String>>{
  'Cat': ['Persian', 'Siamese', 'British Shorthair', 'Maine Coon', 'Ragdoll'],
  'Rabbit': ['Holland Lop', 'Mini Rex', 'Netherland Dwarf'],
  'Bird': ['Budgerigar', 'Cockatiel', 'Canary', 'Parrot'],
  'Horse': ['Arabian', 'Thoroughbred', 'Quarter Horse'],
  'Reptile': ['Tortoise', 'Bearded Dragon', 'Gecko', 'Snake'],
};
const _conditions = <String>[
  'Diabetes',
  'Heart disease',
  'Arthritis',
  'Allergies',
  'Skin issues',
  'Digestive issues',
  'Other',
  'None',
];

/// Local UI preview. No account or pet data is sent to a server or persisted.
class PetSetupScreen extends StatefulWidget {
  const PetSetupScreen({super.key});
  @override
  State<PetSetupScreen> createState() => _PetSetupScreenState();
}

class _PetSetupScreenState extends State<PetSetupScreen> {
  final _name = TextEditingController();
  final _search = TextEditingController();
  final _customType = TextEditingController();
  final _customBreed = TextEditingController();
  final _notes = TextEditingController();
  final _scroll = ScrollController();
  String? _type, _breed, _gender, _neutered;
  int _step = 0, _years = 0, _months = 0;
  bool _useBirth = false, _ageEntered = false, _ageUnknown = false;
  bool _picking = false, _editing = false;
  DateTime? _birth;
  Uint8List? _photo;
  final _health = <String>{};

  String get _pet => _name.text.trim().isEmpty ? 'your pet' : _name.text.trim();
  String get _typeLabel =>
      _type == 'Other' ? _customType.text.trim() : (_type ?? '');
  String get _breedLabel =>
      _breed == 'Other' ? _customBreed.text.trim() : (_breed ?? '');
  String get _ageLabel => _ageUnknown
      ? 'Unknown'
      : _useBirth && _birth != null
      ? MaterialLocalizations.of(context).formatMediumDate(_birth!)
      : '$_years years, $_months months';

  @override
  void dispose() {
    _name.dispose();
    _search.dispose();
    _customType.dispose();
    _customBreed.dispose();
    _notes.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _jump(int step, {bool editing = false}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _editing = editing;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  bool get _valid => switch (_step) {
    0 => _name.text.trim().isNotEmpty,
    1 =>
      _type != null && (_type != 'Other' || _customType.text.trim().isNotEmpty),
    2 =>
      _breed != null &&
          (_breed != 'Other' || _customBreed.text.trim().isNotEmpty),
    3 => _ageUnknown || (_useBirth ? _birth != null : _ageEntered),
    4 => _gender != null,
    8 =>
      _name.text.trim().isNotEmpty &&
          _typeLabel.isNotEmpty &&
          _breedLabel.isNotEmpty &&
          _gender != null &&
          (_ageUnknown || (_useBirth ? _birth != null : _ageEntered)),
    _ => !_picking,
  };
  Future<void> _next() async {
    if (!_valid) return;
    if (_step == 9) {
      final data = GoRouterState.of(context).extra;
      final ownerSession = data is OwnerSession ? data : OwnerSession();
      ownerSession.pets.add(
        OwnerPet(
          name: _name.text.trim(),
          species: _typeLabel,
          breed: _breedLabel,
          age: _ageLabel,
          gender: _gender ?? 'Unknown',
          neutered: _neutered ?? 'Not sure',
          conditions: _health,
          notes: _notes.text.trim(),
          photo: _photo,
        ),
      );
      try {
        await OwnerLocalAccountStore.activate(ownerSession);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Pet added for this session, but local saving failed.',
              ),
            ),
          );
        }
      }
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.dashboard, extra: ownerSession);
      }
      return;
    }
    if (_editing) {
      if (_step == 1 && _breed == null) {
        _jump(2, editing: true);
        return;
      }
      _jump(8);
      return;
    }
    _jump(_step + 1);
  }

  void _back() {
    if (_editing) {
      _jump(8);
      return;
    }
    if (_step == 0) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.petChoice, extra: GoRouterState.of(context).extra);
      }
      return;
    }
    _jump(_step - 1);
  }

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (file == null) return;
      final data = await file.readAsBytes();
      if (data.length > 10 * 1024 * 1024) {
        throw StateError('Photo too large');
      }
      if (mounted) setState(() => _photo = data);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this photo. Try again or skip.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final result = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(now.year - 1, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (result != null && mounted) setState(() => _birth = result);
  }

  void _changeType(String value) {
    setState(() {
      if (_type != value) {
        _breed = null;
        _search.clear();
        _customBreed.clear();
      }
      _type = value;
    });
  }

  Widget _image(String? id, {double? height, double? width}) => id == null
      ? SizedBox(
          height: height,
          width: width,
          child: const Center(child: Icon(Icons.pets_rounded, color: _muted)),
        )
      : Image.asset(
          'assets/images/petcare_setup/$id.jpg',
          height: height,
          width: width,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => SizedBox(
            height: height,
            width: width,
            child: const Icon(Icons.pets_rounded, color: _muted),
          ),
        );
  InputDecoration _decoration(String hint, {IconData? icon}) => InputDecoration(
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, color: _muted),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _line),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _rust, width: 1.5),
    ),
  );
  Widget _field(
    TextEditingController c,
    String hint,
    String key, {
    IconData? icon,
    int maxLength = 80,
  }) => TextField(
    key: Key(key),
    controller: c,
    maxLength: maxLength,
    textCapitalization: TextCapitalization.sentences,
    decoration: _decoration(hint, icon: icon).copyWith(counterText: ''),
    onChanged: (_) => setState(() {}),
  );
  Widget _option(
    String label,
    bool chosen,
    VoidCallback onTap, {
    String? image,
    IconData? icon,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      selected: chosen,
      button: true,
      child: Material(
        color: chosen ? _selected : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: chosen ? _rust : _line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                if (image != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: _image(image, height: 48, width: 60),
                  ),
                  const SizedBox(width: 12),
                ],
                if (icon != null) ...[
                  Icon(icon, color: _rust),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  chosen ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: chosen ? _rust : _muted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  Widget _tile(String label, String id) {
    final chosen = _type == label;
    return Semantics(
      selected: chosen,
      button: true,
      child: Material(
        color: chosen ? _selected : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: chosen ? _rust : _line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _changeType(label),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _image(id),
                    if (chosen)
                      const Positioned(
                        top: 6,
                        right: 6,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: _rust,
                          child: Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(9),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _counter(String label, int value, int max, ValueChanged<int> change) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  onPressed: value > 0 ? () => change(value - 1) : null,
                  icon: const Icon(Icons.remove),
                  tooltip: 'Decrease $label',
                ),
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 38,
                    color: _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: value < max ? () => change(value + 1) : null,
                  icon: const Icon(Icons.add),
                  tooltip: 'Increase $label',
                ),
              ],
            ),
            Text(label, style: const TextStyle(color: _muted)),
          ],
        ),
      );
  Widget _genderTile(String label, IconData icon) => Expanded(
    child: Semantics(
      selected: _gender == label,
      button: true,
      child: Material(
        color: _gender == label ? _selected : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: _gender == label ? _rust : _line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _gender = label),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                Icon(icon, color: _rust, size: 54),
                const SizedBox(height: 14),
                Text(
                  label,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 9),
                Icon(
                  _gender == label
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: _gender == label ? _rust : _muted,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  void _toggleHealth(String value) => setState(() {
    if (_health.contains(value)) {
      _health.remove(value);
    } else if (value == 'None') {
      _health.clear();
      _health.add(value);
      _notes.clear();
    } else {
      _health.remove('None');
      _health.add(value);
    }
  });
  Widget _reviewRow(String label, String value, int target) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    title: Text(
      label,
      style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(value.isEmpty ? 'Not provided' : value),
    trailing: IconButton(
      tooltip: 'Edit $label',
      onPressed: () => _jump(target, editing: true),
      icon: const Icon(Icons.edit_outlined, size: 20, color: _rust),
    ),
  );
  String get _title => switch (_step) {
    0 => 'What’s your pet’s name?',
    1 => 'What kind of pet is $_pet?',
    2 => 'Select $_pet’s breed',
    3 => 'How old is $_pet?',
    4 => 'What is $_pet’s gender?',
    5 => 'Is $_pet neutered or spayed?',
    6 => 'Does $_pet have any health conditions or allergies?',
    7 => 'Add a photo of $_pet',
    8 => 'Review $_pet’s profile',
    _ => '$_pet’s profile is ready!',
  };
  String get _subtitle => switch (_step) {
    0 => 'Enter the name you call your pet.',
    1 => 'Choose your pet’s species.',
    2 => 'Search for the breed that best matches your pet.',
    3 => 'Choose an age or date of birth.',
    4 => 'Select your pet’s gender.',
    5 => 'Optional. This helps personalize care recommendations.',
    6 => 'Optional. Select all that apply.',
    7 => 'Optional. Choose a clear, recent photo.',
    8 => 'Make sure everything is correct before finishing.',
    _ => 'Preview complete. Your details have not been saved to an account.',
  };
  List<Widget> _body() {
    switch (_step) {
      case 0:
        return [_field(_name, 'Pet name', 'pet_name', maxLength: 40)];
      case 1:
        return [
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            children: _species.entries
                .map((e) => _tile(e.key, e.value))
                .toList(),
          ),
          const SizedBox(height: 12),
          _option('Other', _type == 'Other', () => _changeType('Other')),
          if (_type == 'Other')
            _field(_customType, 'Enter animal type', 'pet_custom_type'),
        ];
      case 2:
        final breeds = _type == 'Dog'
            ? _dogBreeds.keys.toList()
            : (_otherBreeds[_type] ?? const <String>[]);
        final query = _search.text.trim().toLowerCase();
        return [
          _field(
            _search,
            'Search breeds...',
            'pet_breed_search',
            icon: Icons.search,
          ),
          const SizedBox(height: 16),
          for (final breed in breeds.where(
            (b) => b.toLowerCase().contains(query),
          ))
            _option(
              breed,
              _breed == breed,
              () => setState(() => _breed = breed),
              image: _type == 'Dog' ? _dogBreeds[breed] : null,
            ),
          _option(
            'Mixed breed',
            _breed == 'Mixed breed',
            () => setState(() => _breed = 'Mixed breed'),
          ),
          _option(
            'Not sure',
            _breed == 'Not sure',
            () => setState(() => _breed = 'Not sure'),
          ),
          _option(
            'Other',
            _breed == 'Other',
            () => setState(() => _breed = 'Other'),
          ),
          if (_breed == 'Other')
            _field(_customBreed, 'Enter breed or variety', 'pet_custom_breed'),
        ];
      case 3:
        return [
          Row(
            children: [
              Expanded(
                child: _option(
                  'Age',
                  !_useBirth && !_ageUnknown,
                  () => setState(() {
                    _useBirth = false;
                    _ageUnknown = false;
                    _ageEntered = true;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _option(
                  'Date of birth',
                  _useBirth && !_ageUnknown,
                  () => setState(() {
                    _useBirth = true;
                    _ageUnknown = false;
                  }),
                ),
              ),
            ],
          ),
          if (!_ageUnknown && !_useBirth) ...[
            _counter(
              'Years',
              _years,
              150,
              (n) => setState(() {
                _years = n;
                _ageEntered = true;
              }),
            ),
            _counter(
              'Months',
              _months,
              11,
              (n) => setState(() {
                _months = n;
                _ageEntered = true;
              }),
            ),
          ],
          if (!_ageUnknown && _useBirth)
            _option(
              _birth == null
                  ? 'Select date'
                  : MaterialLocalizations.of(context).formatMediumDate(_birth!),
              _birth != null,
              _chooseDate,
              icon: Icons.calendar_today,
            ),
          _option(
            'I’m not sure',
            _ageUnknown,
            () => setState(() => _ageUnknown = true),
          ),
        ];
      case 4:
        return [
          Row(
            children: [
              _genderTile('Male', Icons.male),
              const SizedBox(width: 12),
              _genderTile('Female', Icons.female),
            ],
          ),
        ];
      case 5:
        return [
          for (final v in ['Yes', 'No', 'Not sure', 'Not applicable'])
            _option(v, _neutered == v, () => setState(() => _neutered = v)),
        ];
      case 6:
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in _conditions)
                FilterChip(
                  label: Text(v),
                  selected: _health.contains(v),
                  onSelected: (_) => _toggleHealth(v),
                  selectedColor: _selected,
                  checkmarkColor: _rust,
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (!_health.contains('None'))
            _field(
              _notes,
              'Additional details (optional)',
              'pet_health_notes',
              maxLength: 300,
            ),
        ];
      case 7:
        return [
          Container(
            height: 250,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _line),
            ),
            clipBehavior: Clip.antiAlias,
            child: _photo == null
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          size: 52,
                          color: _rust,
                        ),
                        SizedBox(height: 12),
                        Text('No photo added'),
                      ],
                    ),
                  )
                : Image.memory(_photo!, fit: BoxFit.cover),
          ),
          const SizedBox(height: 14),
          _option(
            'Take a photo',
            false,
            () => _pick(ImageSource.camera),
            icon: Icons.camera_alt_outlined,
          ),
          _option(
            'Choose from gallery',
            false,
            () => _pick(ImageSource.gallery),
            icon: Icons.photo_library_outlined,
          ),
          if (_photo != null)
            TextButton(
              onPressed: () => setState(() => _photo = null),
              child: const Text('Remove photo'),
            ),
        ];
      case 8:
        return [
          if (_photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(_photo!, height: 140, fit: BoxFit.cover),
            ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _line),
            ),
            child: Column(
              children: [
                _reviewRow('Name', _pet, 0),
                _reviewRow('Species', _typeLabel, 1),
                _reviewRow('Breed', _breedLabel, 2),
                _reviewRow('Age / birth date', _ageLabel, 3),
                _reviewRow('Gender', _gender ?? '', 4),
                _reviewRow('Neutered / spayed', _neutered ?? '', 5),
                _reviewRow(
                  'Health & allergies',
                  [
                    ..._health,
                    if (_notes.text.trim().isNotEmpty) _notes.text.trim(),
                  ].join(', '),
                  6,
                ),
                _reviewRow('Photo', _photo == null ? 'Not added' : 'Added', 7),
              ],
            ),
          ),
        ];
      default:
        return [
          const Center(
            child: CircleAvatar(
              radius: 42,
              backgroundColor: _rust,
              child: Icon(Icons.check_rounded, color: Colors.white, size: 48),
            ),
          ),
          const SizedBox(height: 24),
          if (_photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.memory(_photo!, height: 240, fit: BoxFit.cover),
            ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && _step < 9) _back();
    },
    child: Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                if (_step < 9)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 24, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _back,
                          tooltip: 'Back',
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            children: List.generate(
                              9,
                              (i) => Expanded(
                                child: Container(
                                  height: 5,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i <= _step ? _rust : _line,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_step + 1}/9',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(24, 25, 24, 24),
                    children: [
                      Text(
                        _title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 31,
                          fontWeight: FontWeight.w800,
                          height: 1.12,
                          letterSpacing: -.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _subtitle,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 15,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 25),
                      ..._body(),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        key: const Key('pet_setup_next'),
                        onPressed: _valid ? _next : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: _rust,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _editing
                              ? 'Done'
                              : _step == 8
                              ? 'Finish preview'
                              : _step == 9
                              ? 'Go to Home'
                              : 'Next',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_step >= 5 && _step <= 7 && !_editing)
                        TextButton(
                          onPressed: _picking ? null : () => _jump(_step + 1),
                          child: const Text('Skip for now'),
                        ),
                    ],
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
