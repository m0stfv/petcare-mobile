import 'dart:math';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';

import 'owner_session.dart';
import 'owner_local_files.dart';

/// Device-only demo account storage. It is not authentication and is not encrypted.
class OwnerLocalAccountStore {
  static const _fileName = 'petcare-local-accounts-v1.json';
  static const _maxBytes = 64 * 1024 * 1024;
  static Future<void>? _tail;
  static String? _memoryJson;
  static File? _fileOverride;

  static bool get testingStoreActive => _memoryJson != null || _fileOverride != null;

  // Explicit test seams: production always uses application support storage.
  @visibleForTesting
  static void useMemoryStoreForTesting() {
    _tail = null;
    _fileOverride = null;
    _memoryJson = jsonEncode(_emptyStore());
  }

  @visibleForTesting
  static void useFileForTesting(File file) {
    _tail = null;
    _memoryJson = null;
    _fileOverride = file;
  }

  @visibleForTesting
  static void resetTestingOverrides() {
    _tail = null;
    _memoryJson = null;
    _fileOverride = null;
  }

  // Serialize read-modify-write operations to prevent lost updates and
  // competing writes to the same temporary file.
  static Future<T> _serialized<T>(Future<T> Function() action) {
    final previous = _tail;
    final result = previous == null
        ? Future<T>.sync(action)
        : previous.then((_) => action());
    _tail = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

  static String newLocalId() {
    final random = Random.secure();
    final token = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return 'local_$token';
  }

  static String normalizeEmail(String email) => email.trim().toLowerCase();

  static Future<File> _file() async {
    final override = _fileOverride;
    if (override != null) return override;
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return File('${directory.path}${Platform.pathSeparator}$_fileName');
  }

  static Future<OwnerLocalFiles> _attachments(String id) async {
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) {
      throw const FormatException('Invalid local account identifier.');
    }
    final file = await _file();
    return OwnerLocalFiles(Directory('${file.path}.files/$id'));
  }

  static Future<OwnerSession> _decodeAccount(String id, Map raw) async {
    final data = Map<String, dynamic>.from(raw);
    if (data['id'] != id) {
      throw const FormatException('Local account identity mismatch.');
    }
    return OwnerSession.fromJson(
      _memoryJson != null ? data : await (await _attachments(id)).hydrate(data),
    );
  }

  static Map<String, dynamic> _emptyStore() => {
    'version': 1,
    'activeId': null,
    'accounts': <String, dynamic>{},
  };

  static Future<Map<String, dynamic>> _readStore() async {
    String raw;
    final memory = _memoryJson;
    if (memory != null) {
      raw = memory;
    } else {
      final file = await _file();
      if (!await file.exists()) return _emptyStore();
      if (await file.length() > _maxBytes) {
        throw const FormatException('Local account data is too large.');
      }
      raw = await file.readAsString();
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Invalid local account data.');
    }
    final store = Map<String, dynamic>.from(decoded);
    if (store['version'] != 1 || store['accounts'] is! Map) {
      throw const FormatException('Unsupported local account data.');
    }
    return store;
  }

  static Future<void> _writeStore(Map<String, dynamic> store) async {
    final encoded = jsonEncode(store);
    if (utf8.encode(encoded).length > _maxBytes) {
      throw const FormatException('Local account data exceeds 64 MB.');
    }
    if (_memoryJson != null) {
      _memoryJson = encoded;
      return;
    }
    final file = await _file();
    if (encoded.contains('"blobSha256"')) {
      await OwnerLocalFiles.preserveInlineBackup(file);
    }
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(encoded, flush: true);
    await temporary.rename(file.path);
  }

  /// Returns the local profile for this email, or creates an empty preview profile.
  /// Passwords are deliberately never stored or checked.
  static Future<OwnerSession> findOrCreateByEmail(String email) => _serialized(
    () async {
      final normalized = normalizeEmail(email);
      if (normalized.isEmpty) {
        throw const FormatException('Email address is required.');
      }

      final store = await _readStore();
      final accounts = Map<String, dynamic>.from(store['accounts'] as Map);
      for (final entry in accounts.entries) {
        final value = entry.value;
        if (value is Map) {
          final account = Map<String, dynamic>.from(value);
          if (!entry.key.startsWith('firebase_') && normalizeEmail(account['email'] as String? ?? '') == normalized) {
            return _decodeAccount(entry.key, account);
          }
        }
      }

      final session = OwnerSession(id: newLocalId(), email: normalized);
      accounts[session.id] = session.toJson();
      store['accounts'] = accounts;
      await _writeStore(store);
      return session;
    },
  );

  // Firebase-backed profiles are keyed by verified UID, never by email.
  static Future<OwnerSession> findOrCreateById(String id, String email) => _serialized(() async {
    if (!RegExp(r'^firebase_[a-f0-9]{64}$').hasMatch(id)) {
      throw const FormatException('Invalid authenticated account identifier.');
    }
    final store = await _readStore();
    final accounts = Map<String, dynamic>.from(store['accounts'] as Map);
    final raw = accounts[id];
    if (raw is Map) {
      final session = await _decodeAccount(id, raw);
      session.email = normalizeEmail(email);
      return session;
    }
    final session = OwnerSession(id: id, email: normalizeEmail(email));
    accounts[id] = session.toJson();
    store['accounts'] = accounts;
    await _writeStore(store);
    return session;
  });

  static Future<OwnerSession?> restoreActiveSession() => _serialized(() async {
    final store = await _readStore();
    final activeId = store['activeId'] as String?;
    if (activeId == null || activeId.isEmpty) return null;
    final accounts = Map<String, dynamic>.from(store['accounts'] as Map);
    final value = accounts[activeId];
    if (value is! Map) return null;
    return _decodeAccount(activeId, value);
  });

  static Future<void> saveSession(
    OwnerSession session, {
    bool activate = false,
  }) {
    if (session.id.isEmpty) session.id = newLocalId();
    final snapshot = session.toJson();
    final id = session.id;
    final email = normalizeEmail(session.email);
    return _serialized(() async {
      final store = await _readStore();
      final accounts = Map<String, dynamic>.from(store['accounts'] as Map);
      for (final entry in accounts.entries) {
        final value = entry.value;
        if (entry.key != id &&
            !id.startsWith('firebase_') &&
            !entry.key.startsWith('firebase_') &&
            value is Map &&
            email.isNotEmpty &&
            normalizeEmail(value['email'] as String? ?? '') == email) {
          throw const FormatException(
            'Email belongs to another local profile.',
          );
        }
      }
      final previous = accounts[id];
      if (previous is Map && previous['id'] != id) {
        throw const FormatException('Local account identity mismatch.');
      }
      final files = _memoryJson == null ? await _attachments(id) : null;
      final committed = files == null
          ? snapshot
          : await files.externalize(snapshot);
      if (previous != null &&
          jsonEncode(previous) == jsonEncode(committed) &&
          (!activate || store['activeId'] == id)) {
        return;
      }
      accounts[id] = committed;
      store['accounts'] = accounts;
      if (activate) store['activeId'] = id;
      await _writeStore(store);
      if (files != null) {
        try {
          await files.prune(committed);
        } catch (_) {
          // The committed account is valid; unused files can be cleaned later.
        }
      }
    });
  }

  static Future<void> activate(OwnerSession session) =>
      saveSession(session, activate: true);

  /// Ends the active preview session but keeps its local profile and pet data.
  static Future<void> signOut() => _serialized(() async {
    final store = await _readStore();
    store['activeId'] = null;
    await _writeStore(store);
  });
}
