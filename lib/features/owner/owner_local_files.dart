import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Local demo storage only. Binary files are not encrypted.
/// References are scoped to a single account/workspace directory.
class OwnerLocalFiles {
  OwnerLocalFiles(this.directory);

  final Directory directory;
  static const _binaryKeys = {'profilePhoto', 'photo', 'document'};
  static const _reference = 'blobSha256';
  static final _digestPattern = RegExp(r'^[a-f0-9]{64}$');

  static bool matchesAccount(
    Map<String, dynamic> data,
    String id,
    String email, {
    bool legacy = false,
  }) {
    if (id.isEmpty || data['id'] != id) return false;
    if (!legacy) return true;
    final storedEmail = data['email'];
    return storedEmail is String &&
        email.trim().isNotEmpty &&
        storedEmail.trim().toLowerCase() == email.trim().toLowerCase();
  }

  static Future<void> preserveInlineBackup(File file) async {
    if (!await file.exists()) return;
    final backup = File('${file.path}.before-attachments.bak');
    if (await backup.exists()) return;
    final raw = await file.readAsString();
    if (raw.contains('"blobSha256"')) return;
    await file.copy(backup.path);
  }

  File _file(String digest) =>
      File('${directory.path}${Platform.pathSeparator}$digest.bin');

  Future<Map<String, dynamic>> externalize(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(await _walk(data, true) as Map);

  Future<Map<String, dynamic>> hydrate(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(await _walk(data, false) as Map);

  Future<dynamic> _binary(dynamic value, bool write) async {
    if (value == null) return null;
    if (write) {
      if (value is! String) {
        throw const FormatException('Invalid inline attachment');
      }
      final bytes = base64Decode(value);
      final digest = sha256.convert(bytes).toString();
      final file = _file(digest);
      if (!await file.exists() ||
          sha256.convert(await file.readAsBytes()).toString() != digest) {
        await directory.create(recursive: true);
        final temporary = File('${file.path}.tmp');
        await temporary.writeAsBytes(bytes, flush: true);
        await temporary.rename(file.path);
      }
      return {_reference: digest};
    }
    // Old inline data remains readable and migrates on the next save.
    if (value is String) {
      base64Decode(value);
      return value;
    }
    if (value is! Map || value.length != 1) {
      throw const FormatException('Invalid attachment reference');
    }
    final digest = value[_reference];
    if (digest is! String || !_digestPattern.hasMatch(digest)) {
      throw const FormatException('Invalid attachment identifier');
    }
    final bytes = await _file(digest).readAsBytes();
    if (sha256.convert(bytes).toString() != digest) {
      throw const FormatException('Attachment integrity check failed');
    }
    return base64Encode(bytes);
  }

  Future<dynamic> _walk(dynamic value, bool write) async {
    if (value is Map) {
      final result = <String, dynamic>{};
      for (final entry in value.entries) {
        final key = entry.key as String;
        final item = entry.value;
        if (_binaryKeys.contains(key)) {
          result[key] = await _binary(item, write);
        } else if (key == 'photos' && item is List) {
          result[key] = [for (final photo in item) await _binary(photo, write)];
        } else {
          result[key] = await _walk(item, write);
        }
      }
      return result;
    }
    if (value is List) {
      return [for (final item in value) await _walk(item, write)];
    }
    return value;
  }

  /// Only call after the new JSON has been committed successfully.
  Future<void> prune(Map<String, dynamic> committed) async {
    final keep = <String>{};
    void collect(dynamic value) {
      if (value is Map) {
        final digest = value[_reference];
        if (digest is String && _digestPattern.hasMatch(digest)) {
          keep.add('$digest.bin');
        }
        for (final item in value.values) {
          collect(item);
        }
      } else if (value is List) {
        for (final item in value) {
          collect(item);
        }
      }
    }

    collect(committed);
    if (!await directory.exists()) return;
    await for (final file in directory.list(followLinks: false)) {
      if (file is! File) continue;
      final name = file.uri.pathSegments.last;
      if (RegExp(r'^[a-f0-9]{64}\.bin(\.tmp)?$').hasMatch(name) &&
          !keep.contains(name)) {
        await file.delete();
      }
    }
  }
}
