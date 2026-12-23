import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ClinicRole { manager, veterinarian }

enum ClinicReview { draft, pending, correction, approved }

extension ClinicRoleLabel on ClinicRole {
  String get label =>
      this == ClinicRole.manager ? 'Clinic Manager' : 'Veterinarian';
}

/// Device-only application preview. Approval is simulated, never authorization.
class ClinicApplication {
  ClinicApplication({
    required this.role,
    this.review = ClinicReview.draft,
    Map<String, String> fields = const {},
    Iterable<String> species = const [],
    Map<String, String> documents = const {},
    this.reason = '',
  }) : fields = Map.unmodifiable(fields),
       species = List.unmodifiable(species),
       documents = Map.unmodifiable(documents);

  final ClinicRole role;
  final ClinicReview review;
  final Map<String, String> fields;
  final List<String> species;
  final Map<String, String> documents;
  final String reason;

  static const animalTypes = [
    'Dogs',
    'Cats',
    'Birds',
    'Rabbits',
    'Reptiles',
    'Small mammals',
    'Horses',
    'Other',
  ];
  static const governorates = [
    'Cairo',
    'Giza',
    'Alexandria',
    'Dakahlia',
    'Red Sea',
    'Beheira',
    'Fayoum',
    'Gharbia',
    'Ismailia',
    'Menofia',
    'Minya',
    'Qalyubia',
    'New Valley',
    'Suez',
    'Aswan',
    'Assiut',
    'Beni Suef',
    'Port Said',
    'Damietta',
    'Sharkia',
    'South Sinai',
    'Kafr El Sheikh',
    'Matrouh',
    'Luxor',
    'Qena',
    'North Sinai',
    'Sohag',
  ];

  List<String> get requiredFields => role == ClinicRole.manager
      ? ['branchName', 'governorate', 'address', 'phone', 'name', 'email']
      : ['name', 'email', 'phone', 'registration', 'specialty'];

  Map<String, String> get requiredDocuments => role == ClinicRole.manager
      ? const {
          'license': 'Clinic operating license',
          'identity': 'Manager national ID',
          'responsibleVet': 'Responsible veterinarian credentials',
        }
      : const {
          'identity': 'National ID',
          'qualification': 'Veterinary qualification',
          'registration': 'Professional registration',
        };

  String get displayName =>
      fields[role == ClinicRole.manager ? 'branchName' : 'name'] ?? role.label;
  bool get detailsValid =>
      requiredFields.every((key) => (fields[key] ?? '').trim().isNotEmpty) &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(fields['email'] ?? '') &&
      (fields['phone'] ?? '').replaceAll(RegExp(r'\D'), '').length >= 7 &&
      (role != ClinicRole.manager ||
          (governorates.contains(fields['governorate']) &&
              species.isNotEmpty &&
              species.every(animalTypes.contains)));
  bool get canSubmit =>
      (review == ClinicReview.draft || review == ClinicReview.correction) &&
      detailsValid &&
      requiredDocuments.keys.every((key) => (documents[key] ?? '').isNotEmpty);

  ClinicApplication copyWith({
    ClinicReview? review,
    Map<String, String>? fields,
    Iterable<String>? species,
    Map<String, String>? documents,
    String? reason,
  }) => ClinicApplication(
    role: role,
    review: review ?? this.review,
    fields: fields ?? this.fields,
    species: species ?? this.species,
    documents: documents ?? this.documents,
    reason: reason ?? this.reason,
  );

  ClinicApplication submit() {
    if (!canSubmit) {
      throw StateError('Complete the required details and documents.');
    }
    return copyWith(review: ClinicReview.pending, reason: '');
  }

  ClinicApplication demoApprove() {
    if (review != ClinicReview.pending) {
      throw StateError('Only pending applications can be reviewed.');
    }
    return copyWith(review: ClinicReview.approved, reason: '');
  }

