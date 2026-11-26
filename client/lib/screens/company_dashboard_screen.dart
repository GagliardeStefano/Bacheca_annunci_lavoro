import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/api_client.dart';
import '../services/auth_state.dart';
import '../utils/date_formatter.dart';
import 'create_job_screen.dart';
import 'job_applications_screen.dart';

/// Area riservata dell'azienda autenticata: gestisce i propri annunci e il logout (R3, R4, R7).
class CompanyDashboardScreen extends StatefulWidget {
  final AuthState authState;

  const CompanyDashboardScreen({super.key, required this.authState});

  @override
  State<CompanyDashboardScreen> createState() => _CompanyDashboardScreenState();
}

class _CompanyDashboardScreenState extends State<CompanyDashboardScreen> {
  List<Job> _myJobs = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMyJobs();
  }

  Future<void> _loadMyJobs() async {
    final token = widget.authState.token;
    if (token == null) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final jobs = await widget.authState.apiClient.listMyJobs(token);
      if (!mounted) return;
      setState(() {
        _myJobs = jobs;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await widget.authState.logout();
        if (mounted) Navigator.of(context).pop();
        return;
      }
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _createJob() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateJobScreen(authState: widget.authState),
      ),
    );
    if (created == true) {
      _loadMyJobs();
    }
  }

  Future<void> _logout() async {
    await widget.authState.logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logout effettuato')),
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final company = widget.authState.company;

    if (!widget.authState.isAuthenticated || company == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Area Riservata')),
        body: const Center(child: Text('Accesso non autorizzato.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Area Azienda'),
        actions: [
          IconButton(
            tooltip: 'Esci (Logout)',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createJob,
        icon: const Icon(Icons.add),
        label: const Text('Nuovo Annuncio'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  child: Text(
                    company.name.isNotEmpty
                        ? company.name[0].toUpperCase()
                        : 'A',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        company.email,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'I miei annunci pubblicati',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadMyJobs,
              child: _buildBody(theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 40),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: _loadMyJobs,
              icon: const Icon(Icons.refresh),
              label: const Text('Riprova'),
            ),
          ),
        ],
      );
    }

    if (_myJobs.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          Icon(
            Icons.post_add,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'Non hai ancora pubblicato annunci.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Premi "Nuovo Annuncio" per pubblicare la tua prima offerta di lavoro.',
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
      itemCount: _myJobs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final job = _myJobs[index];
        final count = job.applicationsCount ?? 0;

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            title: Text(
              job.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  job.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  'Pubblicato il ${formatDate(job.createdAt)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            trailing: Badge.count(
              count: count,
              child: const Icon(Icons.people_outline),
            ),
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => JobApplicationsScreen(
                    job: job,
                    authState: widget.authState,
                  ),
                ),
              );
              _loadMyJobs();
            },
          ),
        );
      },
    );
  }
}
