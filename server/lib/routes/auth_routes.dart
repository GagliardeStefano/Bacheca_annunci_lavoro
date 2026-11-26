import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';
import '../middleware/auth_middleware.dart';
import '../models/company.dart';
import '../services/auth_service.dart';
import '../storage/json_storage.dart';

const Uuid _uuid = Uuid();

Router createAuthRouter() {
  final router = Router();

  router.post('/register', _registerHandler);
  router.post('/login', _loginHandler);
  router.post(
    '/logout',
    const Pipeline().addMiddleware(requireAuth()).addHandler(_logoutHandler),
  );
  router.get(
    '/me',
    const Pipeline().addMiddleware(requireAuth()).addHandler(_meHandler),
  );

  return router;
}

Future<Response> _registerHandler(Request request) async {
  final body = await _readJsonObject(request);
  if (body == null) {
    return _jsonResponse(400, {'error': 'Corpo JSON non valido'});
  }

  final name = body['name']?.toString().trim() ?? '';
  final rawEmail = body['email']?.toString() ?? '';
  final password = body['password']?.toString() ?? '';

  if (name.isEmpty || rawEmail.trim().isEmpty || password.trim().isEmpty) {
    return _jsonResponse(400, {
      'error': 'Nome, email e password sono obbligatori',
    });
  }

  final email = AuthService.instance.normalizeEmail(rawEmail);
  if (!email.contains('@') || !email.contains('.')) {
    return _jsonResponse(400, {'error': 'Formato email non valido'});
  }

  if (JsonStorage.instance.findCompanyByEmail(email) != null) {
    return _jsonResponse(409, {'error': 'Email già registrata'});
  }

  final company = Company(
    id: _uuid.v4(),
    name: name,
    email: email,
    passwordHash: AuthService.instance.hashPassword(password),
  );

  await JsonStorage.instance.addCompany(company);

  return _jsonResponse(201, {'company': company.toPublicMap()});
}

Future<Response> _loginHandler(Request request) async {
  final body = await _readJsonObject(request);
  if (body == null) {
    return _jsonResponse(400, {'error': 'Corpo JSON non valido'});
  }

  final email = body['email']?.toString() ?? '';
  final password = body['password']?.toString() ?? '';

  if (email.trim().isEmpty || password.isEmpty) {
    return _jsonResponse(400, {'error': 'Email e password sono obbligatorie'});
  }

  final company = JsonStorage.instance.findCompanyByEmail(email);
  if (company == null ||
      !AuthService.instance.verifyPassword(password, company.passwordHash)) {
    return _jsonResponse(401, {'error': 'Credenziali non valide'});
  }

  final token = AuthService.instance.createSession(company.id);

  return _jsonResponse(200, {
    'token': token,
    'company': company.toPublicMap(),
  });
}

Future<Response> _logoutHandler(Request request) async {
  final token = getAuthToken(request);
  if (token != null) {
    AuthService.instance.revokeToken(token);
  }
  return _jsonResponse(200, {'message': 'Logout effettuato'});
}

Future<Response> _meHandler(Request request) async {
  final companyId = getAuthenticatedCompanyId(request);
  if (companyId == null) {
    return _jsonResponse(401, {'error': 'Non autorizzato'});
  }

  final company = JsonStorage.instance.findCompanyById(companyId);
  if (company == null) {
    return _jsonResponse(404, {'error': 'Azienda non trovata'});
  }

  return _jsonResponse(200, {'company': company.toPublicMap()});
}

Future<Map<String, dynamic>?> _readJsonObject(Request request) async {
  try {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  } catch (_) {
    return null;
  }
}

Response _jsonResponse(int statusCode, Map<String, dynamic> data) {
  return Response(
    statusCode,
    body: jsonEncode(data),
    headers: {'content-type': 'application/json'},
  );
}