  ClinicApplication demoRequestCorrection() {
    if (review != ClinicReview.pending) {
      throw StateError('Only pending applications can be reviewed.');
    }
    final key = requiredDocuments.keys.first;
    final next = Map<String, String>.of(documents)..remove(key);
    return copyWith(
      review: ClinicReview.correction,
      documents: next,
      reason:
          'Demo reviewer: please replace ${requiredDocuments[key]} with a readable copy.',
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'role': role.name,
    'review': review.name,
    'fields': fields,
    'species': species,
    'documents': documents,
    'reason': reason,
  };

  factory ClinicApplication.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unsupported clinic application version.');
    }
    return ClinicApplication(
      role: ClinicRole.values.byName(json['role'] as String),
      review: ClinicReview.values.byName(json['review'] as String),
      fields: Map<String, String>.from(json['fields'] as Map),
      species: List<String>.from(json['species'] as List),
      documents: Map<String, String>.from(json['documents'] as Map),
      reason: json['reason'] as String? ?? '',
    );
  }
}

/// One manager application per local account; a separate vet application can coexist.
/// No credentials or documents are transmitted. Local storage is not encrypted.
class ClinicLocalStore {
  ClinicLocalStore(String accountIdentity) : _identity = accountIdentity.trim();
  final String _identity;
  final _temporary = <ClinicRole, ClinicApplication>{};
  bool get persistent => _identity.isNotEmpty;
  String get _scope => sha256.convert(utf8.encode(_identity)).toString();
  String _key(ClinicRole role) => 'petcare.clinic.v1.$_scope.${role.name}';

  Future<ClinicApplication?> load(ClinicRole role) async {
    if (!persistent) {
      return _temporary[role];
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(role));
    if (raw == null) {
      return null;
    }
    final app = ClinicApplication.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
    if (app.role != role) {
      throw const FormatException('Clinic role mismatch.');
    }
    return app;
  }

  Future<void> save(ClinicApplication app) async {
    if (!persistent) {
      _temporary[app.role] = app;
      return;
    }
    final previous = await load(app.role);
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key(app.role), jsonEncode(app.toJson()))) {
      throw StateError('Could not save application.');
    }
    // Remove superseded private copies only after the new metadata is saved.
    for (final value in previous?.documents.values ?? const <String>[]) {
      if (!app.documents.containsValue(value)) {
        await discardDocument(app.role, value);
      }
    }
  }

  Future<void> discardDocument(ClinicRole role, String value) async {
    if (!persistent || !value.contains('|')) {
      return;
    }
    final id = value.substring(0, value.indexOf('|'));
    if (!RegExp(r'^[A-Za-z]+-[0-9]+\.(pdf|jpg|jpeg|png)$').hasMatch(id)) {
      return;
    }
    try {
      final support = await getApplicationSupportDirectory();
      final file = File(
        '${support.path}/clinic-preview/$_scope/${role.name}/$id',
      );
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup must not invalidate an already saved application.
    }
  }

  Future<String> copyDocument(ClinicRole role, String key, XFile file) async {
    if (!persistent) {
      throw StateError('Use a local account before selecting files.');
    }
    if (!ClinicApplication(role: role).requiredDocuments.containsKey(key)) {
      throw ArgumentError('Unknown document type.');
    }
    final name = file.name;
    final ext = name.split('.').last.toLowerCase();
    if (!['pdf', 'jpg', 'jpeg', 'png'].contains(ext)) {
      throw const FormatException('Select a PDF, JPG or PNG file.');
    }
    final length = await file.length();
    if (length <= 0 || length > 10 * 1024 * 1024) {
      throw const FormatException('Select a non-empty file up to 10 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
      throw const FormatException('Invalid document size.');
    }
    final support = await getApplicationSupportDirectory();
    final dir = Directory(
      '${support.path}/clinic-preview/$_scope/${role.name}',
    );
    await dir.create(recursive: true);
    // Unique file names avoid overwriting a previously saved document on failure.
    final target = File(
      '${dir.path}/$key-${DateTime.now().microsecondsSinceEpoch}.$ext',
    );
    await target.writeAsBytes(bytes, flush: true);
    // The application stores the private copy identifier and display name, not the source path.
    return '${target.uri.pathSegments.last}|$name';
  }

  static String documentLabel(String value) =>
      value.contains('|') ? value.substring(value.indexOf('|') + 1) : value;
}
