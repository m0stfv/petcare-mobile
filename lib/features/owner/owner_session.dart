import 'dart:convert';
import 'dart:typed_data';

/// Local-only preview account and pet data. No credentials are stored or sent.
class OwnerSession {
  OwnerSession({
    this.id = '',
    this.email = '',
    this.requestedAccountType,
    this.phone = '',
    this.name = '',
    this.country = '',
    this.city = '',
    this.profilePhoto,
  });

  String id;
  String email;
  String? requestedAccountType;
  final List<String> requestedAccountTypes = [];
  String phone;
  String name;
  String country;
  String city;
  Uint8List? profilePhoto;
  final List<OwnerPet> pets = [];
  final List<OwnerPet> archivedPets = [];

  bool archivePet(OwnerPet pet) {
    if (!pets.remove(pet)) return false;
    archivedPets.add(pet);
    return true;
  }

  bool restorePet(OwnerPet pet) {
    if (!archivedPets.remove(pet)) return false;
    pets.add(pet);
    return true;
  }

  String get firstName => name.trim().isEmpty
      ? 'Pet lover'
      : name.trim().split(RegExp(r'\s+')).first;

  String get location =>
      [city, country].where((part) => part.trim().isNotEmpty).join(', ');

  Map<String, dynamic> toJson() => {
    'version': 1,
    'id': id,
    'email': email,
    'requestedAccountType': requestedAccountType,
    'requestedAccountTypes': List<String>.of(requestedAccountTypes),
    'phone': phone,
    'name': name,
    'country': country,
    'city': city,
    'profilePhoto': profilePhoto == null ? null : base64Encode(profilePhoto!),
    'pets': pets.map((pet) => pet.toJson()).toList(),
    'archivedPets': archivedPets.map((pet) => pet.toJson()).toList(),
  };

  factory OwnerSession.fromJson(Map<String, dynamic> json) {
    final session = OwnerSession(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      requestedAccountType: json['requestedAccountType'] as String?,
      phone: json['phone'] as String? ?? '',
      name: json['name'] as String? ?? '',
      country: json['country'] as String? ?? '',
      city: json['city'] as String? ?? '',
      profilePhoto: _decodePhoto(json['profilePhoto']),
    );
    final types = json['requestedAccountTypes'];
    if (types is List) session.requestedAccountTypes.addAll(types.whereType<String>());
    final selected = session.requestedAccountType;
    if (selected != null && !session.requestedAccountTypes.contains(selected)) {
      session.requestedAccountTypes.add(selected);
    }
    final pets = json['pets'];
    if (pets is List) {
      session.pets.addAll(
        pets.whereType<Map>().map(
          (pet) => OwnerPet.fromJson(Map<String, dynamic>.from(pet)),
        ),
      );
    }
    final archived = json['archivedPets'];
    if (archived is List) {
      session.archivedPets.addAll(
        archived.whereType<Map>().map(
          (pet) => OwnerPet.fromJson(Map<String, dynamic>.from(pet)),
        ),
      );
    }
    return session;
  }
}

class OwnerPet {
  OwnerPet({
    required this.name,
    required this.species,
    required this.breed,
    required this.age,
    required this.gender,
    required this.neutered,
    required Iterable<String> conditions,
    required this.notes,
    this.photo,
  }) : conditions = List.unmodifiable(conditions);

  String name, species, breed, age, gender, neutered, notes;
  String weight = '';
  String clinicLinkId = '';
  final List<String> conditions;
  Uint8List? photo;

  Map<String, dynamic> toJson() => {
    'name': name,
    'species': species,
    'breed': breed,
    'age': age,
    'gender': gender,
    'neutered': neutered,
    'notes': notes,
    'conditions': conditions,
    'weight': weight,
    'clinicLinkId': clinicLinkId,
    'photo': photo == null ? null : base64Encode(photo!),
  };

  factory OwnerPet.fromJson(Map<String, dynamic> json) =>
      OwnerPet(
          name: json['name'] as String? ?? '',
          species: json['species'] as String? ?? '',
          breed: json['breed'] as String? ?? '',
          age: json['age'] as String? ?? '',
          gender: json['gender'] as String? ?? 'Unknown',
          neutered: json['neutered'] as String? ?? 'Not sure',
          notes: json['notes'] as String? ?? '',
          conditions: (json['conditions'] as List? ?? const []).map(
            (value) => value.toString(),
          ),
          photo: _decodePhoto(json['photo']),
        )
        ..weight = json['weight'] as String? ?? ''
        ..clinicLinkId = json['clinicLinkId'] as String? ?? '';
}

Uint8List? _decodePhoto(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  try {
    return base64Decode(value);
  } catch (_) {
    return null;
  }
}
