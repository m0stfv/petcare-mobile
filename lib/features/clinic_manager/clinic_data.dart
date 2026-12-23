import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'clinic_application.dart';

typedef ClinicRow = Map<String, String>;

/// Offline prototype. This is not an authorization or medical data service.
/// Each mutation is applied to a copy, then persisted before publishing it.
class ClinicData {
  ClinicData({Map<String, dynamic>? json})
    : branches = json == null ? {} : _decode(json);
  final Map<String, ClinicBranch> branches;
  static const storageKey = 'petcare.clinic.operations.v1';
  static int _sequence = 0;
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_sequence++}';
  static String emailKey(String value) => value.trim().toLowerCase();
  static bool validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
  static const terminal = ['Completed', 'Cancelled', 'Rejected', 'No show'];
  static const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static String day(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  static String clock(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  static DateTime date(String value) {
    final result = DateTime.tryParse(value);
    if (result == null || day(result) != value) {
      throw const FormatException('Enter a valid date (YYYY-MM-DD).');
    }
    return result;
  }

  static int minutes(String value) {
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(value)) {
      throw const FormatException('Enter a valid time (HH:MM, 24-hour).');
    }
    final parts = value.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static int number(
    String? value,
    String label, {
    int min = 0,
    int max = 1000000,
  }) {
    final n = int.tryParse(value ?? '');
    if (n == null || n < min || n > max) {
      throw FormatException('$label must be a whole number from $min to $max.');
    }
    return n;
  }

  static int amount(ClinicRow row, String key) =>
      int.tryParse(row[key] ?? '') ?? 0;
  static String requiredText(ClinicRow row, String key, String label) {
    final value = (row[key] ?? '').trim();
    if (value.isEmpty) throw FormatException('Enter $label.');
    return value;
  }

  static Map<String, ClinicBranch> _decode(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unknown clinic storage version.');
    }
    return (json['branches'] as Map).map(
      (key, value) => MapEntry(
        key as String,
        ClinicBranch.fromJson(Map<String, dynamic>.from(value as Map)),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'branches': branches.map((key, value) => MapEntry(key, value.toJson())),
  };
  ClinicData copy() => ClinicData(
    json: Map<String, dynamic>.from(jsonDecode(jsonEncode(toJson())) as Map),
  );
  static Future<ClinicData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    return raw == null
        ? ClinicData()
        : ClinicData(json: Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(storageKey, jsonEncode(toJson()))) {
      throw StateError('Could not save clinic data.');
    }
  }

  ClinicBranch ensureBranch(String id, ClinicApplication app) {
    if (id.isEmpty ||
        app.role != ClinicRole.manager ||
        app.review != ClinicReview.approved) {
      throw StateError('An approved local manager account is required.');
    }
    return branches.putIfAbsent(
      id,
      () => ClinicBranch(
        profile: {
          ...app.fields,
          'species': app.species.join(', '),
          'days': weekdays.join(','),
          'open': '09:00',
          'close': '21:00',
          'description': '',
          'commission': '0',
        },
      ),
    );
  }

  void validateSlot(
    String branchId,
    ClinicRow booking, {
    String? ignoreId,
    bool allowPast = false,
  }) {
    final branch = branches[branchId]!;
    final doctor = branch.find(
      'team',
      requiredText(booking, 'doctorId', 'veterinarian'),
    );
    if (doctor['status'] != 'Active') {
      throw StateError('Select an active veterinarian.');
    }
    final dayValue = date(booking['date']!);
    final start = minutes(booking['time']!);
    final duration = number(booking['duration'], 'Duration', min: 5, max: 480);
    final end = start + duration;
    final weekday = weekdays[dayValue.weekday - 1];
    final startsAt = dayValue.add(Duration(minutes: start));
    if (!allowPast &&
        startsAt.isBefore(
          DateTime.now().subtract(
            Duration(minutes: booking['source'] == 'Walk-in' ? 15 : 1),
          ),
        )) {
      throw StateError('Choose a future appointment time.');
    }
    for (final hours in [branch.profile, doctor]) {
      if (!(hours['days'] ?? '').split(',').contains(weekday) ||
          start < minutes(hours['open']!) ||
          end > minutes(hours['close']!)) {
        throw StateError('This appointment is outside working hours.');
      }
    }
    for (final entry in branches.entries) {
      final other = entry.value;
      for (final item in other.rows('bookings')) {
        if (entry.key == branchId && item['id'] == ignoreId) continue;
        if (terminal.contains(item['status']) ||
            item['date'] != booking['date']) {
          continue;
        }
        final assigned = other.find('team', item['doctorId']!);
        final sameDoctor =
            emailKey(assigned['email']!) == emailKey(doctor['email']!);
        final samePatient =
            entry.key == branchId && item['patientId'] == booking['patientId'];
        if (!sameDoctor && !samePatient) continue;
        final otherStart = minutes(item['time']!);
        if (start < otherStart + amount(item, 'duration') && end > otherStart) {
          throw StateError(
            'This doctor or patient already has an overlapping appointment.',
          );
        }
      }
    }
    for (final entry in branches.entries) {
      for (final leave in entry.value.rows('leave')) {
        if (leave['status'] == 'Approved' &&
            emailKey(leave['email']!) == emailKey(doctor['email']!) &&
            booking['date']!.compareTo(leave['from']!) >= 0 &&
            booking['date']!.compareTo(leave['to']!) <= 0) {
          throw StateError('The veterinarian is on approved leave.');
        }
      }
    }
  }

  /// Local availability uses the same validation as final booking creation.
  List<String> availableSlots(
    String branchId, {
    required String doctorId,
    required String serviceId,
    required String dateValue,
    String patientId = '',
    String? ignoreId,
  }) {
    final branch = branches[branchId];
    if (branch == null ||
        doctorId.isEmpty ||
        serviceId.isEmpty ||
        dateValue.isEmpty) {
      return [];
    }
    final service = branch
        .rows('services')
        .where((r) => r['id'] == serviceId && r['status'] == 'Active')
        .firstOrNull;
    if (service == null) return [];
    final result = <String>[];
    for (var start = 0; start < 24 * 60; start += 15) {
      final time =
          '${(start ~/ 60).toString().padLeft(2, '0')}:${(start % 60).toString().padLeft(2, '0')}';
      try {
        validateSlot(branchId, {
          'doctorId': doctorId,
          'patientId': patientId,
          'date': dateValue,
          'time': time,
          'duration': service['duration']!,
        }, ignoreId: ignoreId);
        result.add(time);
      } on StateError {
        /* Unavailable slot. */
      } on FormatException {
        /* Invalid date or schedule. */
      }
    }
    return result;
  }

  ClinicRow createBooking(String branchId, ClinicRow values) {
    final branch = branches[branchId]!;
    final patient = branch.find(
      'patients',
      requiredText(values, 'patientId', 'patient'),
    );
    final service = branch.find(
      'services',
      requiredText(values, 'serviceId', 'service'),
    );
    if (service['status'] != 'Active') {
      throw StateError('Select an active service.');
    }
    final doctor = branch.find(
      'team',
      requiredText(values, 'doctorId', 'veterinarian'),
    );
    final override = branch
        .rows('prices')
        .where(
          (r) =>
              r['doctorId'] == doctor['id'] && r['serviceId'] == service['id'],
        )
        .firstOrNull;
    final row = <String, String>{
      ...values,
      'patientId': patient['id']!,
      'serviceName': service['name']!,
      'duration': service['duration']!,
      'fee': override?['price'] ?? service['price']!,
      'status': 'Pending',
      'paid': '0',
      'commission': branch.profile['commission'] ?? '0',
    };
    validateSlot(branchId, row);
    final saved = branch.add('bookings', row);
    branch.log('Booking created: ${patient['name']}');
    return saved;
  }

  void reschedule(String branchId, String id, ClinicRow values) {
    final branch = branches[branchId]!;
    final booking = branch.find('bookings', id);
    if (!['Pending', 'Confirmed'].contains(booking['status'])) {
      throw StateError('Only upcoming bookings can be rescheduled.');
    }
    final next = {...booking, ...values};
    validateSlot(branchId, next, ignoreId: id);
    booking.addAll(values);
    booking['status'] = 'Pending';
    branch.log('Booking rescheduled; confirmation required');
  }

  void transition(
    String branchId,
    String id,
    String next, {
    required bool manager,
    required String doctorId,
    String reason = '',
  }) {
    final branch = branches[branchId]!;
    final booking = branch.find('bookings', id);
    if (!manager && booking['doctorId'] != doctorId) {
      throw StateError('This appointment is not assigned to you.');
    }
    final allowed = switch (booking['status']) {
      'Pending' => ['Confirmed', 'Rejected', 'Cancelled'],
      'Confirmed' => ['Checked in', 'Cancelled', 'No show'],
      'Checked in' => ['In consultation', 'Cancelled'],
      'Ready for billing' => ['Completed'],
      _ => <String>[],
    };
    if (!allowed.contains(next)) {
      throw StateError('This status change is not allowed.');
    }
    if ((next == 'In consultation' && manager) ||
        (next == 'Completed' && !manager)) {
      throw StateError('Switch to the appropriate role.');
    }
    if (next == 'Confirmed') validateSlot(branchId, booking, ignoreId: id);
    if (next == 'Checked in' && booking['date'] != day(DateTime.now())) {
      throw StateError('Check-in is available on the appointment date.');
    }
    if (next == 'No show' &&
        date(booking['date']!)
            .add(
              Duration(
                minutes:
                    minutes(booking['time']!) + amount(booking, 'duration'),
              ),
            )
            .isAfter(DateTime.now())) {
      throw StateError('The appointment has not ended yet.');
    }
    if (['Cancelled', 'Rejected', 'No show'].contains(next) &&
        reason.trim().isEmpty) {
      throw StateError('Enter a reason.');
    }
    if (next == 'In consultation') {
      final assigned = branch.find('team', doctorId);
      if (assigned['status'] != 'Active') {
        throw StateError('Active membership is required.');
      }
      for (final other in branches.values) {
        for (final visit
            in other
                .rows('bookings')
                .where((r) => r['status'] == 'In consultation')) {
          if (emailKey(other.find('team', visit['doctorId']!)['email']!) ==
              emailKey(assigned['email']!)) {
            throw StateError('Finish your current consultation first.');
          }
        }
      }
    }
    booking['status'] = next;
    booking['statusAt:$next'] = DateTime.now().toIso8601String();
    if (reason.isNotEmpty) booking['reason'] = reason;
    branch.log('Booking $id: $next');
  }

  void report(
    String branchId,
    String id,
    String doctorId,
    ClinicRow values, {
    required bool finish,
  }) {
    final branch = branches[branchId]!;
    final booking = branch.find('bookings', id);
    if (booking['doctorId'] != doctorId ||
        booking['status'] != 'In consultation' ||
        branch.find('team', doctorId)['status'] != 'Active') {
      throw StateError(
        'Only the assigned active veterinarian can edit this consultation.',
      );
    }
    final weight = values['weight'] ?? '';
    if (weight.isNotEmpty) {
      final w = double.tryParse(weight);
      if (w == null || !w.isFinite || w <= 0 || w > 2000) {
        throw const FormatException('Enter a valid weight in kg.');
      }
    }
    final temperature = values['temperature'] ?? '';
    if (temperature.isNotEmpty) {
      final t = double.tryParse(temperature);
      if (t == null || !t.isFinite || t < 10 || t > 50) {
        throw const FormatException('Enter a valid temperature in Celsius.');
      }
    }
    final follow = values['followup'] ?? '';
    if (follow.isNotEmpty && date(follow).isBefore(date(booking['date']!))) {
      throw const FormatException('Follow-up cannot precede the visit.');
    }
    final stockId = values['stockId'] ?? '';
    final used = number(values['used'] ?? '0', 'Used units');
    ClinicRow? stock;
    if (used > 0) {
      if (stockId.isEmpty) throw StateError('Choose the inventory batch used.');
      stock = branch.find('inventory', stockId);
      if (finish &&
          (amount(stock, 'quantity') < used || branch.expired(stock))) {
        throw StateError('Not enough usable stock in this batch.');
      }
    }
    if (finish) {
      requiredText(values, 'findings', 'clinical findings');
      requiredText(values, 'diagnosis', 'assessment or diagnosis');
      requiredText(values, 'instructions', 'home instructions');
    }
    final reports = branch.rows('reports');
    final existing = reports.where((r) => r['bookingId'] == id).firstOrNull;
    final row = {
      ...values,
      'bookingId': id,
      'doctorId': doctorId,
      'patientId': booking['patientId']!,
      'status': finish ? 'Final' : 'Draft',
      'updated': DateTime.now().toIso8601String(),
    };
    if (existing == null) {
      branch.add('reports', row);
    } else {
      existing.addAll(row);
    }
    if (finish) {
      if (stock != null && used > 0) {
        stock['quantity'] = '${amount(stock, 'quantity') - used}';
        booking['fee'] =
            '${amount(booking, 'fee') + used * amount(stock, 'price')}';
      }
      booking['status'] = 'Ready for billing';
      branch.log('Visit report finalized');
    } else {
      branch.log('Visit report draft saved');
    }
  }

  void payment(String branchId, String id, int paid, String method) {
    final branch = branches[branchId]!;
    final booking = branch.find('bookings', id);
    if (!['Ready for billing', 'Completed'].contains(booking['status'])) {
      throw StateError('Finalize the medical report before billing.');
    }
    if (paid <= 0 || paid > amount(booking, 'fee') - amount(booking, 'paid')) {
      throw StateError('Payment must not exceed the outstanding amount.');
    }
    if (!['Cash', 'Card at clinic'].contains(method)) {
      throw StateError('Select a payment method.');
    }
    booking['paid'] = '${amount(booking, 'paid') + paid}';
    branch.add('payments', {
      'bookingId': id,
      'amount': '$paid',
      'method': method,
      'date': day(DateTime.now()),
    });
    branch.log('Payment recorded: EGP $paid');
  }
}

class ClinicBranch {
  ClinicBranch({required this.profile, Map<String, List<ClinicRow>>? tables})
    : tables = tables ?? {};
  final ClinicRow profile;
  final Map<String, List<ClinicRow>> tables;
  factory ClinicBranch.fromJson(Map<String, dynamic> json) => ClinicBranch(
    profile: Map<String, String>.from(json['profile'] as Map),
    tables: (json['tables'] as Map).map(
      (key, value) => MapEntry(
        key as String,
        (value as List).map((r) => Map<String, String>.from(r as Map)).toList(),
      ),
    ),
  );
  Map<String, dynamic> toJson() => {'profile': profile, 'tables': tables};
  List<ClinicRow> rows(String table) => tables.putIfAbsent(table, () => []);
  ClinicRow find(String table, String id) => rows(table).firstWhere(
    (r) => r['id'] == id,
    orElse: () => throw StateError('Record no longer exists.'),
  );
  ClinicRow add(String table, ClinicRow values) {
    final row = {...values, 'id': ClinicData.newId()};
    rows(table).add(row);
    return row;
  }

  void log(String message) => add('activity', {
    'message': message,
    'date': DateTime.now().toIso8601String(),
  });
  static void validateHours(ClinicRow values) {
    final days = (values['days'] ?? '').split(',');
    if (days.isEmpty || !days.every(ClinicData.weekdays.contains)) {
      throw const FormatException('Use working days such as Mon,Tue,Wed.');
    }
    if (ClinicData.minutes(values['open'] ?? '') >=
        ClinicData.minutes(values['close'] ?? '')) {
      throw const FormatException('Closing time must be after opening time.');
    }
  }

  void saveService(ClinicRow values, {String? id}) {
    final name = ClinicData.requiredText(values, 'name', 'service name');
    ClinicData.number(values['price'], 'Price');
    ClinicData.number(values['duration'], 'Duration', min: 5, max: 480);
    if (rows('services').any(
      (r) => r['id'] != id && r['name']!.toLowerCase() == name.toLowerCase(),
    )) {
      throw StateError('A service with this name already exists.');
    }
    if (id == null) {
      add('services', {...values, 'status': 'Active'});
    } else {
      find('services', id).addAll(values);
    }
    log('Service saved: $name');
  }

  void setDoctorPrice(String doctorId, String serviceId, String price) {
    find('team', doctorId);
    find('services', serviceId);
    final old = rows('prices')
        .where((r) => r['doctorId'] == doctorId && r['serviceId'] == serviceId)
        .firstOrNull;
    if (price.isEmpty) {
      if (old != null) rows('prices').remove(old);
    } else {
      ClinicData.number(price, 'Price');
      if (old == null) {
        add('prices', {
          'doctorId': doctorId,
          'serviceId': serviceId,
          'price': price,
        });
      } else {
        old['price'] = price;
      }
    }
    log('Doctor-specific price updated');
  }

  void savePatient(ClinicRow values, {String? id}) {
    final name = ClinicData.requiredText(values, 'name', 'pet name');
    ClinicData.requiredText(values, 'owner', 'owner name');
    final phone = ClinicData.requiredText(
      values,
      'phone',
      'phone number',
    ).replaceAll(RegExp(r'\D'), '');
    if (phone.length < 7 || phone.length > 15) {
      throw const FormatException('Enter a valid phone number.');
    }
    final species = ClinicData.requiredText(values, 'species', 'species');
    if (!(profile['species'] ?? '').split(', ').contains(species)) {
      throw StateError('This species is not accepted at this branch.');
    }
    if (rows('patients').any(
      (r) =>
          r['id'] != id &&
          r['name']!.toLowerCase() == name.toLowerCase() &&
          r['phone'] == phone &&
          r['species'] == species,
    )) {
      throw StateError('A matching patient already exists.');
    }
    if (id == null) {
      add('patients', {...values, 'phone': phone});
    } else {
      find('patients', id).addAll({...values, 'phone': phone});
    }
    log('Patient saved: $name');
  }

  void invite(ClinicRow values, {bool request = false}) {
    final email = ClinicData.emailKey(
      ClinicData.requiredText(values, 'email', 'email'),
    );
    ClinicData.requiredText(values, 'name', 'doctor name');
    if (!ClinicData.validEmail(email)) {
      throw const FormatException('Enter a valid email.');
    }
    if (rows('team')
        .any((r) => r['email'] == email && r['status'] != 'Ended')) {
      throw StateError(
        'This doctor already has a membership or pending request.',
      );
    }
    add('team', {
      ...values,
      'email': email,
      'status': request ? 'Requested' : 'Invited',
      'days': profile['days']!,
      'open': profile['open']!,
      'close': profile['close']!,
    });
    log(request ? 'Doctor join request' : 'Doctor invitation created');
  }

  void membership(
    String id,
    String next, {
    required bool manager,
    required String email,
  }) {
    final row = find('team', id);
    final current = row['status'];
    final own = row['email'] == ClinicData.emailKey(email);
    final allowed = manager
        ? (current == 'Requested' && ['Active', 'Ended'].contains(next) ||
              ['Active', 'Invited'].contains(current) && next == 'Ended')
        : own &&
              (current == 'Invited' && ['Active', 'Ended'].contains(next) ||
                  current == 'Requested' && next == 'Ended' ||
                  current == 'Active' && next == 'Ended');
    if (!allowed) throw StateError('Membership change is not allowed.');
    if (next == 'Ended' &&
        rows('bookings').any(
          (b) =>
              b['doctorId'] == id && !ClinicData.terminal.contains(b['status']),
        )) {
      throw StateError('Resolve active appointments before ending membership.');
    }
    row['status'] = next;
    log('Membership $next');
  }

  bool expired(ClinicRow row) =>
      (row['expiry'] ?? '').isNotEmpty &&
      ClinicData.date(row['expiry']!)
          .isBefore(ClinicData.date(ClinicData.day(DateTime.now())));
  bool low(ClinicRow row) =>
      ClinicData.amount(row, 'quantity') <= ClinicData.amount(row, 'minimum');
  void saveStock(ClinicRow values, {String? id}) {
    final name = ClinicData.requiredText(values, 'name', 'item name');
    if (!['Medicine', 'Vaccine', 'Supply'].contains(values['category'])) {
      throw const FormatException('Select a category.');
    }
    ClinicData.requiredText(values, 'batch', 'batch number');
    for (final key in ['quantity', 'minimum', 'price']) {
      ClinicData.number(values[key], key);
    }
    if ((values['expiry'] ?? '').isNotEmpty) ClinicData.date(values['expiry']!);
    if (rows('inventory').any(
      (r) =>
          r['id'] != id &&
          r['name']!.toLowerCase() == name.toLowerCase() &&
          r['batch'] == values['batch'],
    )) {
      throw StateError('This inventory batch already exists.');
    }
    if (id == null) {
      add('inventory', values);
    } else {
      find('inventory', id).addAll(values);
    }
    log('Inventory saved: $name');
  }
}
