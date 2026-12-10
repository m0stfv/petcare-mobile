import 'dart:typed_data';

/// Session-only preview data. No credentials or records are persisted or sent.
class OwnerSession {
  OwnerSession({this.name = '', this.country = '', this.city = ''});
  String name;
  String country;
  String city;
  final List<OwnerPet> pets = [];
  String get firstName => name.trim().isEmpty
      ? 'Pet lover'
      : name.trim().split(RegExp(r'\s+')).first;
  String get location =>
      [city, country].where((part) => part.trim().isNotEmpty).join(', ');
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
  final List<String> conditions;
  Uint8List? photo;
}
