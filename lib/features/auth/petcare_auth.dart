// PetCare offline auth trace 01
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../owner/owner_local_account_store.dart';
import '../owner/owner_session.dart';

class PetCareAuth {
  static Future<void>? _googleReady;
  static const _base = String.fromEnvironment('PETCARE_API_URL', defaultValue: 'http://127.0.0.1:3000/api/v1');
  static String localId(String uid) => 'firebase_${sha256.convert(utf8.encode(uid))}';
  static bool get testing => OwnerLocalAccountStore.testingStoreActive;

  static Future<Map<String, dynamic>> _request(String method, String path, User user, [Map<String, dynamic>? body]) async {
    var pcStep = 'START';
    try {
      final uri = Uri.parse('$_base$path');
      if (uri.scheme != 'https' && !(kDebugMode && uri.scheme == 'http' && uri.host == '127.0.0.1')) {
        throw const FormatException('A secure backend URL is required.');
      }
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
      try {
        pcStep = 'FIREBASE_TOKEN';
        if (kDebugMode) debugPrint('[PC-AUTH] FIREBASE_TOKEN');
        final token = await user.getIdToken(true);
        if (token == null) throw const FormatException('Please sign in again.');
        pcStep = 'API_CONNECT';
        if (kDebugMode) debugPrint('[PC-AUTH] API_CONNECT');
        final request = await client.openUrl(method, uri).timeout(const Duration(seconds: 15));
        request.followRedirects = false;
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        request.headers.contentType = ContentType.json;
        if (body != null) request.write(jsonEncode(body));
        pcStep = 'API_RESPONSE';
        if (kDebugMode) debugPrint('[PC-AUTH] API_RESPONSE');
        final response = await request.close().timeout(const Duration(seconds: 20));
        pcStep = 'API_READ';
        if (kDebugMode) debugPrint('[PC-AUTH] API_READ');
        final raw = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
        if (kDebugMode) debugPrint('[PC-AUTH] HTTP ${response.statusCode}');
        if (response.statusCode == 409) {
          throw const FormatException('Account selection could not be saved. Make sure the backend is updated.');
        }
        if (response.statusCode != 200) {
          throw const FormatException('Could not connect to your PetCare account. Check the backend and try again.');
        }
        pcStep = 'API_JSON';
        if (kDebugMode) debugPrint('[PC-AUTH] API_JSON');
        return Map<String, dynamic>.from((jsonDecode(raw) as Map)['user'] as Map);
      } finally {
        client.close(force: true);
      }
    } catch (error) {
      if (!kDebugMode) rethrow;
      final pcKind = error is GoogleSignInException
          ? error.code.name
          : error is FirebaseAuthException
              ? error.code
              : error.runtimeType.toString();
      debugPrint('[PC-AUTH] $pcStep / $pcKind');
      if (error is FormatException) rethrow;
      throw FormatException('PC-AUTH $pcStep / $pcKind');
    }
  }

  static Future<OwnerSession> _open(User user) async {
    var pcStep = 'START';
    try {
      pcStep = 'RELOAD';
      if (kDebugMode) debugPrint('[PC-AUTH] RELOAD');
      await user.reload();
      final current = FirebaseAuth.instance.currentUser;
      if (current == null || current.uid != user.uid) throw const FormatException('Please sign in again.');
      if (!current.emailVerified) {
        throw const FormatException('Verify your email before signing in. Use Resend verification email if needed.');
      }
      pcStep = 'API_SESSION';
      if (kDebugMode) debugPrint('[PC-AUTH] API_SESSION');
      final data = await _request('POST', '/auth/session', current);
      if (data['uid'] != current.uid || FirebaseAuth.instance.currentUser?.uid != current.uid) {
        throw const FormatException('Account identity mismatch.');
      }
      pcStep = 'LOCAL_ACCOUNT';
      if (kDebugMode) debugPrint('[PC-AUTH] LOCAL_ACCOUNT');
      final session = await OwnerLocalAccountStore.findOrCreateById(localId(current.uid), current.email ?? '');
      session.requestedAccountType = data['accountType'] as String?;
      _syncTypes(session, data);
      final fullName = data['fullName'] as String? ?? '';
      session.name = fullName.trim().isNotEmpty ? fullName : (session.name.trim().isNotEmpty ? session.name : (current.displayName ?? ''));
      session.phone = data['phone'] as String? ?? '';
      pcStep = 'LOCAL_SAVE';
      if (kDebugMode) debugPrint('[PC-AUTH] LOCAL_SAVE');
      await OwnerLocalAccountStore.activate(session);
      return session;
    } catch (error) {
      if (!kDebugMode) rethrow;
      final pcKind = error is GoogleSignInException
          ? error.code.name
          : error is FirebaseAuthException
              ? error.code
              : error.runtimeType.toString();
      debugPrint('[PC-AUTH] $pcStep / $pcKind');
      if (error is FormatException) rethrow;
      throw FormatException('PC-AUTH $pcStep / $pcKind');
    }
  }

