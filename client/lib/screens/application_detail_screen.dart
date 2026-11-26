import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../models/application.dart';
import '../services/api_client.dart';
import '../services/auth_state.dart';
import '../utils/date_formatter.dart';

/// Schermata di dettaglio di una candidatura con apertura del curriculum (R7).
class ApplicationDetailScreen extends StatefulWidget {
  final JobApplication application;
  final String jobTitle;
  final AuthState authState;

  const ApplicationDetailScreen({
    super.key,
    required this.application,
    required this.jobTitle,
    required this.authState,
  });

  @override
  State<ApplicationDetailScreen> createState() =>
      _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  bool _isDownloading = false;

  Future<void> _openCv() async {
    final token = widget.authState.token;
    if (token == null) return;

    setState(() => _isDownloading = true);

    try {
      final bytes = await widget.authState.apiClient.downloadCv(
        token: token,
        applicationId: widget.application.id,
      );

      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/${widget.application.cvFileName}';
      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      final result = await OpenFilex.open(filePath);
      if (!mounted) return;

      if (result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Curriculum salvato in $filePath, ma impossibile aprirlo automaticamente: ${result.message}',
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore durante l\'apertura del curriculum: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = widget.application;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dettaglio Candidatura'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.jobTitle,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      app.fullName,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(height: 24),
                    _InfoRow(
                      icon: Icons.person_outline,
                      label: 'Nome',
                      value: app.firstName,
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.badge_outlined,
                      label: 'Cognome',
                      value: app.lastName,
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: app.email,
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.schedule,
                      label: 'Data invio',
                      value: formatDate(app.submittedAt, includeTime: true),
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.description_outlined,
                      label: 'File curriculum',
                      value: app.cvFileName,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isDownloading ? null : _openCv,
              icon: _isDownloading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.file_open),
              label: Text(
                _isDownloading ? 'Download in corso...' : 'Apri Curriculum',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(value, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
