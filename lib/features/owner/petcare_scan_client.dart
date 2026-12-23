import 'dart:convert';
import 'dart:io';


import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

const _base = String.fromEnvironment(
  'PETCARE_API_URL',
  defaultValue: 'http://127.0.0.1:3000/api/v1',
);

const maxPhotoBytes = 8 * 1024 * 1024;

bool get enabled => kDebugMode;

bool supportsPet(String species) =>
    const ['dog', 'cat'].contains(species.trim().toLowerCase());

enum ScanOutcome { review, inconclusive, retake }

class ScanProblem implements Exception {
  const ScanProblem(this.message);
  final String message;
}

class ScanResult {
  const ScanResult({
    required this.prediction,
    required this.score,
    required this.species,
  });

  final String prediction;
  final double score;
  final String species;
}

const unavailable = ScanProblem(
  'Scan unavailable. Check the backend and try again.',
);

const invalidPhoto = ScanProblem(
  'Choose a JPG, PNG or WebP photo under 8 MB.',
);

String _imageType(Uint8List bytes) {
  if (bytes.length < 12) throw invalidPhoto;

  if (bytes[0] == 255 && bytes[1] == 216) {
    return 'image/jpeg';
  }

  if (bytes[0] == 137 &&
      bytes[1] == 80 &&
      bytes[2] == 78 &&
      bytes[3] == 71) {
    return 'image/png';
  }

  if (String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return 'image/webp';
  }

  throw invalidPhoto;
}

Future<ScanResult> scanPet(
  Uint8List bytes,
  String species,
) async {
  species = species.trim().toLowerCase();

  if (!supportsPet(species)) {
    throw const ScanProblem('Only dogs and cats are supported.');
  }

  if (bytes.isEmpty || bytes.length > maxPhotoBytes) {
    throw invalidPhoto;
  }

  final mime = _imageType(bytes);
  final user = FirebaseAuth.instance.currentUser;

  if (user == null || !user.emailVerified) {
    throw const ScanProblem('Please sign in with a verified account.');
  }

  final uri = Uri.parse('$_base/ai/predict/$species');

  if (uri.scheme != 'https' &&
      !(kDebugMode &&
        uri.scheme == 'http' &&
        uri.host == '127.0.0.1')) {
    throw unavailable;
  }

  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);

  try {
    final token = await user.getIdToken();

    if (token == null) throw unavailable;

    final boundary = 'PetCare${DateTime.now().microsecondsSinceEpoch}';

    final head = utf8.encode(
      '--$boundary\r\n'
      'Content-Disposition: form-data; name="file"; filename="scan"\r\n'
      'Content-Type: $mime\r\n\r\n',
    );

    final tail = utf8.encode('\r\n--$boundary--\r\n');

    final request = await client.postUrl(uri)
        .timeout(const Duration(seconds: 15));

    request.followRedirects = false;
    request.headers.set('Authorization', 'Bearer $token');
    request.headers.set(
      'Content-Type',
      'multipart/form-data; boundary=$boundary',
    );

    request.contentLength =
        head.length + bytes.length + tail.length;

    request.add(head);
    request.add(bytes);
    request.add(tail);

    final response = await request.close()
        .timeout(const Duration(seconds: 75));

    if ([413, 415, 422].contains(response.statusCode)) {
      throw invalidPhoto;
    }

    if (response.statusCode != 200) {
      throw unavailable;
    }

    final raw = await response.transform(utf8.decoder).join()
        .timeout(const Duration(seconds: 10));

    final body = jsonDecode(raw) as Map<String, dynamic>;

    if (body['success'] != true ||
        body['species'] != species ||
        body['prediction'] is! String ||
        body['model_score'] is! num) {
      throw unavailable;
    }

    return ScanResult(
      prediction: body['prediction'] as String,
      score: (body['model_score'] as num).toDouble(),
      species: species,
    );
  } on ScanProblem {
    rethrow;
  } catch (_) {
    throw unavailable;
  } finally {
    client.close(force: true);
  }
}

// Temporary compatibility with the existing V4 screen.
Future<ScanOutcome> scanDog(
  Uint8List bytes,
  String species,
) async {
  await scanPet(bytes, species);
  return ScanOutcome.inconclusive;
}

