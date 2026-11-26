import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../services/auth_service.dart';

const String authCompanyIdContextKey = 'auth_company_id';
const String authTokenContextKey = 'auth_token';

String? getAuthenticatedCompanyId(Request request) {
  return request.context[authCompanyIdContextKey] as String?;
}

String? getAuthToken(Request request) {
  return request.context[authTokenContextKey] as String?;
}

/// Middleware che protegge gli endpoint riservati alle aziende autenticate.
Middleware requireAuth() {
  return (Handler innerHandler) {
    return (Request request) async {
      final authHeader = request.headers['authorization'];
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return _unauthorizedResponse('Token di autenticazione mancante o non valido');
      }

      final token = authHeader.substring('Bearer '.length).trim();
      if (token.isEmpty) {
        return _unauthorizedResponse('Token di autenticazione mancante');
      }

      final companyId = AuthService.instance.getCompanyIdFromToken(token);
      if (companyId == null) {
        return _unauthorizedResponse('Sessione non valida o scaduta');
      }

      final updatedRequest = request.change(
        context: {
          authCompanyIdContextKey: companyId,
          authTokenContextKey: token,
        },
      );

      return innerHandler(updatedRequest);
    };
  };
}

Response _unauthorizedResponse(String message) {
  return Response(
    401,
    body: jsonEncode({'error': message}),
    headers: {'content-type': 'application/json'},
  );
}
