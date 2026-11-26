import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';
import '../middleware/auth_middleware.dart';
import '../models/job.dart';
import '../storage/json_storage.dart';

const Uuid _uuid = Uuid();

void registerJobRoutes(Router router) {
  router.get('/api/jobs', _listJobsHandler);
  router.get('/api/jobs/<id>', _getJobHandler);
  router.post(
    '/api/jobs',
    const Pipeline().addMiddleware(requireAuth()).addHandler(_createJobHandler),
  );
  router.get(
    '/api/my/jobs',
    const Pipeline().addMiddleware(requireAuth()).addHandler(_myJobsHandler),
  );
}

Future<Response> _listJobsHandler(Request request) async {
  final jobs = List<Job>.from(JsonStorage.instance.jobs)
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  final payload = jobs.map(_jobWithCompanyMap).toList();
  return _jsonResponse(200, {'jobs': payload});
}

Future<Response> _getJobHandler(Request request, String id) async {
  final job = JsonStorage.instance.findJobById(id);
  if (job == null) {
    return _jsonResponse(404, {'error': 'Annuncio non trovato'});
  }

  return _jsonResponse(200, {'job': _jobWithCompanyMap(job)});
}

Future<Response> _createJobHandler(Request request) async {
  final companyId = getAuthenticatedCompanyId(request);
  if (companyId == null) {
    return _jsonResponse(401, {'error': 'Non autorizzato'});
  }

  final company = JsonStorage.instance.findCompanyById(companyId);
  if (company == null) {
    return _jsonResponse(401, {'error': 'Azienda non trovata'});
  }

  final body = await _readJsonObject(request);
  if (body == null) {
    return _jsonResponse(400, {'error': 'Corpo JSON non valido'});
  }

  final title = body['title']?.toString().trim() ?? '';
  final description = body['description']?.toString().trim() ?? '';

  if (title.isEmpty || description.isEmpty) {
    return _jsonResponse(400, {
      'error': 'Titolo e descrizione sono obbligatori',
    });
  }

  final job = Job(
    id: _uuid.v4(),
    companyId: company.id,
    title: title,
    description: description,
    createdAt: DateTime.now().toUtc(),
  );

  await JsonStorage.instance.addJob(job);

  return _jsonResponse(201, {'job': _jobWithCompanyMap(job)});
}

Future<Response> _myJobsHandler(Request request) async {
  final companyId = getAuthenticatedCompanyId(request);
  if (companyId == null) {
    return _jsonResponse(401, {'error': 'Non autorizzato'});
  }

  final jobs = JsonStorage.instance.getJobsByCompanyId(companyId)
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  final payload = jobs.map((job) {
    final map = _jobWithCompanyMap(job);
    map['applicationsCount'] =
        JsonStorage.instance.getApplicationsByJobId(job.id).length;
    return map;
  }).toList();

  return _jsonResponse(200, {'jobs': payload});
}

Map<String, dynamic> _jobWithCompanyMap(Job job) {
  final company = JsonStorage.instance.findCompanyById(job.companyId);
  return {
    ...job.toMap(),
    'companyName': company?.name ?? 'Azienda sconosciuta',
  };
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
