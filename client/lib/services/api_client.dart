import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/application.dart';
import '../models/company.dart';
import '../models/job.dart';

/// Eccezione generata dalle chiamate API verso il server.
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Client HTTP per comunicare con il server della bacheca annunci.
class ApiClient {
  String baseUrl;
  final http.Client _http;
  final Duration timeout;

  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _http = httpClient ?? http.Client();

  void close() => _http.close();

  Uri _uri(String path) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$normalizedBase$path');
  }

  Map<String, String> _headers({String? token, bool json = true}) {
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<bool> checkHealth() async {
    try {
      final response =
          await _http.get(_uri('/api/health')).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Company> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _sendJson(
      () => _http.post(
        _uri('/api/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
        }),
      ),
    );
    return Company.fromMap(data['company'] as Map<String, dynamic>);
  }

  Future<({String token, Company company})> login({
    required String email,
    required String password,
  }) async {
    final data = await _sendJson(
      () => _http.post(
        _uri('/api/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ),
    );
    return (
      token: data['token'] as String,
      company: Company.fromMap(data['company'] as Map<String, dynamic>),
    );
  }

  Future<void> logout(String token) async {
    await _sendJson(
      () => _http.post(
        _uri('/api/auth/logout'),
        headers: _headers(token: token),
      ),
    );
  }

  Future<Company> getMe(String token) async {
    final data = await _sendJson(
      () => _http.get(
        _uri('/api/auth/me'),
        headers: _headers(token: token, json: false),
      ),
    );
    return Company.fromMap(data['company'] as Map<String, dynamic>);
  }

  Future<List<Job>> listJobs() async {
    final data = await _sendJson(
      () => _http.get(_uri('/api/jobs')),
    );
    final rawList = data['jobs'] as List<dynamic>;
    return rawList
        .map((e) => Job.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<Job> getJob(String id) async {
    final data = await _sendJson(
      () => _http.get(_uri('/api/jobs/$id')),
    );
    return Job.fromMap(data['job'] as Map<String, dynamic>);
  }

  Future<Job> createJob({
    required String token,
    required String title,
    required String description,
  }) async {
    final data = await _sendJson(
      () => _http.post(
        _uri('/api/jobs'),
        headers: _headers(token: token),
        body: jsonEncode({
          'title': title,
          'description': description,
        }),
      ),
    );
    return Job.fromMap(data['job'] as Map<String, dynamic>);
  }

  Future<List<Job>> listMyJobs(String token) async {
    final data = await _sendJson(
      () => _http.get(
        _uri('/api/my/jobs'),
        headers: _headers(token: token, json: false),
      ),
    );
    final rawList = data['jobs'] as List<dynamic>;
    return rawList
        .map((e) => Job.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<JobApplication> submitApplication({
    required String jobId,
    required String firstName,
    required String lastName,
    required String email,
    required List<int> cvBytes,
    required String cvFileName,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        _uri('/api/jobs/$jobId/applications'),
      )
        ..fields['firstName'] = firstName
        ..fields['lastName'] = lastName
        ..fields['email'] = email
        ..files.add(
          http.MultipartFile.fromBytes(
            'cv',
            cvBytes,
            filename: cvFileName,
          ),
        );

      final streamed = await _http.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed);
      final data = _parseJsonResponse(response);
      return JobApplication.fromMap(
        data['application'] as Map<String, dynamic>,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Impossibile contattare il server. Verifica indirizzo e connessione.',
      );
    } on TimeoutException {
      throw const ApiException('Tempo di attesa scaduto verso il server.');
    } catch (e) {
      throw ApiException('Errore di rete: $e');
    }
  }

  Future<List<JobApplication>> listJobApplications({
    required String token,
    required String jobId,
  }) async {
    final data = await _sendJson(
      () => _http.get(
        _uri('/api/jobs/$jobId/applications'),
        headers: _headers(token: token, json: false),
      ),
    );
    final rawList = data['applications'] as List<dynamic>;
    return rawList
        .map((e) => JobApplication.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<Uint8List> downloadCv({
    required String token,
    required String applicationId,
  }) async {
    try {
      final response = await _http
          .get(
            _uri('/api/applications/$applicationId/cv'),
            headers: _headers(token: token, json: false),
          )
          .timeout(timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.bodyBytes;
      }

      final errorMsg = _extractErrorMessage(response.body) ??
          'Errore durante il download del curriculum (${response.statusCode})';
      throw ApiException(errorMsg, statusCode: response.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Impossibile contattare il server. Verifica indirizzo e connessione.',
      );
    } on TimeoutException {
      throw const ApiException('Tempo di attesa scaduto verso il server.');
    } catch (e) {
      throw ApiException('Errore di rete: $e');
    }
  }

  Future<Map<String, dynamic>> _sendJson(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      final response = await requestFn().timeout(timeout);
      return _parseJsonResponse(response);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        'Impossibile contattare il server. Verifica indirizzo e connessione.',
      );
    } on TimeoutException {
      throw const ApiException('Tempo di attesa scaduto verso il server.');
    } catch (e) {
      throw ApiException('Errore di rete: $e');
    }
  }

  Map<String, dynamic> _parseJsonResponse(http.Response response) {
    final decoded = _tryDecodeJson(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded != null) return decoded;
      throw ApiException(
        'Risposta del server non valida',
        statusCode: response.statusCode,
      );
    }

    final errorMessage = decoded?['error']?.toString() ??
        'Errore del server (${response.statusCode})';
    throw ApiException(errorMessage, statusCode: response.statusCode);
  }

  String? _extractErrorMessage(String body) {
    return _tryDecodeJson(body)?['error']?.toString();
  }

  Map<String, dynamic>? _tryDecodeJson(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
