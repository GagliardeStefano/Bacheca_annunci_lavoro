import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/form_data.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';
import '../middleware/auth_middleware.dart';
import '../models/application.dart';
import '../storage/json_storage.dart';

const Uuid _uuid = Uuid();

void registerApplicationRoutes(Router router) {
  router.post('/api/jobs/<id>/applications', _submitApplicationHandler);
  router.get(
    '/api/jobs/<id>/applications',
    (Request request, String id) => const Pipeline()
        .addMiddleware(requireAuth())
        .addHandler((req) => _listJobApplicationsHandler(req, id))(request),
  );
  router.get(
    '/api/applications/<id>/cv',
    (Request request, String id) => const Pipeline()
        .addMiddleware(requireAuth())
        .addHandler((req) => _downloadCvHandler(req, id))(request),
  );
}

Future<Response> _submitApplicationHandler(Request request, String jobId) async {
  final job = JsonStorage.instance.findJobById(jobId);
  if (job == null) {
    return _jsonResponse(404, {'error': 'Annuncio non trovato'});
  }

  if (!request.isMultipartForm) {
    return _jsonResponse(400, {
      'error': 'La richiesta deve essere multipart/form-data',
    });
  }

  String firstName = '';
  String lastName = '';
  String email = '';
  String? originalFileName;
  List<int>? cvBytes;

  await for (final formData in request.multipartFormData) {
    switch (formData.name) {
      case 'firstName':
        firstName = (await formData.part.readString()).trim();
      case 'lastName':
        lastName = (await formData.part.readString()).trim();
      case 'email':
        email = (await formData.part.readString()).trim().toLowerCase();
      case 'cv':
        originalFileName = formData.filename;
        cvBytes = await formData.part.readBytes();
    }
  }

  if (firstName.isEmpty || lastName.isEmpty || email.isEmpty) {
    return _jsonResponse(400, {
      'error': 'Nome, cognome ed email sono obbligatori',
    });
  }

  if (!email.contains('@') || !email.contains('.')) {
    return _jsonResponse(400, {'error': 'Formato email non valido'});
  }

  if (cvBytes == null || cvBytes.isEmpty) {
    return _jsonResponse(400, {'error': 'Il file curriculum è obbligatorio'});
  }

  final ext = _extractSafeExtension(originalFileName);
  final cvFileName = '${_uuid.v4()}$ext';
  await JsonStorage.instance.saveCvFile(cvFileName, cvBytes);

  final application = Application(
    id: _uuid.v4(),
    jobId: job.id,
    firstName: firstName,
    lastName: lastName,
    email: email,
    cvFileName: cvFileName,
    submittedAt: DateTime.now().toUtc(),
  );

  await JsonStorage.instance.addApplication(application);

  return _jsonResponse(201, {'application': application.toMap()});
}

Future<Response> _listJobApplicationsHandler(
  Request request,
  String jobId,
) async {
  final companyId = getAuthenticatedCompanyId(request);
  if (companyId == null) {
    return _jsonResponse(401, {'error': 'Non autorizzato'});
  }

  final job = JsonStorage.instance.findJobById(jobId);
  if (job == null) {
    return _jsonResponse(404, {'error': 'Annuncio non trovato'});
  }

  if (job.companyId != companyId) {
    return _jsonResponse(403, {
      'error': 'Non sei autorizzato a consultare le candidature di questo annuncio',
    });
  }

  final applications = JsonStorage.instance.getApplicationsByJobId(jobId)
    ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

  return _jsonResponse(200, {
    'applications': applications.map((a) => a.toMap()).toList(),
  });
}

Future<Response> _downloadCvHandler(
  Request request,
  String applicationId,
) async {
  final companyId = getAuthenticatedCompanyId(request);
  if (companyId == null) {
    return _jsonResponse(401, {'error': 'Non autorizzato'});
  }

  final application = JsonStorage.instance.findApplicationById(applicationId);
  if (application == null) {
    return _jsonResponse(404, {'error': 'Candidatura non trovata'});
  }

  final job = JsonStorage.instance.findJobById(application.jobId);
  if (job == null) {
    return _jsonResponse(404, {'error': 'Annuncio associato non trovato'});
  }

  if (job.companyId != companyId) {
    return _jsonResponse(403, {
      'error': 'Non sei autorizzato ad aprire questo curriculum',
    });
  }

  final cvFile = JsonStorage.instance.getCvFile(application.cvFileName);
  if (cvFile == null) {
    return _jsonResponse(404, {'error': 'File curriculum non trovato'});
  }

  final contentType = _contentTypeForFileName(application.cvFileName);
  return Response.ok(
    cvFile.openRead(),
    headers: {
      'content-type': contentType,
      'content-disposition': 'inline; filename="${application.cvFileName}"',
    },
  );
}

String _extractSafeExtension(String? fileName) {
  if (fileName == null || !fileName.contains('.')) return '.pdf';
  final ext = fileName.substring(fileName.lastIndexOf('.')).toLowerCase();
  final validExt = RegExp(r'^\.[a-z0-9]{1,10}$');
  return validExt.hasMatch(ext) ? ext : '.pdf';
}

String _contentTypeForFileName(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.doc')) return 'application/msword';
  if (lower.endsWith('.docx')) {
    return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  }
  if (lower.endsWith('.txt')) return 'text/plain; charset=utf-8';
  return 'application/octet-stream';
}

Response _jsonResponse(int statusCode, Map<String, dynamic> data) {
  return Response(
    statusCode,
    body: jsonEncode(data),
    headers: {'content-type': 'application/json'},
  );
}
