import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

class AuthService {
  AuthService._internal();

  static final AuthService instance = AuthService._internal();

  static const Uuid _uuid = Uuid();

  /// Mappa in memoria token -> companyId per le sessioni attive.
  final Map<String, String> _sessions = {};

  String normalizeEmail(String email) => email.trim().toLowerCase();

  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  bool verifyPassword(String password, String expectedHash) {
    return hashPassword(password) == expectedHash;
  }

  String createSession(String companyId) {
    final token = _uuid.v4();
    _sessions[token] = companyId;
    return token;
  }

  String? getCompanyIdFromToken(String token) {
    return _sessions[token];
  }

  void revokeToken(String token) {
    _sessions.remove(token);
  }

  void clearSessions() {
    _sessions.clear();
  }
}
