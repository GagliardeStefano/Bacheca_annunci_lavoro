import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/company.dart';
import 'api_client.dart';

/// Stato globale di autenticazione e configurazione del server.
class AuthState extends ChangeNotifier {
  static const _tokenKey = 'auth_token';
  static const _companyKey = 'auth_company';
  static const _baseUrlKey = 'server_base_url';

  final ApiClient apiClient;

  String? _token;
  Company? _company;
  bool _isInitialized = false;

  AuthState({required this.apiClient});

  String? get token => _token;
  Company? get company => _company;
  bool get isAuthenticated => _token != null && _company != null;
  bool get isInitialized => _isInitialized;
  String get baseUrl => apiClient.baseUrl;

  static String defaultBaseUrl() {
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  /// Ripristina eventuale sessione salvata e l'URL del server.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_baseUrlKey);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      apiClient.baseUrl = savedUrl.trim();
    }

    final savedToken = prefs.getString(_tokenKey);
    final savedCompanyJson = prefs.getString(_companyKey);

    if (savedToken != null &&
        savedToken.isNotEmpty &&
        savedCompanyJson != null) {
      try {
        _token = savedToken;
        _company = Company.fromMap(
          jsonDecode(savedCompanyJson) as Map<String, dynamic>,
        );
        // Verifica che la sessione sia ancora valida sul server.
        final freshCompany = await apiClient.getMe(savedToken);
        _company = freshCompany;
      } on ApiException catch (e) {
        // Se il server risponde 401, la sessione è scaduta/non valida.
        if (e.statusCode == 401) {
          await _clearLocalSession(prefs);
        }
      } catch (_) {
        // In caso di server momentaneamente non raggiungibile, manteniamo lo stato locale.
      }
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> updateBaseUrl(String newUrl) async {
    final normalized = newUrl.trim();
    if (normalized.isEmpty) return;
    apiClient.baseUrl = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, normalized);
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await apiClient.register(name: name, email: email, password: password);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final result = await apiClient.login(email: email, password: password);
    _token = result.token;
    _company = result.company;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, result.token);
    await prefs.setString(_companyKey, jsonEncode(result.company.toMap()));
    notifyListeners();
  }

  Future<void> logout() async {
    final currentToken = _token;
    if (currentToken != null) {
      try {
        await apiClient.logout(currentToken);
      } catch (_) {
        // Anche se il server non è raggiungibile, invalidiamo la sessione locale.
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await _clearLocalSession(prefs);
    notifyListeners();
  }

  Future<void> _clearLocalSession(SharedPreferences prefs) async {
    _token = null;
    _company = null;
    await prefs.remove(_tokenKey);
    await prefs.remove(_companyKey);
  }
}
