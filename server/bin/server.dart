import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

import 'package:server/routes/application_routes.dart';
import 'package:server/routes/auth_routes.dart';
import 'package:server/routes/job_routes.dart';
import 'package:server/storage/json_storage.dart';

void main(List<String> args) async {
  final dataDir = Platform.environment['DATA_DIR'] ?? 'data';
  await JsonStorage.instance.init(basePath: dataDir);

  final router = Router(
    notFoundHandler: (Request request) => Response.notFound(
      jsonEncode({'error': 'Endpoint non trovato'}),
      headers: {'content-type': 'application/json'},
    ),
  )
    ..get('/api/health', (Request req) {
      return Response.ok(
        jsonEncode({'status': 'ok'}),
        headers: {'content-type': 'application/json'},
      );
    })
    ..mount('/api/auth', createAuthRouter().call);

  registerJobRoutes(router);
  registerApplicationRoutes(router);

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_corsMiddleware())
      .addMiddleware(_errorMiddleware())
      .addHandler(router.call);

  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final server = await io.serve(handler, InternetAddress.anyIPv4, port);
  print('Server Shelf attivo su http://${server.address.host}:${server.port}');
  await _printLanAddresses(server.port);
}

Future<void> _printLanAddresses(int port) async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );
    for (final interface in interfaces) {
      for (final addr in interface.addresses) {
        if (!addr.isLoopback) {
          print('  -> Rete locale (${interface.name}): http://${addr.address}:$port');
        }
      }
    }
  } catch (_) {
    // Ignora eventuali errori nel recupero delle interfacce di rete.
  }
}

Middleware _corsMiddleware() {
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Origin, Content-Type, Authorization',
  };

  return (Handler innerHandler) {
    return (Request request) async {
      if (request.method == 'OPTIONS') {
        return Response(204, headers: corsHeaders);
      }
      final response = await innerHandler(request);
      return response.change(headers: corsHeaders);
    };
  };
}

Middleware _errorMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      try {
        return await innerHandler(request);
      } catch (e, st) {
        stderr.writeln('Errore non gestito: $e\n$st');
        return Response.internalServerError(
          body: jsonEncode({'error': 'Errore interno del server'}),
          headers: {'content-type': 'application/json'},
        );
      }
    };
  };
}
