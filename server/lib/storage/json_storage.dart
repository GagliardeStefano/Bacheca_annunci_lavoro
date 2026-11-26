import 'dart:convert';
import 'dart:io';
import '../models/job.dart';
import '../models/company.dart';
import '../models/application.dart';

class JsonStorage {
  JsonStorage._internal();

  static final JsonStorage instance = JsonStorage._internal();

  static const JsonEncoder _prettyEncoder = JsonEncoder.withIndent('  ');

  late String _baseDirPath;
  late File _dbFile;
  late Directory _uploadsDir;

  final List<Company> companies = [];
  final List<Job> jobs = [];
  final List<Application> applications = [];

  bool _initialized = false;

  File get dbFile => _dbFile;
  Directory get uploadsDir => _uploadsDir;

  /// Inizializza (o re-inizializza, utile nei test) db.json e la cartella uploads.
  Future<void> init({String basePath = 'data'}) async {
    _baseDirPath = basePath;
    final baseDir = Directory(_baseDirPath);
    if (!await baseDir.exists()) {
      await baseDir.create(recursive: true);
    }

    _uploadsDir = Directory('$_baseDirPath${Platform.pathSeparator}uploads');
    if (!await _uploadsDir.exists()) {
      await _uploadsDir.create(recursive: true);
    }

    _dbFile = File('$_baseDirPath${Platform.pathSeparator}db.json');
    if (!await _dbFile.exists()) {
      await _dbFile.create(recursive: true);
      final initialState = <String, dynamic>{
        'companies': [],
        'jobs': [],
        'applications': [],
      };
      await _dbFile.writeAsString(
        _prettyEncoder.convert(initialState),
        encoding: utf8,
      );
    }

    _initialized = true;
    await loadFromDisk();
  }

  void _ensureInitialized(){
    if(!_initialized){
      throw StateError('JsonStorage non inizializzato. Chiamare JsonStorage.instance.init() prima di usarlo');
    }
  }

  /// 2. Lettura
  Future<void> loadFromDisk() async{
    _ensureInitialized();

    final rawContent = await _dbFile.readAsString(encoding: utf8);
    final trimmed = rawContent.trim();

    if(trimmed.isEmpty){
      companies.clear();
      jobs.clear();
      applications.clear();
      return;
    }

    final decode = jsonDecode(trimmed);
    if(decode is! Map<String, dynamic>){
      throw const FormatException('Il file db.json non contiene un oggetto valido');
    }

    final rawCompanies = decode['companies'] as List<dynamic>? ?? const[];
    final rawJobs = decode['jobs'] as List<dynamic>? ?? const[];
    final rawApplications = decode['applications'] as List<dynamic>? ?? const[];

    final parsedCompanies = rawCompanies
      .map((item) => Company.fromMap(item as Map<String, dynamic>))
      .toList();

    final parsedJobs = rawJobs
        .map((item) => Job.fromMap(item as Map<String, dynamic>))
        .toList();

    final parsedApplications = rawApplications
        .map((item) => Application.fromMap(item as Map<String, dynamic>))
        .toList();

    companies..clear()..addAll(parsedCompanies);
    jobs..clear()..addAll(parsedJobs);
    applications..clear()..addAll(parsedApplications);
  }

  /// 3. Scrittura
  Future<void> saveToDisk() async {
    _ensureInitialized();

    final payload = <String, dynamic>{
      'companies': companies.map((c) => c.toMap()).toList(),
      'jobs': jobs.map((j) => j.toMap()).toList(),
      'applications': applications.map((a) => a.toMap()).toList(),
    };

    final prettyJson = _prettyEncoder.convert(payload);
    await _dbFile.writeAsString(prettyJson, encoding: utf8);
  }

  // Metodi di modifica che aggiornano memoria e persistono su disco
  Future<void> addCompany(Company company) async {
    _ensureInitialized();
    companies.add(company);
    await saveToDisk();
  }

  Future<void> addJob(Job job) async {
    _ensureInitialized();
    jobs.add(job);
    await saveToDisk();
  }

  Future<void> addApplication(Application application) async {
    _ensureInitialized();
    applications.add(application);
    await saveToDisk();
  }

  // Metodi di ricerca
  Company? findCompanyByEmail(String email) {
    _ensureInitialized();
    final normalized = email.trim().toLowerCase();
    for (final company in companies) {
      if (company.email.trim().toLowerCase() == normalized) {
        return company;
      }
    }
    return null;
  }

  Company? findCompanyById(String id) {
    _ensureInitialized();
    for (final company in companies) {
      if (company.id == id) return company;
    }
    return null;
  }

  Job? findJobById(String id) {
    _ensureInitialized();
    for (final job in jobs) {
      if (job.id == id) return job;
    }
    return null;
  }

  List<Job> getJobsByCompanyId(String companyId) {
    _ensureInitialized();
    return jobs.where((j) => j.companyId == companyId).toList();
  }

  List<Application> getApplicationsByJobId(String jobId) {
    _ensureInitialized();
    return applications.where((a) => a.jobId == jobId).toList();
  }

  Application? findApplicationById(String id) {
    _ensureInitialized();
    for (final application in applications) {
      if (application.id == id) return application;
    }
    return null;
  }

  /// Salva i byte del CV in uploads/ dopo aver verificato che il nome non contenga path traversal.
  Future<File> saveCvFile(String fileName, List<int> bytes) async {
    _ensureInitialized();
    final safeName = _sanitizeFileName(fileName);
    final file = File('${_uploadsDir.path}${Platform.pathSeparator}$safeName');
    return await file.writeAsBytes(bytes, flush: true);
  }

  /// Restituisce il file CV in uploads/ se esiste ed è un nome file valido.
  File? getCvFile(String fileName) {
    _ensureInitialized();
    if (!_isSafeFileName(fileName)) return null;
    final file = File('${_uploadsDir.path}${Platform.pathSeparator}$fileName');
    return file.existsSync() ? file : null;
  }

  bool _isSafeFileName(String fileName) {
    return fileName.isNotEmpty &&
        !fileName.contains('/') &&
        !fileName.contains('\\') &&
        !fileName.contains('..');
  }

  String _sanitizeFileName(String fileName) {
    if (!_isSafeFileName(fileName)) {
      throw ArgumentError.value(fileName, 'fileName', 'Nome file non valido');
    }
    return fileName;
  }
}
