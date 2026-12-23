import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local fictional data only. Replace this repository with authenticated APIs.
class VetDemoStore {
  VetDemoStore(this.accountId);
  final String accountId;
  String get _key => 'petcare.vet.demo.v1.$accountId';
  Future<Map<String, dynamic>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    if (value == null) return null;
    return Map<String, dynamic>.from(jsonDecode(value) as Map);
  }
  Future<void> save(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, jsonEncode(data))) {
      throw StateError('Could not save demo workspace');
    }
  }
}

class VetVisit {
  VetVisit({required this.id, required this.pet, required this.species,
    required this.owner, required this.reason, required this.time,
    required this.date, this.status = 'Scheduled', this.symptoms = '',
    this.diagnosis = '', this.treatment = '', this.medication = '',
    this.vaccination = '', this.followUp = '', this.weight = '', this.temperature = ''});
  final String id, pet, species, owner, reason, time, date;
  String status, symptoms, diagnosis, treatment, medication, vaccination, followUp, weight, temperature;
  Map<String, dynamic> toJson() => {'id':id,'pet':pet,'species':species,'owner':owner,
    'reason':reason,'time':time,'date':date,'status':status,'symptoms':symptoms,
    'diagnosis':diagnosis,'treatment':treatment,'medication':medication,'vaccination':vaccination,
    'followUp':followUp,'weight':weight,'temperature':temperature};
  factory VetVisit.fromJson(Map<String,dynamic> j) => VetVisit(id:j['id'] as String,
    pet:j['pet'] as String,species:j['species'] as String,owner:j['owner'] as String,
    reason:j['reason'] as String,time:j['time'] as String,date:j['date'] as String,
    status:j['status'] as String? ?? 'Scheduled', symptoms:j['symptoms'] as String? ?? '',
    diagnosis:j['diagnosis'] as String? ?? '', treatment:j['treatment'] as String? ?? '',
    medication:j['medication'] as String? ?? '', vaccination:j['vaccination'] as String? ?? '',
    followUp:j['followUp'] as String? ?? '',weight:j['weight'] as String? ?? '',temperature:j['temperature'] as String? ?? '');
  bool get isFinal => status == 'Completed';
  bool get hasReport => diagnosis.trim().isNotEmpty || symptoms.trim().isNotEmpty || treatment.trim().isNotEmpty || medication.trim().isNotEmpty || vaccination.trim().isNotEmpty;
}
String vetDate(DateTime date) => '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}';
List<VetVisit> vetDemoVisits(DateTime now) => [
  VetVisit(id:'v1',pet:'Luna',species:'Cat',owner:'Mona Adel',reason:'Routine check-up',time:'09:30 AM',date:vetDate(now)),
  VetVisit(id:'v2',pet:'Max',species:'Dog',owner:'Omar Hassan',reason:'Vaccination review',time:'11:00 AM',date:vetDate(now)),
  VetVisit(id:'v3',pet:'Milo',species:'Cat',owner:'Sara Ali',reason:'Follow-up',time:'01:30 PM',date:vetDate(now),status:'In progress'),
  VetVisit(id:'v4',pet:'Max',species:'Dog',owner:'Omar Hassan',reason:'Follow-up appointment',time:'10:00 AM',date:vetDate(now.add(const Duration(days:1)))),
];
