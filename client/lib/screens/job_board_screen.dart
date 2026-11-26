import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/api_client.dart';
import '../services/auth_state.dart';
import '../utils/date_formatter.dart';
import '../utils/route_observer.dart';
import 'company_dashboard_screen.dart';
import 'job_detail_screen.dart';
import 'login_screen.dart';

/// Schermata pubblica della bacheca annunci (R5).
class JobBoardScreen extends StatefulWidget {
  final AuthState authState;

  const JobBoardScreen({super.key, required this.authState});

  @override
  State<JobBoardScreen> createState() => _JobBoardScreenState();
}

class _JobBoardScreenState extends State<JobBoardScreen> with RouteAware {
  final TextEditingController _searchController = TextEditingController();
  List<Job> _jobs = [];
  bool _isLoading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    widget.authState.addListener(_onAuthChanged);
    _loadJobs();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    widget.authState.removeListener(_onAuthChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {
    _loadJobs();
  }

  void _onAuthChanged() {
    if (mounted) {
      _loadJobs();
    }
  }

  Future<void> _loadJobs() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final jobs = await widget.authState.apiClient.listJobs();
      if (!mounted) return;
      setState(() {
        _jobs = jobs;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  List<Job> get _filteredJobs {
    if (_query.trim().isEmpty) return _jobs;
    final q = _query.trim().toLowerCase();
    return _jobs.where((job) {
      return job.title.toLowerCase().contains(q) ||
          job.companyName.toLowerCase().contains(q) ||
          job.description.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openCompanySection() async {
    if (widget.authState.isAuthenticated) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CompanyDashboardScreen(authState: widget.authState),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LoginScreen(authState: widget.authState),
        ),
      );
    }
    _loadJobs();
  }

  Future<void> _showServerSettingsDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ServerSettingsDialog(authState: widget.authState),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final jobs = _filteredJobs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bacheca Lavoro'),
        actions: [
          IconButton(
            tooltip: 'Aggiorna annunci',
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadJobs,
          ),
          IconButton(
            tooltip: 'Impostazioni server',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _showServerSettingsDialog,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: widget.authState.isAuthenticated
                ? FilledButton.tonalIcon(
                    onPressed: _openCompanySection,
                    icon: const Icon(Icons.business),
                    label: const Text('Area Azienda'),
                  )
                : TextButton.icon(
                    onPressed: _openCompanySection,
                    icon: const Icon(Icons.login),
                    label: const Text('Area Aziende'),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cerca annunci per titolo o azienda...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadJobs,
              child: _buildBody(theme, jobs),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme, List<Job> jobs) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(Icons.cloud_off, size: 56, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: _loadJobs,
              icon: const Icon(Icons.refresh),
              label: const Text('Riprova'),
            ),
          ),
        ],
      );
    }

    if (jobs.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 64),
          Icon(
            Icons.work_outline,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            _query.isEmpty
                ? 'Nessun annuncio pubblicato al momento.'
                : 'Nessun annuncio trovato per "$_query".',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Scorri verso il basso per aggiornare la bacheca.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: jobs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final job = jobs[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => JobDetailScreen(
                    job: job,
                    authState: widget.authState,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.business,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          job.companyName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        formatDate(job.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    job.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ServerSettingsDialog extends StatefulWidget {
  final AuthState authState;

  const _ServerSettingsDialog({required this.authState});

  @override
  State<_ServerSettingsDialog> createState() => _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends State<_ServerSettingsDialog> {
  late final TextEditingController _controller;
  bool? _healthOk;
  bool _testing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.authState.baseUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    if (_testing) return;
    setState(() {
      _testing = true;
      _healthOk = null;
    });

    final tempClient = ApiClient(baseUrl: _controller.text.trim());
    try {
      final ok = await tempClient.checkHealth();
      if (!mounted) return;
      setState(() {
        _testing = false;
        _healthOk = ok;
      });
    } finally {
      tempClient.close();
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.authState.updateBaseUrl(_controller.text);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Configurazione Server'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Inserisci l\'indirizzo del server (es. http://10.0.2.2:8080 su emulatore Android o http://IP_PC:8080 su dispositivo reale).',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'URL Server',
                border: OutlineInputBorder(),
                hintText: 'http://10.0.2.2:8080',
              ),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: (_testing || _saving) ? null : _testConnection,
                  icon: _testing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_find),
                  label: const Text('Testa'),
                ),
                const SizedBox(width: 12),
                if (_healthOk == true)
                  const Text(
                    'Connesso',
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else if (_healthOk == false)
                  const Text(
                    'Non raggiungibile',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Salva'),
        ),
      ],
    );
  }
}