  static Future<OwnerSession> email(String email, String password, {required bool create}) async {
    if (testing) return OwnerLocalAccountStore.findOrCreateByEmail(email);
    final auth = FirebaseAuth.instance;
    final result = create
        ? await auth.createUserWithEmailAndPassword(email: email, password: password)
        : await auth.signInWithEmailAndPassword(email: email, password: password);
    final user = result.user!;
    if (create && !user.emailVerified) {
      await user.sendEmailVerification();
      throw const FormatException('Verification email sent. Open the link, then sign in.');
    }
    return _open(user);
  }

  static Future<OwnerSession> google() async {
    var pcStep = 'START';
    try {
      pcStep = 'GOOGLE_INIT';
      if (kDebugMode) debugPrint('[PC-AUTH] GOOGLE_INIT');
      await (_googleReady ??= GoogleSignIn.instance.initialize());
      pcStep = 'GOOGLE_PICK';
      if (kDebugMode) debugPrint('[PC-AUTH] GOOGLE_PICK');
      final account = await GoogleSignIn.instance.authenticate();
      pcStep = 'GOOGLE_TOKEN';
      if (kDebugMode) debugPrint('[PC-AUTH] GOOGLE_TOKEN');
      final token = account.authentication.idToken;
      if (token == null) throw const FormatException('Google did not return an identity token.');
      pcStep = 'FIREBASE';
      if (kDebugMode) debugPrint('[PC-AUTH] FIREBASE');
      final result = await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: token));
      pcStep = 'SESSION';
      if (kDebugMode) debugPrint('[PC-AUTH] SESSION');
      final pcSession = await _open(result.user!);
      if (kDebugMode) debugPrint('[PC-AUTH] SESSION_READY');
      return pcSession;
    } catch (error) {
      if (!kDebugMode) rethrow;
      final pcKind = error is GoogleSignInException
          ? error.code.name
          : error is FirebaseAuthException
              ? error.code
              : error.runtimeType.toString();
      debugPrint('[PC-AUTH] $pcStep / $pcKind');
      if (error is FormatException) rethrow;
      throw FormatException('PC-AUTH $pcStep / $pcKind');
    }
  }

  static Future<void> reset(String email) => FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  static Future<void> resend(String email, String password) async {
    final result = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
    if (!result.user!.emailVerified) await result.user!.sendEmailVerification();
  }
  static Future<OwnerSession?> restore() async {
    if (testing) return OwnerLocalAccountStore.restoreActiveSession();
    final user = await FirebaseAuth.instance.authStateChanges().first;
    if (user == null) return null;
    await user.reload();
    final current = FirebaseAuth.instance.currentUser;
    if (current == null || !current.emailVerified) return null;
    return _open(current);
  }
  static bool allows(OwnerSession session) {
    if (testing) return true;
    final user = FirebaseAuth.instance.currentUser;
    return user != null && user.emailVerified && session.id == localId(user.uid);
  }
  static void _syncTypes(OwnerSession session, Map<String, dynamic> data) {
    final types = data['accountTypes'];
    if (types is List) {
      session.requestedAccountTypes
        ..clear()
        ..addAll(types.whereType<String>().toSet());
    }
    final selected = session.requestedAccountType;
    if (selected != null && !session.requestedAccountTypes.contains(selected)) {
      session.requestedAccountTypes.add(selected);
    }
  }
  static Future<void> selectAccountType(OwnerSession session, String type) async {
    if (testing) {
      session.requestedAccountType = type;
      if (!session.requestedAccountTypes.contains(type)) session.requestedAccountTypes.add(type);
      await OwnerLocalAccountStore.activate(session);
      return;
    }
    if (!allows(session)) throw const FormatException('Please sign in again.');
    final user = FirebaseAuth.instance.currentUser!;
    final data = await _request('POST', '/auth/account-type', user, {'accountType': type});
    if (data['uid'] != user.uid || FirebaseAuth.instance.currentUser?.uid != user.uid || data['accountType'] != type) {
      throw const FormatException('Account type could not be verified.');
    }
    session.requestedAccountType = type;
    _syncTypes(session, data);
    await OwnerLocalAccountStore.activate(session);
  }
  static Future<void> saveProfile(OwnerSession session) async {
    if (testing || !session.id.startsWith('firebase_')) return;
    if (!allows(session)) throw const FormatException('Please sign in again.');
    await _request('PATCH', '/auth/profile', FirebaseAuth.instance.currentUser!, {'fullName': session.name, 'phone': session.phone});
  }
  static Future<void> signOut() async {
    if (!testing) {
      await FirebaseAuth.instance.signOut();
      if (_googleReady != null) {
        try { await GoogleSignIn.instance.signOut(); } catch (_) { /* Firebase session is already closed. */ }
      }
    }
    await OwnerLocalAccountStore.signOut();
  }
}
